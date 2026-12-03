import 'dart:io';

import 'package:llamadart/llamadart.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'ui/other_pages.dart';
import 'ui/settings_page.dart';
import 'ui/translate_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // CONTEXTO_LOG=1 prints llama.cpp's log (model loads, GPU memory) for troubleshooting.
  if (Platform.environment['CONTEXTO_LOG'] == '1') {
    await LlamaLogging.configure(level: LlamaLogLevel.info);
  }
  runApp(App(state: await AppState.create()));
}

class App extends StatelessWidget {
  const App({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) =>
        ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00796B), brightness: b));
    return MaterialApp(
      title: 'Contexto',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: ListenableBuilder(
        listenable: state,
        builder: (context, _) => state.setupDone ? Shell(state: state) : SetupPage(state: state),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});

  final AppState state;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  void _openInTranslator(String text) {
    widget.state.input = text;
    widget.state.translate();
    setState(() => _tab = 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final pages = [
      TranslatePage(state: s),
      DictionaryPage(state: s, onTranslate: _openInTranslator),
      HistoryPage(state: s, onOpen: (h) {
        s.setLangs(h.src, h.tgt);
        s.setPreset(h.preset);
        _openInTranslator(h.text);
      }),
      SettingsPage(state: s),
    ];
    const dests = [
      (Icons.translate, 'Translate'),
      (Icons.menu_book_outlined, 'Dictionary'),
      (Icons.history, 'History'),
      (Icons.settings_outlined, 'Settings'),
    ];
    final wide = MediaQuery.sizeOf(context).width > 700;
    final body = SafeArea(child: IndexedStack(index: _tab, children: pages));
    return Scaffold(
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: _tab,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: [for (final d in dests) NavigationRailDestination(icon: Icon(d.$1), label: Text(d.$2))],
              ),
              Expanded(child: body),
            ])
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: [for (final d in dests) NavigationDestination(icon: Icon(d.$1), label: d.$2)],
            ),
    );
  }
}
