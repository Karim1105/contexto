import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../core/spec.dart';
import '../core/text_tools.dart';
import 'theme.dart';
import 'widgets.dart';

const _sceneIdeas = [
  'A waiter talking to a customer',
  'Email to my professor',
  'Chatting with a close friend',
  'A data analyst presenting a report',
];

/// Shown in the empty source box: each one shows off something the app does.
const _examples = [
  (src: 'ar-EG', tgt: 'es-ES', preset: 'friendly', ctx: '', text: 'الواد ده دمه خفيف أوي.', note: 'Egyptian idiom'),
  (src: 'en', tgt: 'es-419', preset: 'formal', ctx: '', text: 'Could you send me the report before Friday?', note: 'Formal'),
  (src: 'es', tgt: 'en', preset: 'friendly', ctx: '', text: 'Me tomó el pelo con lo del examen.', note: 'Spanish idiom'),
  (
    src: 'en',
    tgt: 'es-ES',
    preset: 'general',
    ctx: 'A data analyst talking to a manager about a report.',
    text: 'Your table is ready.',
    note: 'With context'
  ),
];

class TranslatePage extends StatefulWidget {
  const TranslatePage({super.key, required this.state, required this.onLookup});

  final AppState state;

  /// Look a selected word up in the dictionary: (word, its language, the other side's language).
  final void Function(String word, String lang, String other) onLookup;

  @override
  State<TranslatePage> createState() => _TranslatePageState();
}

class _TranslatePageState extends State<TranslatePage> {
  late final _input = TextEditingController(text: widget.state.input);
  late final _context = TextEditingController(text: widget.state.context);
  // Buttons and tabs take keyboard focus on desktop; give it back to the text box so the
  // user can keep typing after switching language or tone.
  final _focus = FocusNode();
  bool _showContext = false;
  double _swapTurns = 0;

  AppState get s => widget.state;

