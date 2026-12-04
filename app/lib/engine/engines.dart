import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:llamadart/llamadart.dart';

import '../core/spec.dart';

abstract class TranslationEngine {
  String get label;

  /// Streams the translation as text deltas. [plain] asks for the minimal fallback prompt.
  Stream<String> translate(TranslateRequest r, {List<String> hints, String? precedingText, bool plain = false});

  void cancel() {}

  Future<void> dispose() async {}
}

/// On-device llama.cpp engine (bundled natively by llamadart — nothing to install).
class LocalEngine extends TranslationEngine {
  LocalEngine._(this.label, this._engine, this._spec, this._egyptAdapter);

  @override
  final String label;
  final LlamaEngine _engine;
  final PromptSpec _spec;

  /// Optional Egyptian-Arabic LoRA adapter: applied only to requests that involve
  /// Egyptian, so every other direction runs on the untouched base model.
  String? _egyptAdapter;
  bool _adapterOn = false;

  static Future<LocalEngine> load(String label, String path, PromptSpec spec,
      {required bool gpu, String? egyptAdapter}) async {
    final engine = await LlamaEngine.load(
      LlamaModel(ModelSource.path(path)),
      params: ModelParams(
        contextSize: 4096,
        gpuLayers: gpu ? ModelParams.maxGpuLayers : 0,
        // Offload only the layers that fit in free VRAM (a full offload that doesn't fit can
        // crash the driver), leaving room for the adapter, which is allocated later.
        gpuMemoryFit: gpu ? GpuMemoryFit(marginBytes: (egyptAdapter != null ? 512 : 256) << 20) : null,
      ),
    );
    return LocalEngine._(label, engine, spec, egyptAdapter);
  }

  Future<void> _routeAdapter(TranslateRequest r) async {
    final adapter = _egyptAdapter;
    if (adapter == null) return;
    final want = r.src == 'ar-EG' || r.tgt == 'ar-EG';
    if (want == _adapterOn) return;
    try {
      final src = ModelSource.path(adapter);
      want ? await _engine.setLoraSource(src) : await _engine.removeLoraSource(src);
      _adapterOn = want;
    } on LlamaException catch (e) {
      // e.g. no VRAM left for it: keep translating with the base model.
      // ignore: avoid_print
      print('Egyptian adapter disabled: $e');
      _egyptAdapter = null;
    }
  }

  @override
  Stream<String> translate(TranslateRequest r,
      {List<String> hints = const [], String? precedingText, bool plain = false}) async* {
    await _routeAdapter(r);
    final prompt = plain ? _spec.plainPrompt(r) : _spec.hymtPrompt(r, hints: hints, extraContext: precedingText);
    yield* _engine
        .create(
          [LlamaChatMessage.fromText(role: LlamaChatRole.user, text: prompt)],
          params: GenerationParams(
              // A translation needs far fewer tokens than source characters; the cap only
              // stops a model that has started repeating itself.
              maxTokens: (r.text.length + 64).clamp(64, 1024), temp: _spec.temp, topK: _spec.topK, topP: _spec.topP, penalty: _spec.repeatPenalty),
          enableThinking: false,
        )
        .textDeltas();
  }

  @override
  void cancel() => _engine.cancelGeneration();

  @override
  Future<void> dispose() => _engine.dispose();
}

/// Optional online boost via a free Google AI Studio key. Only used when the user
/// enables it; falls back to local engines on any error.
class CloudEngine extends TranslationEngine {
  CloudEngine(this.apiKey, this._spec, {this.model = 'gemini-flash-latest'});

  final String apiKey, model;
  final PromptSpec _spec;

  @override
  String get label => 'Cloud';

  @override
  Stream<String> translate(TranslateRequest r,
      {List<String> hints = const [], String? precedingText, bool plain = false}) async* {
    final ctx = precedingText == null ? '' : '\nPreceding text (for context only): $precedingText';
    final res = await http
        .post(
          Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent'),
          headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': _spec.cloudSystem(r, hints: hints) + ctx}
              ]
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': r.text}
                ]
              }
            ],
            'generationConfig': {'temperature': 0.3},
          }),
        )
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) throw Exception('cloud ${res.statusCode}');
    final j = jsonDecode(utf8.decode(res.bodyBytes));
    final parts = (j['candidates'] as List).first['content']['parts'] as List;
    yield parts.map((p) => p['text'] ?? '').join().trim();
  }
}
