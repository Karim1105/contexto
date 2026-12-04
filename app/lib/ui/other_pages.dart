import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../core/spec.dart';
import '../data/store.dart';
import 'theme.dart';
import 'widgets.dart';

const _dirs = [('en', 'es', 'EN → ES'), ('ar', 'es', 'AR → ES'), ('es', 'en', 'ES → EN'), ('es', 'ar', 'ES → AR')];
const _ideas = {
  'en': ['table', 'run', 'cool', 'break', 'light'],
  'ar': ['كتاب', 'بيت', 'حب', 'شمس', 'قلب'],
  'es': ['casa', 'cariño', 'quedar', 'echar', 'tiempo'],
};

/// Query matches in [text] drawn in [hi]; everything else in [base].
TextSpan highlight(String text, String query, TextStyle base, TextStyle hi) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return TextSpan(text: text, style: base);
  final lower = text.toLowerCase();
  if (lower.length != text.length) return TextSpan(text: text, style: base);
  final spans = <TextSpan>[];
  var i = 0;
  while (true) {
    final j = lower.indexOf(q, i);
    if (j < 0) break;
    if (j > i) spans.add(TextSpan(text: text.substring(i, j)));
    spans.add(TextSpan(text: text.substring(j, j + q.length), style: hi));
    i = j + q.length;
  }
  spans.add(TextSpan(text: text.substring(i)));
  return TextSpan(style: base, children: spans);
}

class DictionaryPage extends StatefulWidget {
  const DictionaryPage({super.key, required this.state, required this.onTranslate});

  final AppState state;
  final void Function(String text) onTranslate;

  @override
  State<DictionaryPage> createState() => _DictionaryPageState();
}

class _DictionaryPageState extends State<DictionaryPage> {
  String _q = '';
  String _lang = 'en';
  String _tgt = 'es';
  final _ctl = TextEditingController();
  final _focus = FocusNode(); // the direction buttons take focus; give it back to the search box

