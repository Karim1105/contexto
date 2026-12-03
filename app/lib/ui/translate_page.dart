import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/spec.dart';

class TranslatePage extends StatefulWidget {
  const TranslatePage({super.key, required this.state});

  final AppState state;

  @override
  State<TranslatePage> createState() => _TranslatePageState();
}

class _TranslatePageState extends State<TranslatePage> {
  late final _input = TextEditingController(text: widget.state.input);
  final _context = TextEditingController();
  // Buttons and chips take keyboard focus on desktop; give it back to the text box so the
  // user can keep typing after switching language or preset.
  final _focus = FocusNode();
  bool _showContext = false;

  AppState get s => widget.state;

  @override
  void dispose() {
    _input.dispose();
    _context.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        if (_input.text != s.input) _input.text = s.input;
        final wide = MediaQuery.sizeOf(context).width > 900;
        final panes = [Expanded(child: _source(context)), const SizedBox(width: 12, height: 12), Expanded(child: _target(context))];
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _langBar(context),
              const SizedBox(height: 8),
              _presets(),
              if (_showContext) ...[const SizedBox(height: 8), _contextBox()],
              const SizedBox(height: 8),
              Expanded(child: wide ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: panes) : Column(children: panes)),
            ],
          ),
        );
      },
    );
  }

  Widget _langBar(BuildContext context) {
    DropdownButton<String> dd(String value, List<String> items, ValueChanged<String> on) => DropdownButton<String>(
          value: value,
          isExpanded: true,
          underline: const SizedBox(),
          items: [for (final l in items) DropdownMenuItem(value: l, child: Text(langLabels[l]!, overflow: TextOverflow.ellipsis))],
          onChanged: (v) {
            if (v != null) on(v);
            _focus.requestFocus();
          },
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          Expanded(child: dd(s.src, sourceLangs, (v) => s.setLangs(v, s.tgt))),
          IconButton(
            tooltip: 'Swap',
            icon: const Icon(Icons.swap_horiz),
            onPressed: () {
              s.swap(s.output);
              s.translate();
              _focus.requestFocus();
            },
          ),
          Expanded(child: dd(s.tgt, targetsFor(s.src), (v) {
            s.setLangs(s.src, v);
            s.translate();
          })),
        ]),
      ),
    );
  }

  Widget _presets() => SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final p in presetLabels.keys)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(presetLabels[p]!),
                selected: s.preset == p,
                onSelected: (_) {
                  s.setPreset(p);
                  s.translate();
                  _focus.requestFocus();
                },
              ),
            ),
          ActionChip(
            avatar: Icon(_showContext ? Icons.expand_less : Icons.add_comment_outlined, size: 18),
            label: const Text('Context'),
            onPressed: () {
              setState(() => _showContext = !_showContext);
              if (!_showContext) _focus.requestFocus(); // opening it focuses the context box (autofocus)
            },
          ),
        ]),
      );

  Widget _contextBox() => TextField(
        key: const Key('context'),
        controller: _context,
        autofocus: true,
        minLines: 1,
        maxLines: 3,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: 'What is this about? (optional)',
          hintText: 'e.g. "A waiter talking to a customer" or "Email to my professor"',
        ),
        onChanged: (v) {
          s.context = v;
          s.onInput(s.input);
        },
      );

  Widget _source(BuildContext context) => Card(
        child: Column(children: [
          Expanded(
            child: TextField(
              key: const Key('source'),
              controller: _input,
              focusNode: _focus,
              maxLines: null,
              expands: true,
              textDirection: isRtl(s.src) ? TextDirection.rtl : TextDirection.ltr,
              style: Theme.of(context).textTheme.titleMedium,
              decoration: InputDecoration(
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
                hintText: 'Type or paste text (${langLabels[s.src]})',
              ),
              onChanged: s.onInput,
            ),
          ),
          Row(children: [
            const SizedBox(width: 8),
            Text('${_input.text.length} chars', style: Theme.of(context).textTheme.bodySmall),
            const Spacer(),
            IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close),
                onPressed: () {
                  _input.clear();
                  s.onInput('');
                }),
            Padding(
              padding: const EdgeInsets.all(8),
              child: FilledButton.icon(
                onPressed: s.busy ? s.cancel : s.translate,
                icon: Icon(s.busy ? Icons.stop : Icons.translate),
                label: Text(s.busy ? 'Stop' : 'Translate'),
              ),
            ),
          ]),
        ]),
      );

  Widget _target(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Column(children: [
        if (s.busy) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: s.error != null
                  ? Text(s.error!, style: TextStyle(color: theme.colorScheme.error))
                  : SelectableText(
                      s.output.isEmpty ? '' : s.output,
                      textDirection: isRtl(s.tgt) ? TextDirection.rtl : TextDirection.ltr,
                      style: theme.textTheme.titleMedium?.copyWith(
                          color: s.preview ? theme.colorScheme.onSurfaceVariant : null,
                          fontStyle: s.preview ? FontStyle.italic : null),
                    ),
            ),
          ),
        ),
        Row(children: [
          const SizedBox(width: 12),
          if (s.outputEngine.isNotEmpty)
            Chip(
              visualDensity: VisualDensity.compact,
              avatar: Icon(s.preview ? Icons.bolt : Icons.verified_outlined, size: 16),
              label: Text(s.preview ? 'Draft · refining…' : s.outputEngine),
            ),
          const Spacer(),
          IconButton(
            tooltip: 'Copy',
            icon: const Icon(Icons.copy),
            onPressed: s.output.isEmpty
                ? null
                : () {
                    Clipboard.setData(ClipboardData(text: s.output));
                    _focus.requestFocus();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied')));
                  },
          ),
        ]),
      ]),
    );
  }
}