  @override
  void dispose() {
    _input.dispose();
    _context.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _setContext(String v) {
    s.context = v;
    s.onInput(s.input);
    setState(() {});
  }

  void _tryExample(({String src, String tgt, String preset, String ctx, String text, String note}) e) {
    s.setLangs(e.src, e.tgt);
    s.setPreset(e.preset);
    s.context = e.ctx;
    _context.text = e.ctx;
    setState(() => _showContext = e.ctx.isNotEmpty);
    s.input = e.text;
    s.translate();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        if (_input.text != s.input) _input.text = s.input;
        final width = MediaQuery.sizeOf(context).width;
        final compact = width < 700;
        final wide = width >= 980;
        return PageFrame(
          maxWidth: 1320,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: _toneTabs(context)),
              const SizedBox(width: 8),
              _contextButton(context),
            ]),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _showContext ? _contextBox(context) : const SizedBox(width: double.infinity),
            ),
            SizedBox(height: compact ? 10 : 16),
            Expanded(child: _panes(context, wide)),
          ]),
        );
      },
    );
  }

  // ---------------------------------------------------------------- tone + context

  Widget _toneTabs(BuildContext context) {
    final b = Brand.of(context);
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: b.line))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final p in presetLabels.keys)
            _ToneTab(
              label: presetLabels[p]!,
              hint: presetHints[p]!,
              selected: s.preset == p,
              onTap: () {
                s.setPreset(p);
                s.translate();
                _focus.requestFocus();
              },
            ),
        ]),
      ),
    );
  }

  Widget _contextButton(BuildContext context) {
    final b = Brand.of(context);
    final hasContext = s.context.trim().isNotEmpty;
    return Tooltip(
      message: 'Describe the situation so the right words are chosen',
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: _showContext || hasContext ? b.ink : b.muted,
          backgroundColor: _showContext ? b.surfaceAlt : null,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        onPressed: () {
          setState(() => _showContext = !_showContext);
          if (!_showContext) _focus.requestFocus(); // opening it focuses the context box (autofocus)
        },
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.edit_note_rounded, size: 20),
          const SizedBox(width: 6),
          const Text('Context'),
          if (hasContext && !_showContext) ...[const SizedBox(width: 6), StatusDot(b.saffron, size: 6)],
        ]),
      ),
    );
  }

  Widget _contextBox(BuildContext context) {
    final b = Brand.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          key: const Key('context'),
          controller: _context,
          autofocus: true,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'What is this about? (optional)',
            hintText: 'Who is talking, to whom, about what',
            suffixIcon: _context.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear context',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      _context.clear();
                      _setContext('');
                    }),
          ),
          onChanged: _setContext,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 4, children: [
            Text('For example: ', style: TextStyle(fontSize: 13, color: b.muted)),
            for (final (i, idea) in _sceneIdeas.indexed) ...[
              if (i > 0) Text('  ·  ', style: TextStyle(fontSize: 13, color: b.line)),
              LinkText(idea, style: TextStyle(fontSize: 13, color: b.ink), onTap: () {
                _context.text = idea;
                _setContext(idea);
              }),
            ],
          ]),
        ),
      ]),
    );
  }

  // ---------------------------------------------------------------- panes

  Widget _panes(BuildContext context, bool wide) {
    const gap = 14.0, swapSize = 40.0;
    return LayoutBuilder(builder: (context, c) {
      final panes = wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: _source(context)),
              const SizedBox(width: gap),
              Expanded(child: _target(context, wide)),
            ])
          : Column(children: [
              Expanded(child: _source(context)),
              const SizedBox(height: gap),
              Expanded(child: _target(context, wide)),
            ]);
      return Stack(children: [
        Positioned.fill(child: panes),
        Positioned(
          left: (c.maxWidth - swapSize) / 2,
          top: wide ? 9 : (c.maxHeight - swapSize) / 2,
          child: _swapButton(context, wide, swapSize),
        ),
      ]);
    });
  }

  Widget _swapButton(BuildContext context, bool wide, double size) {
    final b = Brand.of(context);
    return Tooltip(
      message: 'Swap',
      child: Material(
        color: b.surface,
        shape: CircleBorder(side: BorderSide(color: b.line)),
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.2),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            setState(() => _swapTurns += 0.5);
            s.swap(s.output);
            s.translate();
            _focus.requestFocus();
          },
          child: SizedBox.square(
            dimension: size,
            child: AnimatedRotation(
              turns: _swapTurns,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              child: Icon(wide ? Icons.swap_horiz : Icons.swap_vert, color: b.ink, size: 20),
            ),
          ),
        ),
      ),
    );
  }

  /// The text selection menu, with "Look up" first when a word or short phrase is selected.
  Widget _menu(EditableTextState st, String lang, String other) {
    final v = st.textEditingValue;
    final sel = v.selection.isValid ? v.selection.textInside(v.text).trim() : '';
    final items = [...st.contextMenuButtonItems];
    if (sel.isNotEmpty && sel.split(RegExp(r'\s+')).length <= 3) {
      items.insert(
        0,
        ContextMenuButtonItem(
          label: 'Look up “${sel.length > 18 ? '${sel.substring(0, 17)}…' : sel}”',
          onPressed: () {
            ContextMenuController.removeAny();
            widget.onLookup(sel.replaceAll(RegExp(r'[.,;:!?¿¡"“”«»()]'), ''), lang, other);
          },
        ),
      );
    }
    return AdaptiveTextSelectionToolbar.buttonItems(anchors: st.contextMenuAnchors, buttonItems: items);
  }

  TextStyle _textStyle(String lang, bool compact, Color color) =>
      TextStyle(fontSize: isRtl(lang) ? (compact ? 21 : 23) : (compact ? 18 : 20), height: 1.55, color: color);

  Widget _source(BuildContext context) {
    final b = Brand.of(context);
    final compact = MediaQuery.sizeOf(context).width < 700;
    final rtl = isRtl(s.src);
    final empty = _input.text.isEmpty;
    return Container(
      decoration: BoxDecoration(
        color: b.surface,
        borderRadius: BorderRadius.circular(paneRadius),
        border: Border.all(color: b.line),
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
          child: Row(children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: _LangButton(
                  key: const Key('src-lang'),
                  code: s.src,
                  options: sourceLangs,
                  onPanel: false,
                  onSelected: (v) {
                    s.setLangs(v, s.tgt);
                    s.translate();
                    _focus.requestFocus();
                  },
                ),
              ),
            ),
          ]),
        ),
        Expanded(
          child: LayoutBuilder(builder: (context, c) {
            final fit = empty ? ((c.maxHeight - 110) / 41).floor().clamp(0, _examples.length) : 0;
            return Stack(children: [
              Positioned.fill(
                child: CallbackShortcuts(
                  bindings: {const SingleActivator(LogicalKeyboardKey.enter, control: true): s.translate},
                  child: TextField(
                    key: const Key('source'),
                    controller: _input,
                    focusNode: _focus,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    style: _textStyle(s.src, compact, b.ink),
                    contextMenuBuilder: (context, st) => _menu(st, s.src, s.tgt),
                    decoration: InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      hintText: rtl ? 'اكتب أو الصق النص هنا' : 'Type or paste text',
                      hintStyle: TextStyle(color: b.muted.withValues(alpha: 0.7)),
                    ),
                    onChanged: s.onInput,
                  ),
                ),
              ),
              if (fit > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 4,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                      child: Text('Or try one of these', style: TextStyle(fontSize: 12.5, color: b.muted)),
                    ),
                    for (final e in _examples.take(fit)) _ExampleRow(example: e, onTap: () => _tryExample(e)),
                  ]),
                ),
            ]);
          }),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 10, 10),
          child: Row(children: [
            if (!empty) Text('${_input.text.characters.length} characters', style: TextStyle(fontSize: 12, color: b.muted)),
            const Spacer(),
            if (!empty)
              IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () {
                  _input.clear();
                  s.onInput('');
                  _focus.requestFocus();
                },
              ),
            const SizedBox(width: 4),
            Tooltip(
              message: s.busy ? 'Stop' : 'Ctrl + Enter',
              child: FilledButton(
                onPressed: s.busy ? s.cancel : s.translate,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13)),
                child: Text(s.busy ? 'Stop' : 'Translate'),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _target(BuildContext context, bool wide) {
    final b = Brand.of(context);
    final compact = MediaQuery.sizeOf(context).width < 700;
    final rtl = isRtl(s.tgt);
    final idioms = s.output.isEmpty || s.busy || s.error != null
        ? const <IdiomMatch>[]
        : s.glossary.matchesFor(s.input, s.src, s.tgt).where((m) => !m.quiet).toList();
    final style = _textStyle(s.tgt, compact, s.preview ? b.onPanelMuted : b.onPanel);
    final quiet = TextStyle(fontSize: 14.5, height: 1.5, color: b.onPanelMuted);

    Widget body;
    if (s.error != null) {
      body = Text(s.error!, style: TextStyle(color: b.onPanel, height: 1.5));
    } else if (s.output.isEmpty) {
      final loading = s.engineStatus == 'Loading models…' || s.engineStatus == 'Starting…';
      body = loading
          ? Row(children: [
              SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2, color: b.saffron)),
              const SizedBox(width: 12),
              Flexible(child: Text('Loading the models. The first time takes a few seconds.', style: quiet)),
            ])
          : s.engineStatus == 'No model installed'
              ? Text('No translation model is installed yet. Add one in Settings.', style: quiet)
              : Text(s.busy ? 'Translating…' : 'Translation',
                  style: style.copyWith(color: b.onPanelMuted.withValues(alpha: s.busy ? 1 : 0.6)));
    } else if (s.busy) {
      // Streaming: plain text with a caret; becomes selectable once finished.
      body = Text.rich(
        TextSpan(children: [
          TextSpan(text: s.output),
          WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Caret(color: b.saffron)),
        ]),
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        style: style.copyWith(fontStyle: s.preview ? FontStyle.italic : null),
      );
    } else {
      body = SelectableText(
        s.output,
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        style: style,
        contextMenuBuilder: (context, st) => _menu(st, s.tgt, s.src),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: b.panel, borderRadius: BorderRadius.circular(paneRadius)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: 2, child: s.busy ? LinearProgressIndicator(color: b.saffron) : null),
        Padding(
          padding: EdgeInsets.fromLTRB(wide ? 28 : 10, 4, 18, 0),
          child: Row(children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: _LangButton(
                  key: const Key('tgt-lang'),
                  code: s.tgt,
                  options: targetsFor(s.src),
                  onPanel: true,
                  onSelected: (v) {
                    s.setLangs(s.src, v);
                    s.translate();
                    _focus.requestFocus();
                  },
                ),
              ),
            ),
            Text(_engineLabel(), style: TextStyle(fontSize: 12.5, color: s.preview ? b.saffron : b.onPanelMuted)),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(crossAxisAlignment: rtl ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
              SizedBox(width: double.infinity, child: body),
              if (idioms.isNotEmpty) ...[
                const SizedBox(height: 22),
                for (final m in idioms.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: IntrinsicHeight(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Container(width: 2, color: b.saffron),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(text: m.phrase, style: TextStyle(color: b.onPanel, fontWeight: FontWeight.w600)),
                              TextSpan(text: m.region == null ? '  is an idiom here: ' : '  is slang from ${m.region}: '),
                              TextSpan(text: '“${m.meaning}”', style: TextStyle(color: b.onPanel)),
                            ]),
                            style: TextStyle(fontSize: 13, height: 1.5, color: b.onPanelMuted),
                          ),
                        ),
                      ]),
                    ),
                  ),
              ],
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 10, 8),
          child: Row(children: [
            Expanded(
              child: Text(_status(),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: b.onPanelMuted.withValues(alpha: 0.9))),
            ),
            IconButton(
              tooltip: 'Copy',
              color: b.onPanel,
              disabledColor: b.onPanelMuted.withValues(alpha: 0.35),
              icon: const Icon(Icons.content_copy_rounded, size: 19),
              onPressed: s.output.isEmpty
                  ? null
                  : () {
                      Clipboard.setData(ClipboardData(text: s.output));
                      _focus.requestFocus();
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(const SnackBar(content: Text('Copied')));
                    },
            ),
          ]),
        ),
      ]),
    );
  }

  bool get _egyptian => (s.src == 'ar-EG' || s.tgt == 'ar-EG') && s.models.installed(s.models.byId('egypt'));

  String _engineLabel() {
    final e = s.outputEngine;
    if (s.output.isEmpty || e.isEmpty || e == 'cached') return '';
    if (s.preview) return 'Draft';
    if (e.contains('Best')) return _egyptian ? 'Hy-MT3 7B + Egyptian adapter' : 'Hy-MT3 7B';
    if (e.contains('Fast')) return 'Hy-MT3 1.8B';
    return e;
  }

  String _status() {
    if (s.busy) return s.preview ? 'Quick draft. The 7B model is refining it…' : '';
    final t = s.took;
    if (s.output.isEmpty || t == null) return '';
    if (t == Duration.zero) return 'Translated earlier';
    final secs = (t.inMilliseconds / 1000).toStringAsFixed(1);
    final online = !(s.outputEngine.contains('Best') || s.outputEngine.contains('Fast'));
    return '$secs s, ${online ? 'online' : 'on this device'}';
  }
}

