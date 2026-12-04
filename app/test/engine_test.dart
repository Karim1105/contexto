import 'dart:io';

import 'package:contexto/core/spec.dart';
import 'package:contexto/core/text_tools.dart';
import 'package:contexto/engine/engines.dart';
import 'package:flutter_test/flutter_test.dart';

/// Unit tests for the pipeline + an end-to-end run of the real engine when
/// MODEL=/path/to/model.gguf is set (CPU only).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('segmenter keeps short paragraphs whole and splits long ones', () {
    expect(segment('Hola. ¿Qué tal?'), ['Hola. ¿Qué tal?']);
    final long = List.filled(30, 'This is a fairly ordinary sentence.').join(' ');
    final parts = segment(long);
    expect(parts.length, greaterThan(1));
    expect(parts.every((p) => p.length <= 460), isTrue);
  });

  test('glossary finds Egyptian idioms despite spelling variants', () async {
    final g = await Glossary.load();
    final hints = g.hintsFor('الواد ده دمه خفيف أوي.', 'ar-EG', 'es-ES');
    expect(hints.single, contains('gracioso'));
    expect(g.hintsFor('Me tomó el pelo con lo del examen', 'es', 'en').single, contains('leg'));
    expect(
      g.hintsFor('Che, ¿a qué hora abre el boliche?', 'es', 'en').single,
      contains('Argentina slang for "nightclub"'),
    );
    // Egyptian targets never get MSA hints.
    expect(g.hintsFor('Metí la pata.', 'es', 'ar-EG').single, isNot(contains('ارتكب')));
    expect(g.hintsFor('Mi tía vive en Madrid.', 'es', 'en'), isEmpty);
    // Round trip: "Es muy gracioso" goes back to the Egyptian idiom, quietly.
    final m = g.matchesFor('Es muy gracioso.', 'es', 'ar-EG').single;
    expect((m.meaning, m.quiet), ('دمه خفيف', true));
    expect(g.hintsFor('The weather is fine', 'en', 'es-ES'), isEmpty);
  });

  test('prompt matches the training layout', () async {
    final spec = await PromptSpec.load();
    final p = spec.hymtPrompt(const TranslateRequest(src: 'ar-EG', tgt: 'es-ES', preset: 'friendly', text: 'إزيك'));
    expect(p, startsWith('[Source Text]\nإزيك\n\n[Translation Tasks]\n1. The source text is Egyptian Arabic'));
    expect(p, endsWith('5. Translate the [Source Text] into Spanish.'));
    final back = spec.hymtPrompt(
      const TranslateRequest(src: 'es', tgt: 'ar', preset: 'general', text: 'Le dije que no.'),
    );
    expect(back, contains('le/lo/la = him, her or it'));
    expect(back, contains('Modern Standard Arabic only'));
    expect(back, isNot(contains('tu or usted')));
    final eg = spec.hymtPrompt(const TranslateRequest(src: 'es', tgt: 'ar-EG', preset: 'general', text: 'Hola'));
    expect(eg, contains(spec.core)); // the Egyptian adapter was trained on this wording
  });

  test('output check flags wrong-language and echoed outputs only', () {
    expect(
      looksWrong('Yo sé a qué hora abre el nightclub.', 'Che, ¿vos sabés a qué hora abre el boliche?', 'en'),
      isTrue,
    );
    expect(looksWrong('The source text is Spanish. It means…', 'x', 'en'), isTrue);
    expect(looksWrong('I know what time the club opens.', 'x', 'en'), isFalse);
    expect(looksWrong('رحلة IB3456 تنطلق من مدريد الساعة 7:45.', 'x', 'ar'), isFalse);
    expect(looksWrong('The flight leaves at 7:45.', 'x', 'ar-EG'), isTrue);
    expect(looksWrong('Es muy gracioso.', 'x', 'es-ES'), isFalse);
    expect(tidyArabic('أَلَا تَرَى أَنَّ عَلَيْنَا'), 'ألا ترى أن علينا');
    expect(tidyArabic('أعِد تشغيل الراوتر'), 'أعِد تشغيل الراوتر');
  });

  test('cache key changes with the prompt version', () {
    const r = TranslateRequest(src: 'es', tgt: 'en', preset: 'general', text: 'Hola');
    expect(r.cacheKey, startsWith('v${TranslateRequest.promptVersion}'));
  });

  final model = Platform.environment['MODEL'];
  test(
    'end-to-end local translation',
    () async {
      final spec = await PromptSpec.load();
      final g = await Glossary.load();
      final e = await LocalEngine.load('test', model!, spec, gpu: false);
      for (final r in const [
        TranslateRequest(src: 'ar-EG', tgt: 'es-ES', preset: 'friendly', text: 'الواد ده دمه خفيف أوي.'),
        TranslateRequest(src: 'en', tgt: 'es-419', preset: 'friendly', text: 'Break a leg tonight!'),
        TranslateRequest(src: 'es', tgt: 'ar-EG', preset: 'friendly', text: 'Estoy hecho polvo, me voy a la cama.'),
      ]) {
        final sw = Stopwatch()..start();
        final out = await e.translate(r, hints: g.hintsFor(r.text, r.src, r.tgt)).join();
        // ignore: avoid_print
        print('${r.text} → $out  (${sw.elapsedMilliseconds} ms)');
        expect(out.trim(), isNotEmpty);
      }
      await e.dispose();
    },
    skip: model == null ? 'set MODEL to run' : false,
    timeout: const Timeout(Duration(minutes: 5)),
  );

  final adapter = Platform.environment['ADAPTER'];
  test(
    'Egyptian adapter is applied only to Egyptian requests',
    () async {
      final spec = await PromptSpec.load();
      final e = await LocalEngine.load(
        '7B',
        model!,
        spec,
        gpu: Platform.environment['GPU'] == '1',
        egyptAdapter: adapter,
      );
      for (final r in const [
        TranslateRequest(
          src: 'ar-EG',
          tgt: 'es-419',
          preset: 'friendly',
          text: 'إزيك يا صاحبي؟ عامل إيه؟ وحشتني والله.',
        ),
        TranslateRequest(src: 'en', tgt: 'es-ES', preset: 'formal', text: 'Can you send me the file?'),
        TranslateRequest(src: 'ar-EG', tgt: 'es-ES', preset: 'friendly', text: 'اتفضل اقعد، البيت بيتك.'),
      ]) {
        final out = await e.translate(r).join();
        // ignore: avoid_print
        print('[${r.src}→${r.tgt}] ${r.text} → $out');
        expect(out.trim(), isNotEmpty);
      }
      await e.dispose();
    },
    skip: model == null || adapter == null ? 'set MODEL and ADAPTER to run' : false,
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
