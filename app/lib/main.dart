import 'dart:io';

import 'package:llamadart/llamadart.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'ui/other_pages.dart';
import 'ui/settings_page.dart';
import 'ui/theme.dart';
import 'ui/translate_page.dart';
import 'ui/widgets.dart';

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
    return ValueListenableBuilder(
      valueListenable: state.themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Contexto',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        home: ListenableBuilder(
          listenable: state,
          builder: (context, _) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: state.setupDone ? Shell(key: const Key('shell'), state: state) : SetupPage(state: state),
          ),
        ),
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

const _dests = [
  (Icons.translate_outlined, Icons.translate, 'Translate'),
  (Icons.menu_book_outlined, Icons.menu_book, 'Dictionary'),
  (Icons.history_outlined, Icons.history, 'History'),
  (Icons.settings_outlined, Icons.settings, 'Settings'),
];

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  int _tab = 0;
  final _lookup = ValueNotifier<DictQuery?>(null);
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 160), value: 1);

  @override
  void dispose() {
    _fade.dispose();
    _lookup.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    _fade.forward(from: 0);
  }

  void _openInTranslator(String text) {
    widget.state.input = text;
    widget.state.translate();
    _go(0);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final b = Brand.of(context);
    final pages = [
      TranslatePage(state: s, onLookup: (word, lang, other) {
        _lookup.value = dictQuery(word, lang, other);
        _go(1);
      }),
      DictionaryPage(state: s, request: _lookup, onTranslate: _openInTranslator),
      HistoryPage(state: s, onOpen: (h) {
        s.setLangs(h.src, h.tgt);
        s.setPreset(h.preset);
        _openInTranslator(h.text);
      }),
      SettingsPage(state: s),
    ];
    final body = FadeTransition(
      opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
      child: IndexedStack(index: _tab, children: pages),
    );
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 700) {
      return Scaffold(
        body: Row(children: [
          _Sidebar(state: s, tab: _tab, onTab: _go, expanded: width >= 1040),
          VerticalDivider(width: 1, color: b.line),
          Expanded(child: SafeArea(child: body)),
        ]),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
            child: Row(children: [
              const Wordmark(size: 21),
              const Spacer(),
              _EngineDot(state: s),
            ]),
          ),
          Expanded(child: body),
        ]),
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: b.surface,
          indicatorColor: b.surfaceAlt,
          indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          height: 64,
          labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
              fontSize: 12,
              fontWeight: st.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
              color: st.contains(WidgetState.selected) ? b.ink : b.muted)),
          iconTheme: WidgetStateProperty.resolveWith(
              (st) => IconThemeData(size: 22, color: st.contains(WidgetState.selected) ? b.ink : b.muted)),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: b.line))),
          child: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: _go,
            destinations: [
              for (final (i, d) in _dests.indexed)
                NavigationDestination(key: Key('nav-$i'), icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.state, required this.tab, required this.onTab, required this.expanded});

  final AppState state;
  final int tab;
  final ValueChanged<int> onTab;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Container(
      width: expanded ? 232 : 84,
      color: b.surface,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(expanded ? 14 : 10, 20, expanded ? 14 : 10, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (expanded)
              const Padding(
                padding: EdgeInsets.only(left: 10, bottom: 26),
                child: Align(alignment: Alignment.centerLeft, child: Wordmark(size: 25)),
              )
            else
              const Padding(padding: EdgeInsets.only(bottom: 22), child: Center(child: Logo(size: 36))),
            for (final (i, d) in _dests.indexed)
              _NavItem(
                key: Key('nav-$i'),
                icon: tab == i ? d.$2 : d.$1,
                label: d.$3,
                selected: tab == i,
                expanded: expanded,
                onTap: () => onTab(i),
              ),
            const Spacer(),
            if (expanded) _EngineStatus(state: state) else Center(child: _EngineDot(state: state)),
          ]),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem(
      {super.key,
      required this.icon,
      required this.label,
      required this.selected,
      required this.expanded,
      required this.onTap});

  final IconData icon;
  final String label;
  final bool selected, expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final fg = selected ? b.ink : b.muted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? b.surfaceAlt : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: expanded
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 9)
                : const EdgeInsets.symmetric(vertical: 9),
            child: expanded
                ? Row(children: [
                    Icon(icon, size: 20, color: fg),
                    const SizedBox(width: 12),
                    Text(label,
                        style: TextStyle(
                            color: fg, fontWeight: selected ? FontWeight.w600 : FontWeight.w500, fontSize: 14)),
                  ])
                : Column(children: [
                    Icon(icon, size: 21, color: fg),
                    const SizedBox(height: 3),
                    Text(label,
                        style: TextStyle(
                            color: fg, fontSize: 11, fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
                  ]),
          ),
        ),
      ),
    );
  }
}

class _EngineDot extends StatelessWidget {
  const _EngineDot({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: state,
        builder: (context, _) => Tooltip(
          message: engineSummary(state),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              StatusDot(engineColor(context, state)),
              if (MediaQuery.sizeOf(context).width < 700) ...[
                const SizedBox(width: 7),
                Text(engineSummary(state), style: TextStyle(fontSize: 12.5, color: Brand.of(context).muted)),
              ],
            ]),
          ),
        ),
      );
}

/// Bottom of the sidebar: whether the models are ready, where they run, and the quality switch.
class _EngineStatus extends StatelessWidget {
  const _EngineStatus({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = state;
        bool has(String id) => s.models.installed(s.models.byId(id));
        final where = [
          if (has('full')) '7B on ${s.fullOnGpu ? 'GPU' : 'CPU'}',
          if (has('lite')) '1.8B on ${has('full') ? 'CPU' : 'GPU'}',
          if (has('full') && has('egypt')) 'Egyptian adapter',
          if (s.cloudEnabled && s.cloudKey.isNotEmpty) 'Gemini online',
        ];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              StatusDot(engineColor(context, s)),
              const SizedBox(width: 8),
              Text(engineSummary(s), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: b.ink)),
            ]),
            if (where.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 15, top: 3),
                child: Text(where.join(' · '), style: TextStyle(fontSize: 12, color: b.muted, height: 1.4)),
              ),
            const SizedBox(height: 14),
            Text('Quality', style: TextStyle(fontSize: 12, color: b.muted)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(color: b.surfaceAlt, borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                for (final m in Mode.values)
                  Expanded(
                    child: Tooltip(
                      message: modeHint(m),
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => s.setMode(m),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            decoration: BoxDecoration(
                              color: s.mode == m ? b.surface : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: s.mode == m ? b.line : Colors.transparent),
                            ),
                            child: Text(
                              modeLabel(m),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: s.mode == m ? FontWeight.w600 : FontWeight.w500,
                                  color: s.mode == m ? b.ink : b.muted),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}
