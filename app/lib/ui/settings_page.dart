import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../engine/model_manager.dart';
import 'theme.dart';
import 'widgets.dart';

String modeLabel(Mode m) => switch (m) { Mode.auto => 'Auto', Mode.fast => 'Fast', Mode.best => 'Best' };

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
      'Ready' => 'Ready · offline',
      'Loading models…' || 'Starting…' => 'Loading models…',
      'Cloud only' => 'Cloud only',
      'No model installed' => 'No model installed',
      _ => 'Needs attention',
    };

const _modelLook = {
  'lite': (Icons.bolt_rounded, 'saffron'),
  'full': (Icons.diamond_outlined, 'lapis'),
  'egypt': (Icons.auto_awesome_outlined, 'terracotta'),
};

/// Model management, shared by first-run setup and Settings.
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

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    Color tint(String name) => switch (name) { 'saffron' => b.saffron, 'terracotta' => b.terracotta, _ => b.lapis };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final m in catalog)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            padding: const EdgeInsets.all(18),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tint(_modelLook[m.id]!.$2).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_modelLook[m.id]!.$1, color: tint(_modelLook[m.id]!.$2)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(m.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: b.ink)),
                    if (widget.recommended.contains(m.id))
                      Tag('Recommended', icon: Icons.star_rounded, color: b.saffron, filled: true),
                    Text(m.sizeLabel, style: TextStyle(fontSize: 12.5, color: b.muted)),
                  ]),
                  const SizedBox(height: 3),
                  Text(m.blurb, style: TextStyle(fontSize: 13.5, color: b.muted, height: 1.4)),
                  const SizedBox(height: 12),
                  _state(context, m),
                ]),
              ),
            ]),
          ),
        ),
      if (_error != null)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
    ]);
  }

  Widget _state(BuildContext context, ModelInfo m) {
    final b = Brand.of(context);
    final p = _progress[m.id];
    if (p != null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(value: p >= 1 ? null : p, minHeight: 6, backgroundColor: b.surfaceAlt),
        ),
        Row(children: [
          Text(p >= 1 ? 'Verifying…' : '${(p * 100).toStringAsFixed(1)} %  ·  ${m.sizeLabel}',
              style: TextStyle(fontSize: 12.5, color: b.muted)),
          const Spacer(),
          TextButton(onPressed: () => _cancel[m.id] = true, child: const Text('Pause')),
        ]),
      ]);
    }
    if (mm.installed(m)) {
      return Row(children: [
        Icon(Icons.check_circle_rounded, color: b.success, size: 18),
        const SizedBox(width: 6),
        Text('Installed', style: TextStyle(color: b.success, fontWeight: FontWeight.w600)),
        const Spacer(),
        TextButton(
            onPressed: () async {
              await mm.remove(m);
              await widget.state.loadEngines();
              setState(() {});
            },
            child: Text('Remove', style: TextStyle(color: b.muted))),
      ]);
    }
    final hosted = m.url.isNotEmpty;
    return Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      FilledButton.icon(
          onPressed: hosted ? () => _download(m) : null,
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Download')),
      OutlinedButton.icon(
          onPressed: () => _import(m), icon: const Icon(Icons.folder_open_outlined, size: 18), label: const Text('Import file')),
      if (!hosted) Text('Download coming soon', style: TextStyle(fontSize: 12.5, color: b.muted)),
    ]);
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
    final compact = MediaQuery.sizeOf(context).width < 700;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final healthy = engineColor(context, state) != Theme.of(context).colorScheme.error;
        final modes = [
          for (final (m, icon, text) in [
            (Mode.auto, Icons.auto_awesome_outlined, 'Instant draft, then the best result'),
            (Mode.fast, Icons.bolt_rounded, 'Small model only. Quickest'),
            (Mode.best, Icons.diamond_outlined, 'Large model only. Highest quality'),
          ])
            _ModeCard(
              label: modeLabel(m),
              icon: icon,
              text: text,
              selected: state.mode == m,
              onTap: () => state.setMode(m),
            ),
        ];
        return PageFrame(
          maxWidth: 880,
          child: ListView(children: [
            const PageHeader(title: 'Settings', subtitle: 'Everything runs on this device unless you turn on the online boost.'),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 6), child: StatusDot(engineColor(context, state), size: 9)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(engineSummary(state), style: TextStyle(fontWeight: FontWeight.w600, color: b.ink)),
                    if (!healthy)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(state.engineStatus, style: TextStyle(fontSize: 13, color: b.muted)),
                      ),
                  ]),
                ),
              ]),
            ),
            const SectionTitle('Translation models'),
            ModelsSection(state: state),
            const SectionTitle('Quality and speed'),
            if (compact)
              ...[for (final m in modes) Padding(padding: const EdgeInsets.only(bottom: 8), child: m)]
            else
              IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final (i, m) in modes.indexed) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: m)],
                ]),
              ),
            const SizedBox(height: 10),
            Panel(
              padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
              child: _SwitchRow(
                icon: Icons.memory_rounded,
                title: 'Run the Best model on the graphics card',
                text: 'Much faster with a GPU that has 6 GB or more',
                value: state.fullOnGpu,
                onChanged: state.setFullOnGpu,
              ),
            ),
            const SectionTitle('Appearance'),
            Align(
              alignment: Alignment.centerLeft,
              child: ValueListenableBuilder(
                valueListenable: state.themeMode,
                builder: (context, mode, _) => SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_outlined)),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                  ],
                  selected: {mode},
                  onSelectionChanged: (v) => state.setTheme(v.first),
                ),
              ),
            ),
            const SectionTitle('Online boost', subtitle: 'Optional. Uses Google Gemini when there is internet.'),
            Panel(
              padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _SwitchRow(
                  icon: Icons.cloud_outlined,
                  title: 'Use Google Gemini when online',
                  text: 'Free key from aistudio.google.com. Text is sent to Google; '
                      'falls back to the offline models automatically.',
                  value: state.cloudEnabled,
                  onChanged: (v) => state.setCloud(enabled: v),
                ),
                if (state.cloudEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 12, 6, 4),
                    child: TextField(
                      controller: _key,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Gemini API key',
                        prefixIcon: const Icon(Icons.key_rounded),
                        fillColor: b.paper,
                      ),
                      onChanged: (v) => state.setCloud(key: v),
                    ),
                  ),
              ]),
            ),
            const SectionTitle('About'),
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Logo(size: 52),
                  const SizedBox(width: 16),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Contexto', style: serif(30, color: b.ink)),
                    Text('Version 1.0  ·  Graduation project', style: TextStyle(fontSize: 13, color: b.muted)),
                  ]),
                ]),
                const SizedBox(height: 16),
                Text(
                  'Offline, context-aware translation between English, Arabic (Standard and Egyptian) and Spanish '
                  '(Spain and Latin America).',
                  style: TextStyle(color: b.ink, height: 1.5),
                ),
                const SizedBox(height: 12),
                Text(
                  'Built with Hy-MT3 by Tencent (Apache-2.0) running on llama.cpp, with an Egyptian Arabic fine-tune '
                  'trained on ArzEn-MultiGenre and MADAR. Dictionary from Wiktionary (CC BY-SA) and example sentences '
                  'from Tatoeba (CC BY). Fonts: IBM Plex Sans Arabic, Instrument Serif and Amiri (SIL OFL).',
                  style: TextStyle(fontSize: 13, color: b.muted, height: 1.55),
                ),
              ]),
            ),
            const SizedBox(height: 24),
          ]),
        );
      },
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow(
      {required this.icon, required this.title, required this.text, required this.value, required this.onChanged});

  final IconData icon;
  final String title, text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Row(children: [
      Icon(icon, color: b.muted),
      const SizedBox(width: 16),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: b.ink)),
          const SizedBox(height: 2),
          Text(text, style: TextStyle(fontSize: 13, color: b.muted, height: 1.4)),
        ]),
      ),
      const SizedBox(width: 12),
      Switch(value: value, onChanged: onChanged),
    ]);
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard(
      {required this.label, required this.icon, required this.text, required this.selected, required this.onTap});

  final String label, text;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: selected ? b.action.withValues(alpha: 0.08) : b.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: selected ? b.action : b.line, width: selected ? 1.8 : 1),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 20, color: selected ? b.action : b.muted),
                const Spacer(),
                AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.check_circle_rounded, size: 18, color: b.action),
                ),
              ]),
              const SizedBox(height: 10),
              Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: b.ink)),
              const SizedBox(height: 2),
              Text(text, style: TextStyle(fontSize: 12.5, color: b.muted, height: 1.4)),
            ]),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------------------ first run

