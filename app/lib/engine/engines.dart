import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:llamadart/llamadart.dart';

import '../core/spec.dart';

abstract class TranslationEngine {
  String get label;

  /// Streams the translation as text deltas.
  Stream<String> translate(TranslateRequest r, {List<String> hints, String? precedingText});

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
  final String? _egyptAdapter;
  bool _adapterOn = false;

  static Future<LocalEngine> load(String label, String path, PromptSpec spec,
      {required bool gpu, String? egyptAdapter}) async {
    final engine = await LlamaEngine.load(
      LlamaModel(ModelSource.path(path)),
      params: ModelParams(contextSize: 4096, gpuLayers: gpu ? ModelParams.maxGpuLayers : 0),
    );
    return LocalEngine._(label, engine, spec, egyptAdapter);
  }

  Future<void> _routeAdapter(TranslateRequest r) async {
    final adapter = _egyptAdapter;
    if (adapter == null) return;
    final want = r.src == 'ar-EG' || r.tgt == 'ar-EG';
    if (want == _adapterOn) return;
    want ? await _engine.setLora(adapter) : await _engine.removeLora(adapter);
    _adapterOn = want;
  }

  @override
  Stream<String> translate(TranslateRequest r, {List<String> hints = const [], String? precedingText}) async* {
    await _routeAdapter(r);
    final prompt = _spec.hymtPrompt(r, hints: hints, extraContext: precedingText);
    yield* _engine
        .create(
          [LlamaChatMessage.fromText(role: LlamaChatRole.user, text: prompt)],
          params: GenerationParams(
              maxTokens: 1024, temp: _spec.temp, topK: _spec.topK, topP: _spec.topP, penalty: _spec.repeatPenalty),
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
  Stream<String> translate(TranslateRequest r, {List<String> hints = const [], String? precedingText}) async* {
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
