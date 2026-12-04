import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import 'core/spec.dart';
import 'core/text_tools.dart';
import 'data/store.dart';
import 'engine/engines.dart';
import 'engine/model_manager.dart';

enum Mode { auto, fast, best }

class AppState extends ChangeNotifier {
  AppState._(this.spec, this.glossary, this.models, this.store, this.dict, this._prefs);

  final PromptSpec spec;
  final Glossary glossary;
  final ModelManager models;
  final Store store;
  final Dictionary dict;
  final SharedPreferences _prefs;

  /// [startEngines] false skips the hardware probe and model loads (UI tests and screenshots).
  static Future<AppState> create({bool startEngines = true}) async {
    final s = AppState._(
      await PromptSpec.load(),
      await Glossary.load(),
      await ModelManager.open(),
      await Store.open(),
      await Dictionary.open(),
      await SharedPreferences.getInstance(),
    );
    if (startEngines) {
      if (!s.setupDone) unawaited(s.hardware()); // probe first so the setup page doesn't wait on model loads
      unawaited(s.loadEngines());
    }
    return s;
  }

  // All llama.cpp work that allocates (hardware probe, model loads) runs one at a time:
  // overlapping loads put two models on the GPU at once, and a probe disposing its backend
  // during a load tears down state the load is using; either crashes the native side.
  Future<void> _llamaQueue = Future.value();
  Future<T> _serial<T>(Future<T> Function() f) {
    final r = _llamaQueue.then((_) => f());
    _llamaQueue = r.then((_) {}, onError: (_) {});
    return r;
  }

  Future<Hardware>? _hw;
  Future<Hardware> hardware() => _hw ??= _serial(Hardware.assess);
  @visibleForTesting
  set hardwareForTest(Hardware h) => _hw = Future.value(h);

  // ---------------- settings ----------------
  String get src => _prefs.getString('src') ?? 'en';
  String get tgt => _prefs.getString('tgt') ?? 'es-ES';
  String get preset => _prefs.getString('preset') ?? 'general';
  Mode get mode => Mode.values[_prefs.getInt('mode') ?? 0];
  bool get cloudEnabled => _prefs.getBool('cloud') ?? false;
  String get cloudKey => _prefs.getString('cloudKey') ?? '';
  bool get fullOnGpu => _prefs.getBool('fullOnGpu') ?? true;
  bool get setupDone => _prefs.getBool('setupDone') ?? false;
  String context = '';

  /// System / light / dark; separate notifier so changing it doesn't rebuild on every token.
  late final themeMode = ValueNotifier(ThemeMode.values[_prefs.getInt('theme') ?? 0]);
  void setTheme(ThemeMode m) {
    _prefs.setInt('theme', m.index);
    themeMode.value = m;
  }

  void setLangs(String s, String t) {
    final targets = targetsFor(s);
    _prefs.setString('src', s);
    _prefs.setString('tgt', targets.contains(t) ? t : (_prefs.getString('lastTgt.$s') ?? targets.first));
    _prefs.setString('lastTgt.$s', tgt);
    notifyListeners();
  }

  void swap(String currentOutput) {
    final newSrc = tgt.startsWith('es') ? 'es' : tgt;
    final newTgt = src == 'es' ? (_prefs.getString('lastTgt.es') ?? 'en') : src;
    final spanishVariant = tgt.startsWith('es') ? tgt : (_prefs.getString('esVariant') ?? 'es-ES');
    _prefs.setString('esVariant', spanishVariant);
    setLangs(newSrc, newSrc == 'es' ? newTgt : spanishVariant);
    if (currentOutput.isNotEmpty) input = currentOutput;
  }

  void setPreset(String p) {
    _prefs.setString('preset', p);
    notifyListeners();
  }

  Future<void> setMode(Mode m) async {
    await _prefs.setInt('mode', m.index);
    notifyListeners();
  }

  Future<void> setCloud({bool? enabled, String? key}) async {
    if (enabled != null) await _prefs.setBool('cloud', enabled);
    if (key != null) await _prefs.setString('cloudKey', key.trim());
    notifyListeners();
  }

  Future<void> setFullOnGpu(bool v) async {
    if (v == fullOnGpu && _prefs.containsKey('fullOnGpu')) return;
    await _prefs.setBool('fullOnGpu', v);
    await loadEngines();
  }

  Future<void> finishSetup() async {
    await _prefs.setBool('setupDone', true);
    await loadEngines();
  }

  // ---------------- engines ----------------
  LocalEngine? lite, full;
  String engineStatus = 'Starting…';

  Future<void> loadEngines() => _serial(_loadEngines);

