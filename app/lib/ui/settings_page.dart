import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../engine/model_manager.dart';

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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final m in catalog)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(m.name, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(width: 8),
                if (widget.recommended.contains(m.id)) const Chip(label: Text('Recommended')),
                const Spacer(),
                Text(m.sizeLabel),
              ]),
              Text(m.blurb),
              const SizedBox(height: 8),
              if (_progress[m.id] != null) ...[
                LinearProgressIndicator(value: _progress[m.id]),
                Row(children: [
                  Text(_progress[m.id]! >= 1 ? 'Verifying…' : '${(_progress[m.id]! * 100).toStringAsFixed(1)} %'),
                  const Spacer(),
                  TextButton(onPressed: () => _cancel[m.id] = true, child: const Text('Pause')),
                ]),
              ] else if (mm.installed(m))
                Row(children: [
                  const Icon(Icons.check_circle, color: Colors.green),
                  const SizedBox(width: 6),
                  const Text('Installed'),
                  const Spacer(),
                  TextButton(
                      onPressed: () async {
                        await mm.remove(m);
                        await widget.state.loadEngines();
                        setState(() {});
                      },
                      child: const Text('Remove')),
                ])
              else
                Wrap(spacing: 8, children: [
                  FilledButton.icon(
                      onPressed: () => _download(m), icon: const Icon(Icons.download), label: const Text('Download')),
                  OutlinedButton.icon(
                      onPressed: () => _import(m),
                      icon: const Icon(Icons.folder_open),
                      label: const Text('Import file (offline)')),
                ]),
            ]),
          ),
        ),
      if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
    ]);
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => ListView(padding: const EdgeInsets.all(12), children: [
        Text('Translation models', style: Theme.of(context).textTheme.titleLarge),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text('Status: ${state.engineStatus}'),
        ),
        ModelsSection(state: state),
        const SizedBox(height: 16),
        Text('Quality / speed', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        SegmentedButton<Mode>(
          segments: const [
            ButtonSegment(value: Mode.auto, label: Text('Auto'), icon: Icon(Icons.auto_awesome)),
            ButtonSegment(value: Mode.fast, label: Text('Fast'), icon: Icon(Icons.bolt)),
            ButtonSegment(value: Mode.best, label: Text('Best'), icon: Icon(Icons.workspace_premium)),
          ],
          selected: {state.mode},
          onSelectionChanged: (v) => state.setMode(v.first),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text('Auto shows an instant draft from the fast model, then replaces it with the best result.'),
        ),
        SwitchListTile(
          title: const Text('Run the Best model on the graphics card'),
          subtitle: const Text('Much faster if you have a GPU with 6 GB or more'),
          value: state.fullOnGpu,
          onChanged: state.setFullOnGpu,
        ),
        const Divider(height: 32),
        Text('Online boost (optional)', style: Theme.of(context).textTheme.titleLarge),
        SwitchListTile(
          title: const Text('Use Google Gemini when online'),
          subtitle: const Text(
              'Free key from aistudio.google.com. Text is sent to Google (free tier may be used for training). '
              'Falls back to offline automatically.'),
          value: state.cloudEnabled,
          onChanged: (v) => state.setCloud(enabled: v),
        ),
        if (state.cloudEnabled)
          TextField(
            controller: TextEditingController(text: state.cloudKey),
            obscureText: true,
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Gemini API key'),
            onSubmitted: (v) => state.setCloud(key: v),
            onTapOutside: (_) {},
            onChanged: (v) => state.setCloud(key: v),
          ),
      ]),
    );
  }
}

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
    Hardware.assess().then((h) async {
      await widget.state.setFullOnGpu(h.recommend().fullOnGpu);
      if (mounted) setState(() => _hw = h);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hw = _hw;
    final rec = hw?.recommend();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.all(20), children: [
              Text('Welcome', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              const Text('Translations run fully offline on this device. Pick the language models to install.'),
              const SizedBox(height: 16),
              if (hw == null)
                const ListTile(leading: CircularProgressIndicator(), title: Text('Checking your device…'))
              else
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.memory),
                    title: Text('${hw.ramGb.toStringAsFixed(0)} GB RAM'
                        '${hw.gpuName != null ? ' · ${hw.gpuName} (${hw.vramGb.toStringAsFixed(0)} GB)' : ''}'),
                    subtitle: Text(rec!.why),
                  ),
                ),
              const SizedBox(height: 8),
              ModelsSection(state: widget.state, recommended: rec?.models ?? const []),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: widget.state,
                builder: (context, _) => FilledButton(
                  onPressed: widget.state.models.installed(catalog.first) || widget.state.models.installed(catalog.last)
                      ? widget.state.finishSetup
                      : null,
                  child: const Padding(padding: EdgeInsets.all(12), child: Text('Start translating')),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
