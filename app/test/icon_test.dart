// Renders the app icon and the README banner (logo + wordmark, light and dark) from the same painters the app
// uses. Run: ICONS=/some/dir flutter test test/icon_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:contexto/ui/theme.dart';
import 'package:contexto/ui/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final out = Platform.environment['ICONS'];
  testWidgets('render icons', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1024, 1024);
    for (final (name, tile) in [('icon', true), ('foreground', false)]) {
      final key = GlobalKey();
      await tester.pumpWidget(Center(child: RepaintBoundary(key: key, child: Logo(size: 1024, tile: tile))));
      await tester.runAsync(() async {
        final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
    // README banner: the wordmark on a transparent background, light-theme ink and dark-theme ink
    await tester.runAsync(() async {
      final l = FontLoader('Serif')..addFont(File('assets/fonts/InstrumentSerif-Regular.ttf').readAsBytes().then(ByteData.sublistView));
      await l.load();
    });
    tester.view.physicalSize = const Size(1000, 220);
    for (final (name, brightness) in [('banner-light', Brightness.light), ('banner-dark', Brightness.dark)]) {
      final key = GlobalKey();
      final theme = buildTheme(brightness);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: RepaintBoundary(
          key: key,
          child: Material(
            type: MaterialType.transparency,
            child: const SizedBox.expand(child: Center(child: Wordmark(size: 120))),
          ),
        ),
      ));
      await tester.pump(const Duration(seconds: 1)); // let the theme change finish animating
      await tester.runAsync(() async {
        final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
    tester.view.reset();
  }, skip: out == null);
}