  Future<void> _loadEngines() async {
    for (final e in [lite, full]) {
      e?.cancel();
      await e?.dispose();
    }
    lite = full = null;
    engineStatus = 'Loading models…';
    notifyListeners();
    final errors = <String>[];
    final egypt = models.byId('egypt');
    for (final m in engineModels) {
      if (!models.installed(m)) continue;
      try {
        // Fast model stays on CPU so it can run next to the big one on the GPU.
        final gpu = m.id == 'full' ? fullOnGpu : !models.installed(models.byId('full'));
        final e = await LocalEngine.load(
          m.name,
          models.pathOf(m),
          spec,
          gpu: gpu,
          egyptAdapter: m.id == 'full' && models.installed(egypt) ? models.pathOf(egypt) : null,
        );
        if (m.id == 'lite') {
          lite = e;
        } else {
          full = e;
        }
      } catch (e) {
        errors.add('${m.name}: $e');
      }
    }
    engineStatus = errors.isNotEmpty
        ? errors.join('\n')
        : (lite == null && full == null)
        ? (cloudEnabled ? 'Cloud only' : 'No model installed')
        : 'Ready';
    notifyListeners();
  }

  bool get hasAnyEngine => lite != null || full != null || (cloudEnabled && cloudKey.isNotEmpty);

  // ---------------- translation ----------------
  String input = '';
  String output = '';
  String outputEngine = '';
  bool busy = false;
  bool preview = false; // output is a fast draft that the Best model will replace
  Duration? took; // time to the final result; zero when it came from the cache
  String? error;
  int _gen = 0;
  Timer? _debounce;
  TranslationEngine? _running;

  /// Called on every keystroke: debounced live translation.
  void onInput(String text) {
    input = text;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () => translate());
  }

  void cancel() {
    _gen++;
    _running?.cancel();
    busy = false;
    notifyListeners();
  }

  Future<void> translate() async {
    _debounce?.cancel();
    final text = input.trim();
    final gen = ++_gen;
    final sw = Stopwatch()..start();
    _running?.cancel();
    error = null;
    took = null;
    if (text.isEmpty) {
      output = '';
      busy = false;
      notifyListeners();
      return;
    }
    final req = TranslateRequest(src: src, tgt: tgt, preset: preset, text: text, context: context);
    final hit = store.cached(req.cacheKey);
    if (hit != null) {
      output = hit;
      outputEngine = 'cached';
      preview = false;
      took = Duration.zero;
      busy = false;
      store.addHistory(src, tgt, preset, text, hit); // re-translating something still belongs in history
      notifyListeners();
      return;
    }
    busy = true;
    notifyListeners();

    final cloud = cloudEnabled && cloudKey.isNotEmpty ? CloudEngine(cloudKey, spec) : null;
    final best = <TranslationEngine>[if (mode != Mode.fast) ?cloud, if (mode != Mode.fast) ?full, ?lite];
    // The fast draft only helps when the final engine is slow (7B on CPU, or the network):
    // a 7B on the GPU streams its answer sooner than the 1.8B on the CPU can draft it.
    final slowBest = cloud != null || (full != null && !fullOnGpu);
    final draft = mode == Mode.auto && lite != null && slowBest ? lite : null;

    if (draft != null) {
      await _run(draft, req, gen, isPreview: true);
      if (gen != _gen) return;
    }
    for (final e in best) {
      if (e == draft) {
        preview = false; // better engines failed: the draft is the final result
        break;
      }
      if (await _run(e, req, gen, isPreview: false)) break;
      if (gen != _gen) return;
    }
    if (gen != _gen) return;
    busy = false;
    if (output.isNotEmpty && error == null) took = sw.elapsed;
    if (output.isNotEmpty && error == null) {
      store.addHistory(src, tgt, preset, text, output);
      if (!preview) store.putCache(req.cacheKey, output, outputEngine);
    }
    notifyListeners();
  }

  void _show(String text, String engine, bool isPreview) {
    output = text;
    outputEngine = engine;
    preview = isPreview;
  }

  /// Translates all segments with one engine. Returns true on success.
  Future<bool> _run(TranslationEngine e, TranslateRequest req, int gen, {required bool isPreview}) async {
    final segments = segment(req.text);
    final done = <String>[];
    _running = e;
    try {
      String? prev;
      for (final s in segments) {
        final buf = StringBuffer();
        final hints = glossary.hintsFor(s, req.src, req.tgt);
        // First pass with the full prompt; if the result is clearly wrong (wrong language,
        // prompt echoed back), one retry with Hy-MT's minimal prompt.
        for (final plain in [false, true]) {
          buf.clear();
          // The 1.8B tends to translate the preceding text too, so only bigger engines get it.
          await for (final d in e.translate(
            req.withText(s),
            hints: hints,
            precedingText: e == lite ? null : prev,
            plain: plain,
          )) {
            if (gen != _gen) return false;
            buf.write(d);
            _show([...done, buf.toString()].join('\n'), e.label, isPreview);
            notifyListeners();
          }
          if (e is! LocalEngine || !looksWrong(buf.toString(), s, req.tgt)) break;
        }
        final text = buf.toString().trim();
        done.add(isRtl(req.tgt) ? tidyArabic(text) : text);
        prev = s.length > 300 ? s.substring(s.length - 300) : s;
      }
      _show(done.join('\n'), e.label, isPreview);
      error = null;
      return true;
    } catch (err) {
      if (e is CloudEngine) return false; // offline or quota: silently fall back to local
      error = '${e.label}: $err';
      return false;
    } finally {
      notifyListeners();
    }
  }
}
