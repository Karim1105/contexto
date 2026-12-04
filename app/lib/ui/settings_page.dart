import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../engine/model_manager.dart';
import 'theme.dart';
import 'widgets.dart';

String modeLabel(Mode m) => switch (m) { Mode.auto => 'Auto', Mode.fast => 'Fast', Mode.best => 'Best' };

String modeHint(Mode m) => switch (m) {
      Mode.auto => 'A quick draft first when the Best model is slow, then the Best result',
      Mode.fast => 'Only the small model. Quickest, a little less accurate',
      Mode.best => 'Only the Best model. Most accurate',
    };

/// Engine health: green when ready, amber while loading, red on errors.
Color engineColor(BuildContext context, AppState s) {
  final b = Brand.of(context);
  return switch (s.engineStatus) {
    'Ready' || 'Cloud only' => b.success,
    'Loading models…' || 'Starting…' => b.saffron,
    _ => Theme.of(context).colorScheme.error,
  };
}

String engineSummary(AppState s) => switch (s.engineStatus) {
      'Ready' => 'Ready, offline',
      'Loading models…' || 'Starting…' => 'Loading models…',
      'Cloud only' => 'Online only',
      'No model installed' => 'No model installed',
      _ => 'Something went wrong',
    };

/// Model list with install / import / remove, shared by first-run setup and Settings.
class ModelsSection extends StatefulWidget {
  const ModelsSection({super.key, required this.state, this.recommended = const []});

  final AppState state;
  final List<String> recommended;

  @override
  State<ModelsSection> createState() => _ModelsSectionState();
}

class _ModelsSectionState extends State<ModelsSection> {
  final _progress = <String, double>{};
  final _cancel = <String, bool>{};
  String? _error;

  ModelManager get mm => widget.state.models;

