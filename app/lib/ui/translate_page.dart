import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../core/spec.dart';
import 'theme.dart';
import 'widgets.dart';

const _sceneIdeas = [
  'A waiter talking to a customer',
  'Email to my professor',
  'Chatting with a close friend',
  'A data analyst presenting a report',
  'News about an election',
  'A doctor explaining a diagnosis',
];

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
            if (!compact)
              PageHeader(
                title: 'Translate',
                subtitle: 'Say what you mean. Contexto picks the words that fit the tone and the situation.',
                trailing: _contextButton(context),
              ),
            _toneRow(context, withContext: compact),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _showContext ? _contextCard(context) : const SizedBox(width: double.infinity),
            ),
            SizedBox(height: compact ? 12 : 18),
            Expanded(child: _panes(context, wide)),
          ]),
        );
      },
    );
  }

  // ---------------------------------------------------------------- tone + context

  Widget _contextButton(BuildContext context) {
    final b = Brand.of(context);
    final hasContext = s.context.trim().isNotEmpty;
    return _ToneChip(
      label: 'Context',
      icon: _showContext ? Icons.expand_less : Icons.chat_bubble_outline,
      selected: false,
      accent: _showContext || hasContext ? b.saffron : null,
      badge: hasContext && !_showContext,
      onTap: () {
        setState(() => _showContext = !_showContext);
        if (!_showContext) _focus.requestFocus(); // opening it focuses the context box (autofocus)
      },
    );
  }

  Widget _toneRow(BuildContext context, {required bool withContext}) {
    return Row(children: [
      Expanded(
        child: SizedBox(
          height: 40,
          child: ShaderMask(
            // fade the right edge so it reads as scrollable
            shaderCallback: (r) => const LinearGradient(
              colors: [Colors.black, Colors.black, Colors.transparent],
              stops: [0, 0.94, 1],
            ).createShader(r),
            blendMode: BlendMode.dstIn,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final p in presetLabels.keys)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _ToneChip(
                    label: presetLabels[p]!,
                    icon: presetIcons[p]!,
                    selected: s.preset == p,
                    onTap: () {
                      s.setPreset(p);
                      s.translate();
                      _focus.requestFocus();
                    },
                  ),
                ),
              const SizedBox(width: 24),
            ]),
          ),
        ),
      ),
      if (withContext) ...[const SizedBox(width: 8), _contextButton(context)],
    ]);
  }

  Widget _contextCard(BuildContext context) {
    final b = Brand.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        decoration: BoxDecoration(
          color: b.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: b.saffron.withValues(alpha: 0.5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(Icons.theater_comedy_outlined, size: 18, color: b.saffron),
            const SizedBox(width: 8),
            Text('Set the scene', style: TextStyle(fontWeight: FontWeight.w600, color: b.ink)),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Who is talking, to whom, about what. It changes the words the model picks.',
                  overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: b.muted)),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            key: const Key('context'),
            controller: _context,
            autofocus: true,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'What is this about? (optional)',
              hintText: 'e.g. "A waiter talking to a customer"',
              fillColor: b.paper,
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
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final idea in _sceneIdeas)
              ActionChip(
                label: Text(idea, style: TextStyle(fontSize: 12.5, color: b.muted)),
                backgroundColor: b.paper,
                side: BorderSide(color: b.line),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                onPressed: () {
                  _context.text = idea;
                  _setContext(idea);
                },
              ),
          ]),
        ]),
      ),
    );
  }

  // ---------------------------------------------------------------- panes

  Widget _panes(BuildContext context, bool wide) {
    const gap = 16.0, swapSize = 46.0;
    return LayoutBuilder(builder: (context, c) {
      final panes = wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: _source(context, wide)),
              const SizedBox(width: gap),
              Expanded(child: _target(context, wide)),
            ])
          : Column(children: [
              Expanded(child: _source(context, wide)),
              const SizedBox(height: gap),
              Expanded(child: _target(context, wide)),
            ]);
      return Stack(children: [
        Positioned.fill(child: panes),
        Positioned(
          left: (c.maxWidth - swapSize) / 2,
          top: wide ? 12 : (c.maxHeight - swapSize) / 2,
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
        shape: CircleBorder(side: BorderSide(color: b.line, width: 1.5)),
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.3),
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
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              child: Icon(wide ? Icons.swap_horiz : Icons.swap_vert, color: b.saffron, size: 22),
            ),
          ),
        ),
      ),
    );
  }

  Widget _source(BuildContext context, bool wide) {
    final b = Brand.of(context);
    final compact = MediaQuery.sizeOf(context).width < 700;
    final rtl = isRtl(s.src);
    return Container(
      decoration: BoxDecoration(
        color: b.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: b.line),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: Row(children: [
            Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: _LangButton(
              key: const Key('src-lang'),
              code: s.src,
              options: sourceLangs,
              onPanel: false,
              onSelected: (v) {
                s.setLangs(v, s.tgt);
                s.translate();
                _focus.requestFocus();
              },
            ))),
          ]),
        ),
        Expanded(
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
              style: TextStyle(fontSize: rtl ? 23 : (compact ? 19 : 21), height: 1.5, color: b.ink),
              cursorColor: b.saffron,
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                hintText: rtl ? 'اكتب أو الصق النص هنا' : 'Type or paste text…',
                hintStyle: TextStyle(color: b.muted.withValues(alpha: 0.6)),
              ),
              onChanged: s.onInput,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
          child: Row(children: [
            Text('${_input.text.characters.length} characters', style: TextStyle(fontSize: 12, color: b.muted)),
            const Spacer(),
            if (_input.text.isNotEmpty)
              IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _input.clear();
                  s.onInput('');
                  _focus.requestFocus();
                },
              ),
            if (!compact)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text('Ctrl + Enter', style: TextStyle(fontSize: 11.5, color: b.muted.withValues(alpha: 0.8))),
              ),
            FilledButton.icon(
              onPressed: s.busy ? s.cancel : s.translate,
              icon: Icon(s.busy ? Icons.stop_rounded : Icons.arrow_forward_rounded, size: 18),
              label: Text(s.busy ? 'Stop' : 'Translate'),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _target(BuildContext context, bool wide) {
    final b = Brand.of(context);
    final theme = Theme.of(context);
    final compact = MediaQuery.sizeOf(context).width < 700;
    final rtl = isRtl(s.tgt);
    final idioms = s.output.isEmpty || s.busy || s.error != null
        ? const <({String phrase, String meaning})>[]
        : s.glossary.matchesFor(s.input, s.src, s.tgt);

    Widget body;
    if (s.error != null) {
      body = Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.error.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.error_outline, color: b.onPanel),
          const SizedBox(width: 10),
          Expanded(child: Text(s.error!, style: TextStyle(color: b.onPanel))),
        ]),
      );
    } else if (s.output.isEmpty) {
      body = s.busy
          ? Row(children: [
              _Pulse(color: b.saffron),
              const SizedBox(width: 12),
              Text('Translating…', style: TextStyle(color: b.onPanelMuted, fontSize: 16)),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Translation', style: serif(34, color: b.onPanel.withValues(alpha: 0.4), style: FontStyle.italic)),
              const SizedBox(height: 8),
              Text(
                compact ? 'Start typing above. It translates as you write.' : 'Start typing. It translates as you write.',
                style: TextStyle(color: b.onPanelMuted.withValues(alpha: 0.8), fontSize: 14),
              ),
            ]);
    } else {
      body = SelectableText(
        s.output,
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        style: TextStyle(
          fontSize: rtl ? 23 : (compact ? 19 : 21),
          height: 1.5,
          color: s.preview ? b.onPanelMuted : b.onPanel,
          fontStyle: s.preview ? FontStyle.italic : null,
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: b.panel,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: b.panelTop.withValues(alpha: 0.22), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Tiled(
        color: b.saffron.withValues(alpha: 0.07),
        cell: 76,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 2,
            child: s.busy ? LinearProgressIndicator(color: b.saffron, backgroundColor: Colors.transparent) : null,
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(wide ? 34 : 12, 8, 14, 0),
            child: Row(children: [
              Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: _LangButton(
                key: const Key('tgt-lang'),
                code: s.tgt,
                options: targetsFor(s.src),
                onPanel: true,
                onSelected: (v) {
                  s.setLangs(s.src, v);
                  s.translate();
                  _focus.requestFocus();
                },
              ))),
              const SizedBox(width: 8),
              AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: _engineBadge(context)),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: Align(
                alignment: rtl ? Alignment.topRight : Alignment.topLeft,
                child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: KeyedSubtree(key: ValueKey(s.output.isEmpty), child: body)),
              ),
            ),
          ),
          if (idioms.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('UNDERSTOOD', style: eyebrow(context, color: b.saffron).copyWith(fontSize: 10)),
                for (final m in idioms.take(4))
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: b.saffron.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: b.saffron.withValues(alpha: 0.35)),
                    ),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: m.phrase, style: TextStyle(color: b.onPanel, fontWeight: FontWeight.w600)),
                        TextSpan(text: '  →  ', style: TextStyle(color: b.saffron)),
                        TextSpan(text: m.meaning, style: TextStyle(color: b.onPanelMuted)),
                      ]),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
              ]),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 10, 10),
            child: Row(children: [
              if (s.output.isNotEmpty && !s.busy)
                Text('${s.output.characters.length} characters',
                    style: TextStyle(fontSize: 12, color: b.onPanelMuted.withValues(alpha: 0.8))),
              const Spacer(),
              IconButton(
                tooltip: 'Copy',
                color: b.onPanel,
                disabledColor: b.onPanelMuted.withValues(alpha: 0.4),
                icon: const Icon(Icons.copy_rounded, size: 20),
                onPressed: s.output.isEmpty
                    ? null
                    : () {
                        Clipboard.setData(ClipboardData(text: s.output));
                        _focus.requestFocus();
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
                      },
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _engineBadge(BuildContext context) {
    final b = Brand.of(context);
    if (s.outputEngine.isEmpty || s.output.isEmpty) return const SizedBox(key: ValueKey('none'));
    final e = s.outputEngine;
    final (IconData icon, String text) = s.preview
        ? (Icons.bolt, 'Draft · refining…')
        : e == 'cached'
            ? (Icons.history, 'From memory')
            : e.contains('Best')
                ? (Icons.diamond_outlined, isEgyptian ? 'Best · Egyptian boost' : 'Best · 7B')
                : e.contains('Fast')
                    ? (Icons.bolt, 'Fast · 1.8B')
                    : (Icons.cloud_outlined, e);
    final c = s.preview ? b.saffron : b.onPanelMuted;
    return Container(
      key: ValueKey(text),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: b.onPanel.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (s.preview) _Pulse(color: b.saffron, size: 7) else Icon(icon, size: 14, color: c),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(fontSize: 12, color: c, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  bool get isEgyptian =>
      (s.src == 'ar-EG' || s.tgt == 'ar-EG') && s.models.installed(s.models.byId('egypt'));
}

/// Language picker: "Arabic  Egyptian ▾" with a menu showing native names.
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
      offset: const Offset(0, 6),
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final o in options)
          PopupMenuItem(
            value: o,
            height: 52,
            child: SizedBox(
              width: 260,
              child: Row(children: [
                SizedBox(
                  width: 18,
                  child: o == code ? Icon(Icons.check_rounded, size: 18, color: b.lapis) : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(langInfo[o]!.name, style: TextStyle(fontWeight: FontWeight.w600, color: b.ink)),
                    if (langInfo[o]!.variant.isNotEmpty)
                      Text(langInfo[o]!.variant, style: TextStyle(fontSize: 12, color: b.muted)),
                  ]),
                ),
                Text(langInfo[o]!.native, style: serif(19, color: b.muted)),
              ]),
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(info.name, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, color: fg)),
          if (info.variant.isNotEmpty) ...[
            const SizedBox(width: 7),
            Flexible(
              child: Text(info.variant,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: sub)),
            ),
          ],
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: sub),
        ]),
      ),
    );
  }
}