class _ExampleRow extends StatelessWidget {
  const _ExampleRow({required this.example, required this.onTap});

  final ({String src, String tgt, String preset, String ctx, String text, String note}) example;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final rtl = isRtl(example.src);
    return InkWell(
      onTap: onTap,
      hoverColor: b.surfaceAlt.withValues(alpha: 0.6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
        child: Row(children: [
          Expanded(
            child: Text(example.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                textAlign: TextAlign.start,
                style: TextStyle(fontSize: rtl ? 16 : 14.5, color: b.ink)),
          ),
          const SizedBox(width: 14),
          Text(example.note, style: TextStyle(fontSize: 12, color: b.muted)),
        ]),
      ),
    );
  }
}

/// Language picker: "Arabic  Egyptian ▾", with native names in the menu.
class _LangButton extends StatelessWidget {
  const _LangButton(
      {super.key, required this.code, required this.options, required this.onPanel, required this.onSelected});

  final String code;
  final List<String> options;
  final bool onPanel;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final info = langInfo[code]!;
    final fg = onPanel ? b.onPanel : b.ink;
    final sub = onPanel ? b.onPanelMuted : b.muted;
    return PopupMenuButton<String>(
      tooltip: 'Change language',
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final o in options)
          PopupMenuItem(
            value: o,
            height: 44,
            child: SizedBox(
              width: 250,
              child: Row(children: [
                Text(langInfo[o]!.name,
                    style: TextStyle(fontWeight: o == code ? FontWeight.w600 : FontWeight.w500, color: b.ink)),
                if (langInfo[o]!.variant.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Text(langInfo[o]!.variant, style: TextStyle(color: b.muted)),
                ],
                const Spacer(),
                Text(langInfo[o]!.native, style: serif(18, color: b.muted)),
              ]),
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(info.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: fg)),
              if (info.variant.isNotEmpty) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(info.variant,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: sub)),
                ),
              ],
              const SizedBox(width: 2),
              Icon(Icons.expand_more_rounded, size: 18, color: sub),
            ]),
      ),
    );
  }
}

/// A tone, as a text tab with an underline when selected.
class _ToneTab extends StatelessWidget {
  const _ToneTab({required this.label, required this.hint, required this.selected, required this.onTap});

  final String label, hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Tooltip(
      message: hint,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
              child: Text(label,
                  style: TextStyle(
                      fontSize: 14,
                      color: selected ? b.ink : b.muted,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 2,
              width: selected ? 28 : 0,
              color: b.saffron,
            ),
          ]),
        ),
      ),
    );
  }
}

/// Blinking text caret shown while the translation streams in.
class _Caret extends StatefulWidget {
  const _Caret({required this.color});

  final Color color;

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 530))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _c,
        child: Container(width: 2, height: 20, margin: const EdgeInsets.only(left: 2), color: widget.color),
      );
}
