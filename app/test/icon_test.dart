// Renders the app icon from the same painter the app uses. Run: ICONS=/some/dir flutter test test/icon_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:contexto/ui/widgets.dart';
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
    tester.view.reset();
  }, skip: out == null);
}