  @override
  void dispose() {
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _search(String q) {
    _ctl.text = q;
    _ctl.selection = TextSelection.collapsed(offset: q.length);
    setState(() => _q = q);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final d = widget.state.dict;
    final compact = MediaQuery.sizeOf(context).width < 700;
    if (!d.available) {
      return const EmptyState(
          icon: Icons.menu_book_outlined,
          title: 'Dictionary unavailable',
          text: 'The dictionary file could not be loaded. Reinstalling the app restores it.');
    }
    // A bad query must never take the page down (an exception here grays out the screen).
    List<DictEntry> entries = [];
    List<Example> examples = [];
    try {
      entries = d.lookup(_q, _lang, _tgt);
      examples = d.examples(_q, _lang, _tgt);
    } catch (e) {
      debugPrint('dictionary: $e');
    }

    final search = TextField(
      key: const Key('dict-search'),
      controller: _ctl,
      focusNode: _focus,
      style: TextStyle(fontSize: 17, color: b.ink),
      decoration: InputDecoration(
        prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 14, right: 6), child: Icon(Icons.search_rounded, color: b.muted)),
        hintText: _lang == 'ar' ? 'ابحث عن كلمة' : 'Look up a word',
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: b.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: b.line)),
        focusedBorder:
            OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: b.action, width: 1.6)),
        suffixIcon: _q.isEmpty
            ? null
            : Padding(
                padding: const EdgeInsets.only(right: 6),
                child: IconButton(tooltip: 'Clear', icon: const Icon(Icons.close_rounded), onPressed: () => _search('')),
              ),
      ),
      textDirection: _lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      onChanged: (v) => setState(() => _q = v),
    );

    final dirs = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: b.surface, borderRadius: BorderRadius.circular(99), border: Border.all(color: b.line)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final (l, t, label) in _dirs)
          _Segment(
            key: Key('dict-dir-$l>$t'),
            label: label,
            selected: _lang == l && _tgt == t,
            onTap: () {
              setState(() {
                _lang = l;
                _tgt = t;
              });
              _focus.requestFocus();
            },
          ),
      ]),
    );

    Widget results;
    if (_q.trim().isEmpty) {
      results = EmptyState(
        icon: Icons.menu_book_outlined,
        title: 'Look up a word',
        text: 'Translations for every meaning, plus real sentences that use the word.',
        actions: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          for (final w in _ideas[_lang]!)
            ActionChip(label: Text(w, style: serif(19, color: b.ink)), onPressed: () => _search(w)),
        ]),
      );
    } else if (entries.isEmpty && examples.isEmpty) {
      results = EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No entries for “${_q.trim()}”',
        text: 'Try another spelling, or let the translator handle it.',
        actions: FilledButton.icon(
          onPressed: () => widget.onTranslate(_q.trim()),
          icon: const Icon(Icons.translate, size: 18),
          label: const Text('Translate it'),
        ),
      );
    } else {
      final entryList = [
        for (final (i, e) in entries.indexed)
          Padding(padding: const EdgeInsets.only(bottom: 10), child: _EntryCard(entry: e, featured: i == 0, onTranslate: widget.onTranslate)),
      ];
      final exampleList = [
        if (examples.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Row(children: [
              Icon(Icons.format_quote_rounded, size: 18, color: b.saffron),
              const SizedBox(width: 6),
              Text('IN CONTEXT', style: eyebrow(context)),
              const SizedBox(width: 8),
              Text('real sentences from Tatoeba', style: TextStyle(fontSize: 12, color: b.muted)),
            ]),
          ),
        for (final x in examples) _ExampleCard(example: x, query: _q, srcRtl: _lang == 'ar', tgtRtl: _tgt == 'ar'),
      ];
      final twoCols = MediaQuery.sizeOf(context).width >= 1100 && examples.isNotEmpty && entries.isNotEmpty;
      results = twoCols
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 11, child: ListView(children: entryList)),
              const SizedBox(width: 24),
              Expanded(flex: 9, child: ListView(children: exampleList)),
            ])
          : ListView(children: [...entryList, if (examples.isNotEmpty) const SizedBox(height: 14), ...exampleList]);
    }

    return PageFrame(
      maxWidth: 1180,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!compact)
          const PageHeader(
            title: 'Dictionary',
            subtitle: '345,000 entries and 170,000 example sentences, all on this device.',
          ),
        if (compact) ...[
          search,
          const SizedBox(height: 10),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: dirs),
        ] else
          Row(children: [Expanded(child: search), const SizedBox(width: 12), dirs]),
        const SizedBox(height: 20),
        Expanded(child: results),
      ]),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: selected ? b.action : Colors.transparent, borderRadius: BorderRadius.circular(99)),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? b.onAction : b.muted)),
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry, required this.featured, required this.onTranslate});

  final DictEntry entry;
  final bool featured;
  final void Function(String) onTranslate;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final e = entry;
    final rtl = e.lang == 'ar';
    final tags = e.pos.split(' · ').where((t) => t.isNotEmpty).toList();
    return Panel(
      key: const Key('dict-entry'),
      padding: EdgeInsets.fromLTRB(22, featured ? 20 : 16, 10, featured ? 20 : 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(e.word,
                  textDirection: rtl ? TextDirection.rtl : null,
                  style: serif(featured ? (rtl ? 40 : 44) : (rtl ? 28 : 30), color: b.ink, height: 1.2)),
              for (final t in tags)
                Tag(t,
                    color: t == 'Egyptian'
                        ? b.terracotta
                        : t.startsWith('via')
                            ? b.muted
                            : b.lapis,
                    filled: !t.startsWith('via')),
            ]),
            SizedBox(height: featured ? 14 : 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (i, sense) in e.senses.indexed)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: i == 0 ? b.saffron.withValues(alpha: 0.16) : b.paper,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: i == 0 ? b.saffron.withValues(alpha: 0.5) : b.line),
                  ),
                  child: Text(sense,
                      textDirection: isRtl(sense.contains(RegExp(r'[؀-ۿ]')) ? 'ar' : 'en')
                          ? TextDirection.rtl
                          : null,
                      style: TextStyle(
                          fontSize: i == 0 ? 15.5 : 14.5,
                          fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400,
                          color: b.ink)),
                ),
            ]),
          ]),
        ),
        IconButton(
          tooltip: 'Translate in context',
          icon: Icon(Icons.north_east_rounded, color: b.lapis),
          onPressed: () => onTranslate(e.word),
        ),
      ]),
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard({required this.example, required this.query, required this.srcRtl, required this.tgtRtl});

  final Example example;
  final String query;
  final bool srcRtl, tgtRtl;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: b.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: b.line),
      ),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 3, decoration: BoxDecoration(color: b.saffron, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(
                highlight(example.src, query, TextStyle(fontSize: 15.5, color: b.ink, height: 1.45),
                    TextStyle(fontWeight: FontWeight.w600, color: b.lapis)),
                textDirection: srcRtl ? TextDirection.rtl : null,
              ),
              const SizedBox(height: 4),
              Text(example.tgt,
                  textDirection: tgtRtl ? TextDirection.rtl : null,
                  style: TextStyle(fontSize: 14.5, color: b.muted, height: 1.45)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------------------ history

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _dayLabel(DateTime t) {
  final now = DateTime.now();
  final day = DateTime(t.year, t.month, t.day);
  final diff = DateTime(now.year, now.month, now.day).difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return _weekdays[t.weekday - 1];
  return '${t.day} ${_months[t.month - 1]}${t.year == now.year ? '' : ' ${t.year}'}';
}

String _time(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.state, required this.onOpen});

  final AppState state;
  final void Function(HistoryItem) onOpen;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String _filter = '';

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Clear history?', style: serif(30)),
        content: const Text('This removes every saved translation from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true) setState(widget.state.store.clearHistory);
  }

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final compact = MediaQuery.sizeOf(context).width < 700;
    final all = widget.state.store.history();
    final f = _filter.trim().toLowerCase();
    final items = f.isEmpty
        ? all
        : all.where((h) => h.text.toLowerCase().contains(f) || h.out.toLowerCase().contains(f)).toList();

    final rows = <Widget>[];
    String? day;
    for (final h in items) {
      final d = _dayLabel(h.ts);
      if (d != day) {
        day = d;
        rows.add(Padding(
          padding: EdgeInsets.fromLTRB(4, rows.isEmpty ? 0 : 18, 4, 10),
          child: Text(d.toUpperCase(), style: eyebrow(context)),
        ));
      }
      rows.add(Padding(padding: const EdgeInsets.only(bottom: 10), child: _HistoryCard(item: h, onTap: () => widget.onOpen(h))));
    }

    return PageFrame(
      maxWidth: 900,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageHeader(
          title: 'History',
          subtitle: compact ? null : '${all.length} translation${all.length == 1 ? '' : 's'}, saved only on this device.',
          trailing: all.isEmpty
              ? null
              : OutlinedButton.icon(
                  onPressed: _clear, icon: const Icon(Icons.delete_outline, size: 18), label: const Text('Clear')),
        ),
        if (all.isNotEmpty) ...[
          TextField(
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search_rounded, color: b.muted),
              hintText: 'Search your translations',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: b.line)),
              enabledBorder:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: b.line)),
            ),
            onChanged: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 18),
        ],
        Expanded(
          child: all.isEmpty
              ? const EmptyState(
                  icon: Icons.history_rounded,
                  title: 'Nothing here yet',
                  text: 'Your translations are saved on this device, so you can come back to them any time.',
                )
              : items.isEmpty
                  ? Center(child: Text('No translations match “$_filter”', style: TextStyle(color: b.muted)))
                  : ListView(children: rows),
        ),
      ]),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item, required this.onTap});

  final HistoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final h = item;
    return Panel(
      key: const Key('history-item'),
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Tag('${shortLang(h.src)}  →  ${shortLang(h.tgt)}', color: b.lapis, filled: true),
          const SizedBox(width: 6),
          Tag(presetLabels[h.preset] ?? h.preset, icon: presetIcons[h.preset]),
          const Spacer(),
          Text(_time(h.ts), style: TextStyle(fontSize: 12, color: b.muted)),
        ]),
        const SizedBox(height: 12),
        Text(h.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textDirection: isRtl(h.src) ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(fontSize: 15.5, color: b.ink, height: 1.45)),
        const SizedBox(height: 6),
        Text(h.out,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textDirection: isRtl(h.tgt) ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(fontSize: 15.5, color: b.lapis, height: 1.45, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}
