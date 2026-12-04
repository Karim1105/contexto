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
            duration: const Duration(milliseconds: 400),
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
  (Icons.tune_outlined, Icons.tune, 'Settings'),
];

class _ShellState extends State<Shell> {
  int _tab = 0;

  void _openInTranslator(String text) {
    widget.state.input = text;
    widget.state.translate();
    setState(() => _tab = 0);
  }

  void _go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final b = Brand.of(context);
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
    final body = IndexedStack(index: _tab, children: pages);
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
            padding: const EdgeInsets.fromLTRB(16, 10, 6, 2),
            child: Row(children: [
              const Wordmark(size: 22),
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
          indicatorColor: b.lapis.withValues(alpha: 0.14),
          height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
              fontSize: 12,
              fontWeight: st.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
              color: st.contains(WidgetState.selected) ? b.lapis : b.muted)),
          iconTheme: WidgetStateProperty.resolveWith(
              (st) => IconThemeData(color: st.contains(WidgetState.selected) ? b.lapis : b.muted)),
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
      width: expanded ? 252 : 88,
      color: b.surface,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: expanded ? 18 : 12, vertical: 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (expanded) ...[
              const Padding(
                  padding: EdgeInsets.only(left: 6), child: Align(alignment: Alignment.centerLeft, child: Wordmark(size: 27))),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 0, 0),
                child: Text('Meaning, not just words', style: serif(17, color: b.muted, style: FontStyle.italic)),
              ),
              const SizedBox(height: 30),
            ] else ...[
              const Center(child: Logo(size: 42)),
              const SizedBox(height: 26),
            ],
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
            if (expanded) _EngineCard(state: state) else Center(child: _EngineDot(state: state)),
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
    final fg = selected ? b.lapis : b.muted;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: selected ? b.lapis.withValues(alpha: 0.10) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: expanded
                ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
                : const EdgeInsets.symmetric(vertical: 10),
            child: expanded
                ? Row(children: [
                    Icon(icon, size: 21, color: fg),
                    const SizedBox(width: 14),
                    Text(label,
                        style: TextStyle(
                            color: selected ? b.ink : b.muted,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            fontSize: 14.5)),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: selected ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                          width: 6, height: 6, decoration: BoxDecoration(color: b.saffron, shape: BoxShape.circle)),
                    ),
                  ])
                : Column(children: [
                    Icon(icon, size: 22, color: fg),
                    const SizedBox(height: 4),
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
            padding: const EdgeInsets.all(10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              StatusDot(engineColor(context, state)),
              if (MediaQuery.sizeOf(context).width < 700) ...[
                const SizedBox(width: 8),
                Text(engineSummary(state), style: TextStyle(fontSize: 12.5, color: Brand.of(context).muted)),
              ],
            ]),
          ),
        ),
      );
}

class _EngineCard extends StatelessWidget {
  const _EngineCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = state;
        bool has(String id) => s.models.installed(s.models.byId(id));
        final egypt = has('full') && has('egypt');
        Widget line(IconData icon, String text, String where) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [
                Icon(icon, size: 15, color: b.muted),
                const SizedBox(width: 8),
                Expanded(child: Text(text, style: TextStyle(fontSize: 12.5, color: b.ink))),
                Text(where, style: TextStyle(fontSize: 10.5, color: b.muted, fontWeight: FontWeight.w600, letterSpacing: 0.6)),
              ]),
            );
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: b.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: b.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              StatusDot(engineColor(context, s)),
              const SizedBox(width: 8),
              Text(engineSummary(s), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ]),
            if (has('full')) line(Icons.diamond_outlined, 'Best · Hy-MT3 7B', s.fullOnGpu ? 'GPU' : 'CPU'),
            if (has('lite')) line(Icons.bolt, 'Fast · Hy-MT3 1.8B', has('full') ? 'CPU' : 'GPU'),
            if (egypt) line(Icons.auto_awesome_outlined, 'Egyptian boost', 'ON'),
            if (s.cloudEnabled && s.cloudKey.isNotEmpty) line(Icons.cloud_outlined, 'Gemini boost', 'ONLINE'),
            const SizedBox(height: 12),
            Text('QUALITY', style: eyebrow(context).copyWith(fontSize: 10)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(color: b.surfaceAlt, borderRadius: BorderRadius.circular(99)),
              child: Row(children: [
                for (final m in Mode.values)
                  Expanded(
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => s.setMode(m),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          decoration: BoxDecoration(
                            color: s.mode == m ? b.surface : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: s.mode == m
                                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 4, offset: const Offset(0, 1))]
                                : null,
                          ),
                          child: Text(
                            modeLabel(m),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600, color: s.mode == m ? b.ink : b.muted),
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
