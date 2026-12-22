// Renders every page to PNG for design review. Headless: no window or display needed.
// Run: SHOTS=/some/dir flutter test test/screens_test.dart   (ONLY=dark|light|mid|phone to pick one)
// Uses a throwaway data folder (models and dictionary are symlinked from the real one).
// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:ui' as ui;

import 'package:contexto/app_state.dart';
import 'package:contexto/engine/model_manager.dart';
import 'package:contexto/main.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = Platform.environment['SHOTS'];
  final only = Platform.environment['ONLY'];

  testWidgets('render every page', (tester) async {
    final home = Platform.environment['HOME']!;
    final real = '$home/.local/share/com.gradproject.contexto';
    final tmp = Directory.systemTemp.createTempSync('contexto-shots');
    Link('${tmp.path}/models').createSync('$real/models');
    Link('${tmp.path}/dict.sqlite').createSync('$real/dict.sqlite');
    File('$real/dict.version').copySync('${tmp.path}/dict.version');
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => tmp.path);
    SharedPreferences.setMockInitialValues({'setupDone': false, 'fullOnGpu': true});
    Directory(out!).createSync(recursive: true);

    late AppState s;
    await tester.runAsync(() async {
      // Never write sample history into the real app data.
      expect((await getApplicationSupportDirectory()).path, tmp.path);
      Future<void> font(String family, List<String> files) async {
        final l = FontLoader(family);
        for (final f in files) {
          l.addFont(File(f).readAsBytes().then(ByteData.sublistView));
        }
        await l.load();
      }

      await font('Plex', [
        for (final w in ['Regular', 'Medium', 'SemiBold']) 'assets/fonts/IBMPlexSansArabic-$w.ttf',
      ]);
      await font('Serif', ['assets/fonts/InstrumentSerif-Regular.ttf', 'assets/fonts/InstrumentSerif-Italic.ttf']);
      await font('Amiri', ['assets/fonts/Amiri-Regular.ttf']);
      final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '$home/development/flutter';
      await font('MaterialIcons', ['$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
      s = await AppState.create(startEngines: false);
    });
    s.hardwareForTest = Hardware(15.4, 'NVIDIA GeForce RTX 3060 Laptop GPU', 6.0);
    s.engineStatus = 'Ready';
    for (final (src, tgt, preset, text, outText) in const [
      ('en', 'es-ES', 'business', 'The board will take a final decision before the end of the quarter.',
          'La junta tomará una decisión final antes del final del trimestre.'),
      ('es', 'en', 'friendly', 'Me tomó el pelo con lo del examen.', 'He was pulling my leg about the exam.'),
      ('en', 'es-ES', 'formal', 'Can you send me the file?', '¿Podría enviarme el archivo?'),
      ('ar-EG', 'es-419', 'friendly', 'الشغلانة دي مش جايبة همها.', 'Este trabajo no vale la pena.'),
    ]) {
      s.store.addHistory(src, tgt, preset, text, outText);
    }

    final key = GlobalKey();
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    Future<void> settle([int frames = 14]) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> shot(String name) async {
      await settle();
      // Rendering errors (overflow etc.) are reported by the test framework with the widget at fault.
      await tester.runAsync(() async {
        final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await ro.toImage(pixelRatio: 1.0);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
      print('shot $name');
    }

    Future<void> run(String tag, Size size, ThemeMode theme) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = size;
      s.setTheme(theme);
      await prefs!.setBool('setupDone', false);
      await tester.pumpWidget(RepaintBoundary(key: key, child: App(state: s)));
      await settle(30);
      await shot('$tag-0-setup');

      await prefs.setBool('setupDone', true);
      s.input = 'الواد ده دمه خفيف أوي، وكل ما بيتكلم بيموتنا من الضحك.';
      s.output = 'Este chico es muy gracioso: cada vez que habla nos morimos de risa.';
      s.outputEngine = 'Best (7B)';
      s.took = const Duration(milliseconds: 1340);
      s.setLangs('ar-EG', 'es-ES');
      s.setPreset('friendly');
      await settle(20);
      await shot('$tag-1-translate');

      s.input = 'Your table is ready. Could you please review the numbers before the meeting?';
      s.output = 'Su tabla está lista. ¿Podría revisar las cifras antes de la reunión?';
      s.setLangs('en', 'es-419');
      s.setPreset('formal');
      await settle();
      await tester.tap(find.text('Context'));
      await settle();
      await tester.enterText(find.byKey(const Key('context')), 'A data analyst talking to a manager about a report.');
      s.cancel();
      await shot('$tag-2-context');
      await tester.tap(find.text('Context'));

      s.output = 'Su tabla está lista. ¿Podría';
      s.outputEngine = 'Fast (1.8B)';
      s.preview = true;
      s.busy = true;
      s.setPreset('formal');
      await shot('$tag-3-draft');
      s.preview = false;
      s.busy = false;
      s.input = '';
      s.output = '';
      s.setPreset('general');
      await shot('$tag-4-empty');

      await tester.tap(find.byKey(const Key('nav-1')));
      await shot('$tag-5-dictionary-empty');
      await tester.enterText(find.byKey(const Key('dict-search')), 'table');
      await shot('$tag-6-dictionary');
      await tester.tap(find.byKey(const Key('dict-dir-ar>es')));
      await tester.enterText(find.byKey(const Key('dict-search')), 'كتاب');
      await shot('$tag-7-dictionary-ar');
      for (final dir in ['es>en', 'es>ar']) {
        await tester.tap(find.byKey(Key('dict-dir-$dir')));
        await tester.enterText(find.byKey(const Key('dict-search')), 'casa');
        await shot('$tag-7-dictionary-${dir.replaceAll('>', '-to-')}');
      }
      await tester.enterText(find.byKey(const Key('dict-search')), '');
      await tester.tap(find.byKey(const Key('dict-dir-en>es')));

      await tester.tap(find.byKey(const Key('nav-2')));
      await shot('$tag-8-history');
      await tester.tap(find.byKey(const Key('nav-3')));
      await shot('$tag-9-settings');
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await shot('$tag-9b-settings-more');
      await tester.tap(find.byKey(const Key('nav-0')));
      await settle();
    }

    if (only == null || only == 'dark') await run('dark', const Size(1440, 900), ThemeMode.dark);
    if (only == null || only == 'light') await run('light', const Size(1440, 900), ThemeMode.light);
    if (only == null || only == 'mid') await run('mid', const Size(900, 760), ThemeMode.light);
    if (only == null || only == 'phone') await run('phone', const Size(412, 892), ThemeMode.light);
    tester.view.reset();
    tmp.deleteSync(recursive: true);
  }, skip: out == null, timeout: const Timeout(Duration(minutes: 5)));
}