  Future<void> _download(ModelInfo m) async {
    setState(() {
      _progress[m.id] = 0;
      _cancel[m.id] = false;
      _error = null;
    });
    try {
      await mm.download(m, (p) => mounted ? setState(() => _progress[m.id] = p) : null,
          cancelled: () => _cancel[m.id] ?? false);
      await widget.state.loadEngines();
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _progress.remove(m.id));
    }
  }

  Future<void> _import(ModelInfo m) async {
    final files = await FilePicker.pickFiles(dialogTitle: 'Select ${m.file}');
    final path = files.isEmpty ? null : files.single.path;
    if (path == null) return;
    try {
      await mm.importFile(m, path);
      await widget.state.loadEngines();
      setState(() {});
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  Future<void> _remove(ModelInfo m) async {
    await mm.remove(m);
    await widget.state.loadEngines();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Group(children: [for (final m in catalog) _row(context, m)]),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8, left: 2),
          child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13)),
        ),
      if (_error == null && catalog.any((m) => m.id == 'egypt' && !mm.downloadable(m) && !mm.installed(m)))
        Padding(
          padding: const EdgeInsets.only(top: 8, left: 2),
          child: Text('The Egyptian add-on is not online yet. Use Import file if you have it.',
              style: TextStyle(color: b.muted, fontSize: 12.5)),
        ),
    ]);
  }

  Widget _row(BuildContext context, ModelInfo m) {
    final b = Brand.of(context);
    final p = _progress[m.id];
    final installed = mm.installed(m);
    final compact = MediaQuery.sizeOf(context).width < 560;
    final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(m.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: b.ink)),
        Text(m.sizeLabel, style: TextStyle(fontSize: 13, color: b.muted)),
        if (widget.recommended.contains(m.id) && !installed) Tag('Recommended', color: b.saffron),
      ]),
      const SizedBox(height: 2),
      Text(m.blurb, style: TextStyle(fontSize: 13, color: b.muted, height: 1.4)),
      if (p != null) ...[
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(value: p >= 1 ? null : p, minHeight: 4, backgroundColor: b.surfaceAlt),
        ),
        const SizedBox(height: 4),
        Text(p >= 1 ? 'Checking the file…' : '${(p * 100).toStringAsFixed(0)} % of ${m.sizeLabel}',
            style: TextStyle(fontSize: 12, color: b.muted)),
      ],
    ]);
    final Widget action;
    if (p != null) {
      action = TextButton(onPressed: () => _cancel[m.id] = true, child: const Text('Pause'));
    } else if (installed) {
      action = Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.check_rounded, size: 18, color: b.success),
        const SizedBox(width: 4),
        Text('Installed', style: TextStyle(fontSize: 13.5, color: b.success, fontWeight: FontWeight.w500)),
        PopupMenuButton<String>(
          tooltip: 'More',
          icon: Icon(Icons.more_horiz_rounded, color: b.muted, size: 20),
          onSelected: (_) => _remove(m),
          itemBuilder: (context) => [const PopupMenuItem(value: 'remove', child: Text('Remove from this device'))],
        ),
      ]);
    } else {
      action = Row(mainAxisSize: MainAxisSize.min, children: [
        TextButton(onPressed: () => _import(m), child: const Text('Import file')),
        const SizedBox(width: 4),
        FilledButton(
          onPressed: mm.downloadable(m) ? () => _download(m) : null,
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11)),
          child: const Text('Download'),
        ),
      ]);
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, installed && p == null ? 4 : 12, 14),
      child: compact
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              info,
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerRight, child: action),
            ])
          : Row(children: [Expanded(child: info), const SizedBox(width: 12), action]),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.state});

  final AppState state;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final _key = TextEditingController(text: widget.state.cloudKey);

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final state = widget.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final healthy = engineColor(context, state) != Theme.of(context).colorScheme.error;
        return PageFrame(
          maxWidth: 760,
          child: ListView(children: [
            PageHeader(
              title: 'Settings',
              trailing: MediaQuery.sizeOf(context).width < 700 ? null : Row(mainAxisSize: MainAxisSize.min, children: [
                StatusDot(engineColor(context, state)),
                const SizedBox(width: 8),
                Text(engineSummary(state), style: TextStyle(fontSize: 13, color: b.muted)),
              ]),
            ),
            if (!healthy)
              Text(state.engineStatus, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.error)),
            const GroupTitle('Translation models'),
            ModelsSection(state: state),
            const GroupTitle('Quality'),
            Group(children: [
              for (final m in Mode.values)
                _ChoiceRow(
                  title: modeLabel(m),
                  text: modeHint(m),
                  selected: state.mode == m,
                  onTap: () => state.setMode(m),
                ),
              _SwitchRow(
                title: 'Run the Best model on the graphics card',
                text: 'Much faster with a GPU that has 6 GB of memory or more',
                value: state.fullOnGpu,
                onChanged: state.setFullOnGpu,
              ),
            ]),
            const GroupTitle('Appearance'),
            Align(
              alignment: Alignment.centerLeft,
              child: ValueListenableBuilder(
                valueListenable: state.themeMode,
                builder: (context, mode, _) => SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('System')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (v) => state.setTheme(v.first),
                ),
              ),
            ),
            const GroupTitle('Online', note: 'optional'),
            Group(children: [
              _SwitchRow(
                title: 'Use Google Gemini when there is internet',
                text: 'Needs a free key from aistudio.google.com. Your text is sent to Google. '
                    'Without internet the offline models are used.',
                value: state.cloudEnabled,
                onChanged: (v) => state.setCloud(enabled: v),
              ),
              if (state.cloudEnabled)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: TextField(
                    controller: _key,
                    obscureText: true,
                    decoration: InputDecoration(labelText: 'Gemini API key', fillColor: b.paper),
                    onChanged: (v) => state.setCloud(key: v),
                  ),
                ),
            ]),
            const GroupTitle('About'),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.only(top: 2), child: Logo(size: 34)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Contexto 1.0', style: TextStyle(fontWeight: FontWeight.w600, color: b.ink)),
                  const SizedBox(height: 4),
                  Text(
                    'A graduation project: offline translation between English, Arabic (Standard and Egyptian) '
                    'and Spanish (Spain and Latin America) that follows tone and context.',
                    style: TextStyle(fontSize: 13.5, color: b.ink, height: 1.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hy-MT3 translation models by Tencent (Apache-2.0), run with llama.cpp. Egyptian fine-tune trained '
                    'on ArzEn-MultiGenre and MADAR. Dictionary from Wiktionary (CC BY-SA), example sentences from '
                    'Tatoeba (CC BY). Fonts: IBM Plex Sans Arabic, Instrument Serif and Amiri (SIL OFL).',
                    style: TextStyle(fontSize: 12.5, color: b.muted, height: 1.55),
                  ),
                ]),
              ),
            ]),
            const SizedBox(height: 32),
          ]),
        );
      },
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.title, required this.text, required this.selected, required this.onTap});

  final String title, text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
        child: Row(children: [
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20, color: selected ? b.action : b.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: b.ink)),
              Text(text, style: TextStyle(fontSize: 13, color: b.muted, height: 1.4)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.title, required this.text, required this.value, required this.onChanged});

  final String title, text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: b.ink)),
            const SizedBox(height: 1),
            Text(text, style: TextStyle(fontSize: 13, color: b.muted, height: 1.4)),
          ]),
        ),
        const SizedBox(width: 12),
        Switch(value: value, onChanged: onChanged),
      ]),
    );
  }
}