class _ToneChip extends StatefulWidget {
  const _ToneChip(
      {required this.label, required this.icon, required this.selected, required this.onTap, this.accent, this.badge = false});

  final String label;
  final IconData icon;
  final bool selected, badge;
  final Color? accent;
  final VoidCallback onTap;

  @override
  State<_ToneChip> createState() => _ToneChipState();
}

class _ToneChipState extends State<_ToneChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final on = b.onAction;
    final accent = widget.accent;
    final fg = widget.selected ? on : (accent ?? (_hover ? b.ink : b.muted));
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: widget.selected
                ? b.action
                : accent != null
                    ? accent.withValues(alpha: 0.12)
                    : (_hover ? b.surfaceAlt : b.surface),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
                color: widget.selected ? b.action : (accent?.withValues(alpha: 0.6) ?? b.line)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(widget.icon, size: 17, color: widget.selected ? b.actionIcon : fg),
            const SizedBox(width: 7),
            Text(widget.label,
                style: TextStyle(color: widget.selected ? on : (accent ?? b.ink), fontWeight: FontWeight.w500, fontSize: 13.5)),
            if (widget.badge) ...[
              const SizedBox(width: 6),
              StatusDot(b.saffron, size: 6),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Softly pulsing dot for "working" states.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.color, this.size = 10});

  final Color color;
  final double size;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.35, end: 1.0).animate(_c),
        child: StatusDot(widget.color, size: widget.size),
      );
}
