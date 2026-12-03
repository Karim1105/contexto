// Drives the real desktop app (real models, dictionary, settings) through every page.
// Run: flutter test integration_test/app_test.dart -d linux
// ignore_for_file: avoid_print
import 'package:contexto/app_state.dart';
import 'package:contexto/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('click through every page', (tester) async {
    final s = await AppState.create();
    await tester.pumpWidget(App(state: s));
    await tester.pump();

    Future<void> until(bool Function() ok, String what, {int seconds = 120}) async {
      final end = DateTime.now().add(Duration(seconds: seconds));
      while (!ok()) {
        if (DateTime.now().isAfter(end)) fail('timed out waiting for $what');
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    void clean(String where) {
      final e = tester.takeException();
      expect(e, isNull, reason: 'exception on $where: $e');
    }

    // First run: setup page.
    if (find.text('Start translating').evaluate().isNotEmpty) {
      await until(() => find.textContaining('RAM').evaluate().isNotEmpty, 'hardware check', seconds: 30);
      await tester.tap(find.text('Start translating'));
      await tester.pump();
    }
    await until(() => s.engineStatus == 'Ready', 'engines (${s.engineStatus})', seconds: 180);
    clean('startup');

    Future<String> translate(String src, String tgt, String preset, String text, {String ctx = ''}) async {
      s.setLangs(src, tgt);
      s.setPreset(preset);
      s.context = ctx;
      await tester.pump();
      await tester.tap(find.byKey(const Key('source'))); // like a user clicking the text box
      await tester.enterText(find.byKey(const Key('source')), text);
      expect(s.input, text, reason: 'typing did not reach the app');
      var done = false;
      s.translate().then((_) => done = true); // what the debounce timer calls
      await until(() => done, 'translation of "$text"');
      expect(s.error, isNull, reason: s.error);
      print('[$src→$tgt/$preset${ctx.isEmpty ? '' : '|$ctx'}] $text → ${s.output}  (${s.outputEngine})');
      clean('translate "$text"');
      return s.output;
    }

    final sw = Stopwatch()..start();
    await translate('ar-EG', 'es-ES', 'friendly', 'الواد ده دمه خفيف أوي.');
    print('first translation took ${sw.elapsedMilliseconds} ms');
    await translate('ar-EG', 'es-419', 'friendly', 'الشغلانة دي مش جايبة همها.');
    expect(await translate('en', 'es-ES', 'formal', 'Can you send me the file?'), contains('odría'));
    await translate('en', 'es-ES', 'general', 'Your table is ready.', ctx: 'A data analyst talking to a manager about a report.');
    await translate('es', 'ar', 'formal', 'Le agradecería que me enviara la documentación cuanto antes.');
    await translate('es', 'en', 'friendly', 'Me tomó el pelo con lo del examen.');

    // Typing again while a translation is still running must not error.
    s.setLangs('en', 'es-419');
    await tester.enterText(find.byKey(const Key('source')), 'I think we should leave early tomorrow because');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.enterText(find.byKey(const Key('source')), 'I think we should leave early tomorrow because of the traffic.');
    await tester.pump(const Duration(milliseconds: 900));
    await until(() => !s.busy, 'retyped translation');
    expect(s.error, isNull, reason: s.error);
    expect(s.output, isNotEmpty);
    print('retyped → ${s.output}');
    clean('retype');

    // Swap, preset chip, context box, copy.
    await tester.tap(find.byTooltip('Swap'));
    await tester.pump(const Duration(milliseconds: 300));
    await until(() => !s.busy, 'swap translation');
    expect(s.src, 'es');
    await tester.tap(find.text('Political'));
    await tester.tap(find.text('Context'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('What is this about? (optional)'), findsOneWidget);
    await until(() => !s.busy, 'preset translation');
    await tester.tap(find.byTooltip('Copy'));
    await tester.pump(const Duration(milliseconds: 300));
    clean('swap/preset/context/copy');

    // Long text gets segmented.
    const long = 'The committee will meet next week to discuss the budget and the new hiring plan. '
        'Several members have raised concerns about the rising cost of office space in the city centre. '
        'The finance director has proposed moving part of the team to a smaller building near the station. '
        'However, staff representatives argue that the move would make commuting harder for many employees. '
        'A survey conducted last month showed that most workers prefer a hybrid arrangement. '
        'The board is expected to take a final decision before the end of the quarter.';
    final longOut = await translate('en', 'es-ES', 'business', long);
    expect(longOut, contains('encuesta'), reason: 'second segment missing');
    expect(longOut, isNot(contains('anterior')), reason: 'translated the preceding-text context');

    // Dictionary.
    await tester.tap(find.text('Dictionary'));
    await tester.pump(const Duration(milliseconds: 300));
    final search = find.byKey(const Key('dict-search'));
    for (final q in ['table', 'run', 'خ', '"', '*', '']) {
      await tester.enterText(search, q);
      await tester.pump(const Duration(milliseconds: 300));
      clean('dictionary "$q"');
    }
    await tester.enterText(search, 'table');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('mesa'), findsWidgets);
    for (final dir in ['AR → ES', 'ES → EN', 'ES → AR']) {
      await tester.tap(find.byKey(const Key('dict-dir')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text(dir).last);
      await tester.pump(const Duration(milliseconds: 500));
      final q = dir == 'AR → ES' ? 'كتاب' : 'casa';
      await tester.enterText(search, q);
      await tester.pump(const Duration(milliseconds: 300));
      final dd = tester.widget<DropdownButton<String>>(find.byKey(const Key('dict-dir')));
      final (l, t) = (dd.value!.split('>')[0], dd.value!.split('>')[1]);
      print('dictionary $dir: dropdown=${dd.value} direct lookup=${s.dict.lookup(q, l, t).length} '
          'tiles=${find.byType(ListTile).evaluate().length}');
      expect(find.byType(ListTile), findsWidgets, reason: 'no results for $dir');
      clean('dictionary $dir');
    }
    await tester.tap(find.byTooltip('Translate in context').first);
    await tester.pump(const Duration(milliseconds: 300));
    await until(() => !s.busy, 'dictionary → translate');
    expect(s.output, isNotEmpty);
    clean('dictionary → translate');

    // History.
    await tester.tap(find.text('History'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ListTile), findsWidgets);
    await tester.tap(find.byType(ListTile).first);
    await tester.pump(const Duration(milliseconds: 300));
    await until(() => !s.busy, 'history → translate');
    clean('history');

    // Settings.
    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Egyptian boost'), findsOneWidget);
    clean('settings');
    for (final m in Mode.values) {
      await s.setMode(m);
      await tester.tap(find.text('Translate').first);
      await tester.pump(const Duration(milliseconds: 300));
      await translate('en', 'es-419', 'friendly', 'See you tomorrow at the usual place, ${m.name}.');
    }
    await s.setMode(Mode.auto);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