/// First run: assess hardware, recommend a model pack, let the user install it.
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

  Widget _hero(BuildContext context, {required bool tall}) {
    final b = Brand.of(context);
    const features = [
      (Icons.wifi_off_rounded, 'Works fully offline', 'Your text never leaves this device.'),
      (Icons.theater_comedy_outlined, 'Understands tone and context', 'Formal, friendly, legal, medical, and the situation you describe.'),
      (Icons.diversity_3_outlined, 'Speaks like people do', 'Egyptian and Standard Arabic. Spanish from Spain and Latin America.'),
    ];
    return Container(
      decoration: BoxDecoration(gradient: b.panel),
      child: Tiled(
        color: b.saffron.withValues(alpha: 0.09),
        cell: 84,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(tall ? 56 : 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: tall ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                Logo(size: tall ? 68 : 52),
                SizedBox(height: tall ? 30 : 18),
                Text('Contexto', style: serif(tall ? 72 : 52, color: b.onPanel)),
                const SizedBox(height: 8),
                Text('Translate meaning,\nnot just words.',
                    style: serif(tall ? 34 : 26, color: b.saffron, style: FontStyle.italic, height: 1.15)),
                if (tall) ...[
                  const SizedBox(height: 44),
                  for (final (icon, title, text) in features)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 22),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: b.onPanel.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: b.onPanel.withValues(alpha: 0.12)),
                          ),
                          child: Icon(icon, size: 20, color: b.saffron),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(title, style: TextStyle(color: b.onPanel, fontWeight: FontWeight.w600, fontSize: 15)),
                            const SizedBox(height: 2),
                            Text(text, style: TextStyle(color: b.onPanelMuted, fontSize: 13.5, height: 1.4)),
                          ]),
                        ),
                      ]),
                    ),
                  const SizedBox(height: 18),
                  Text('Hello  ·  Hola  ·  أهلاً', style: serif(26, color: b.onPanel.withValues(alpha: 0.55))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, {required bool wide}) {
    final b = Brand.of(context);
    final hw = _hw;
    final rec = hw?.recommend();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Set up your translator', style: serif(wide ? 42 : 34, color: b.ink)),
      const SizedBox(height: 8),
      Text(
        'Contexto checked this device and picked the models that will run well on it. '
        'You can change this any time in Settings.',
        style: TextStyle(color: b.muted, height: 1.5),
      ),
      const SectionTitle('This device'),
      Panel(
        padding: const EdgeInsets.all(18),
        child: hw == null
            ? Row(children: [
                SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: b.saffron)),
                const SizedBox(width: 14),
                Text('Checking your device…', style: TextStyle(color: b.muted)),
              ])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: b.lapis.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                  child: Icon(Icons.memory_rounded, color: b.lapis),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      Tag('${hw.ramGb.toStringAsFixed(0)} GB RAM', color: b.lapis, filled: true),
                      if (hw.gpuName != null)
                        Tag('${hw.gpuName!.replaceAll(RegExp(r'NVIDIA |GeForce |AMD |\(TM\)|\(R\)'), '')} · '
                            '${hw.vramGb.toStringAsFixed(0)} GB',
                            color: b.lapis, filled: true),
                    ]),
                    const SizedBox(height: 10),
                    Text(rec!.why, style: TextStyle(color: b.ink, height: 1.45)),
                  ]),
                ),
              ]),
      ),
      const SectionTitle('Models'),
      ModelsSection(state: widget.state, recommended: rec?.models ?? const []),
      const SizedBox(height: 20),
      ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final ready = engineModels.any(widget.state.models.installed);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FilledButton(
              onPressed: ready ? widget.state.finishSetup : null,
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 20)),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('Start translating', style: TextStyle(fontSize: 15.5)),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 20),
              ]),
            ),
            if (!ready)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('Install at least one translation model to continue.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: b.muted)),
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
          Expanded(flex: 5, child: _hero(context, tall: true)),
          Expanded(
            flex: 6,
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(48, 56, 48, 24),
                    children: [_content(context, wide: true)],
                  ),
                ),
              ),
            ),
          ),
        ]),
      );
    }
    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        _hero(context, tall: false),
        Padding(padding: const EdgeInsets.fromLTRB(20, 28, 20, 20), child: _content(context, wide: false)),
      ]),
    );
  }
}