// ------------------------------------------------------------------------------ first run

/// First run: assess hardware, recommend models, let the user install them.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.state});

  final AppState state;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  Hardware? _hw;

  @override
  void initState() {
    super.initState();
    widget.state.hardware().then((h) {
      if (mounted) setState(() => _hw = h);
      widget.state.setFullOnGpu(h.recommend().fullOnGpu);
    });
  }

  /// The brand side: what the app is for, shown with one real example instead of a feature list.
  Widget _intro(BuildContext context, {required bool tall}) {
    final b = Brand.of(context);
    final demo = [
      Align(
        alignment: Alignment.centerLeft,
        child: Text('الواد ده دمه خفيف أوي.',
            textDirection: TextDirection.rtl, style: serif(tall ? 38 : 28, color: b.onPanel, height: 1.4)),
      ),
      SizedBox(height: tall ? 6 : 2),
      Text('Es muy gracioso.', style: TextStyle(fontSize: tall ? 22 : 18, color: b.saffron, fontWeight: FontWeight.w500)),
      SizedBox(height: tall ? 14 : 8),
      Text(
        'Word for word, that Egyptian phrase says “his blood is light”. '
        'It means he is funny, so that is what Contexto writes.',
        style: TextStyle(fontSize: tall ? 15 : 13.5, color: b.onPanelMuted, height: 1.55),
      ),
    ];
    return Container(
      color: b.panel,
      child: Stack(fit: tall ? StackFit.expand : StackFit.loose, children: [
        if (tall)
          Positioned(
            right: -60,
            bottom: -60,
            width: 420,
            height: 420,
            child: CustomPaint(painter: TilePainter(b.onPanel.withValues(alpha: 0.06), cell: 84)),
          ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(tall ? 56 : 24, tall ? 52 : 24, tall ? 56 : 24, tall ? 40 : 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wordmark(size: tall ? 30 : 24, color: b.onPanel),
              SizedBox(height: tall ? 0 : 28),
              if (tall) const Spacer(flex: 2),
              ...demo,
              if (tall) ...[
                const Spacer(flex: 3),
                Text('Offline translation between English, Arabic and Spanish.',
                    style: TextStyle(fontSize: 13, color: b.onPanelMuted)),
              ],
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _content(BuildContext context) {
    final b = Brand.of(context);
    final hw = _hw;
    final rec = hw?.recommend();
    String gpu(String n) => n.replaceAll(RegExp(r'NVIDIA |GeForce |AMD |\(TM\)|\(R\)'), '');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Set up Contexto', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: b.ink)),
      const SizedBox(height: 6),
      Text(
        'Translation runs on this device, so it needs a model or two. '
        'These are picked for your hardware; you can change them later in Settings.',
        style: TextStyle(color: b.muted, height: 1.5),
      ),
      const GroupTitle('This device'),
      Group(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: hw == null
              ? Row(children: [
                  SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: b.saffron)),
                  const SizedBox(width: 12),
                  Text('Checking memory and graphics card…', style: TextStyle(color: b.muted)),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    '${hw.ramGb.toStringAsFixed(0)} GB RAM'
                    '${hw.gpuName != null ? '  ·  ${gpu(hw.gpuName!)}, ${hw.vramGb.toStringAsFixed(0)} GB' : ''}',
                    style: TextStyle(fontWeight: FontWeight.w600, color: b.ink),
                  ),
                  const SizedBox(height: 3),
                  Text(rec!.why, style: TextStyle(fontSize: 13.5, color: b.muted, height: 1.45)),
                ]),
        ),
      ]),
      const GroupTitle('Models'),
      ModelsSection(state: widget.state, recommended: rec?.models ?? const []),
      const SizedBox(height: 24),
      ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final ready = engineModels.any(widget.state.models.installed);
          return Row(children: [
            if (!ready)
              Expanded(
                child: Text('Install at least one translation model to continue.',
                    style: TextStyle(fontSize: 13, color: b.muted)),
              )
            else
              const Spacer(),
            FilledButton(
              onPressed: ready ? widget.state.finishSetup : null,
              child: const Text('Start translating'),
            ),
          ]);
        },
      ),
      const SizedBox(height: 24),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 940;
    if (wide) {
      return Scaffold(
        body: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(flex: 5, child: _intro(context, tall: true)),
          Expanded(
            flex: 6,
            child: SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: ListView(padding: const EdgeInsets.fromLTRB(44, 52, 44, 24), children: [_content(context)]),
                ),
              ),
            ),
          ),
        ]),
      );
    }
    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        _intro(context, tall: false),
        Padding(padding: const EdgeInsets.fromLTRB(16, 24, 16, 16), child: _content(context)),
      ]),
    );
  }
}
