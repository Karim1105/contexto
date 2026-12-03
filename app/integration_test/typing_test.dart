// ignore_for_file: avoid_print
import 'package:contexto/app_state.dart';
import 'package:contexto/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('typing reaches the app after every action', (tester) async {
    final s = await AppState.create();
    await tester.pumpWidget(App(state: s));
    await tester.pump();
    if (find.text('Start translating').evaluate().isNotEmpty) {
      await tester.tap(find.text('Start translating'));
      await tester.pump();
    }
    var n = 0;
    Future<void> type(String after) async {
      final t = 'hello number ${n++}';
      await tester.enterText(find.byKey(const Key('source')), t);
      await tester.pump(const Duration(milliseconds: 100));
      print('after $after: input=${s.input == t ? 'OK' : 'STALE "${s.input}"'} field="${tester.widget<TextField>(find.byKey(const Key('source'))).controller!.text}"');
    }
    await type('start');
    s.output = 'Hola';
    await tester.tap(find.byTooltip('Swap'));
    await tester.pump(const Duration(milliseconds: 100));
    s.cancel();
    await type('swap');
    await tester.tap(find.byKey(const Key('source')));
    await tester.pump(const Duration(milliseconds: 100));
    await type('swap+tap field');
    print('focus: ${FocusManager.instance.primaryFocus}');
    await tester.tap(find.text('Political'));
    await tester.pump(const Duration(milliseconds: 100));
    s.cancel();
    await type('preset');
    await tester.tap(find.text('Context'));
    await tester.pump(const Duration(milliseconds: 100));
    final ctxField = tester.widget<TextField>(find.byKey(const Key('context')));
    print('after context: context box focused=${ctxField.focusNode?.hasFocus ?? FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TextField>()?.key == const Key('context')}');
    await tester.tap(find.text('Context'));
    await tester.pump(const Duration(milliseconds: 100));
    await type('context closed');
    await tester.tap(find.text('Context'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Copy'));
    await tester.pump(const Duration(milliseconds: 300));
    await type('copy');
  });
}
