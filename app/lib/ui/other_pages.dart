import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../core/spec.dart';
import '../data/store.dart';
import 'theme.dart';
import 'widgets.dart';

typedef DictQuery = ({String word, String lang, String tgt});

/// Dictionary direction for a word in [lang] when the other side of the translation is [other]:
/// the dictionary pairs English and Arabic with Spanish.
DictQuery dictQuery(String word, String lang, String other) {
  final l = baseLang(lang), o = baseLang(other);
  if (l == 'es') return (word: word, lang: 'es', tgt: o == 'ar' ? 'ar' : 'en');
  return (word: word, lang: l, tgt: 'es');
}

const _dirs = [('en', 'es', 'EN → ES'), ('ar', 'es', 'AR → ES'), ('es', 'en', 'ES → EN'), ('es', 'ar', 'ES → AR')];
const _ideas = {
  'en': ['table', 'run', 'cool', 'break'],
  'ar': ['كتاب', 'بيت', 'حب', 'قلب'],
  'es': ['casa', 'cariño', 'quedar', 'echar'],
};

final _arabic = RegExp(r'[؀-ۿ]');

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
  const DictionaryPage({super.key, required this.state, required this.onTranslate, this.request});

  final AppState state;
  final void Function(String text) onTranslate;

  /// Lookups sent from other pages (e.g. a word selected in a translation).
  final ValueNotifier<DictQuery?>? request;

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
  void initState() {
    super.initState();
    widget.request?.addListener(_onRequest);
  }

  @override
  void dispose() {
    widget.request?.removeListener(_onRequest);
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onRequest() {
    final r = widget.request!.value;
    if (r != null) _search(r.word, lang: r.lang, tgt: r.tgt);
  }

  void _search(String q, {String? lang, String? tgt}) {
    _ctl.text = q;
    _ctl.selection = TextSelection.collapsed(offset: q.length);
    setState(() {
      _q = q;
      _lang = lang ?? _lang;
      _tgt = tgt ?? _tgt;
    });
    _focus.requestFocus();
  }

  /// Looks a translation up in the other direction (tapping "mesa" under "table").
  void _reverse(String sense) {
    final senseLang = _arabic.hasMatch(sense) ? 'ar' : _tgt;
    _search(sense, lang: senseLang, tgt: senseLang == 'es' ? _lang : 'es');
  }

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final d = widget.state.dict;
    final compact = MediaQuery.sizeOf(context).width < 700;
    if (!d.available) {
      return Center(
        child: Text('The dictionary file could not be loaded. Reinstalling the app restores it.',
            style: TextStyle(color: b.muted)),
      );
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
      style: TextStyle(fontSize: 16.5, color: b.ink),
      decoration: InputDecoration(
        prefixIcon: Icon(Icons.search_rounded, color: b.muted, size: 21),
        hintText: _lang == 'ar' ? 'ابحث عن كلمة' : 'Look up a word',
        suffixIcon: _q.isEmpty
            ? null
            : IconButton(tooltip: 'Clear', icon: const Icon(Icons.close_rounded, size: 19), onPressed: () => _search('')),
      ),
      textDirection: _lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      onChanged: (v) => setState(() => _q = v),
    );

    final dirs = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
          color: b.surfaceAlt, borderRadius: BorderRadius.circular(radius)),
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
      results = Padding(
        padding: const EdgeInsets.only(top: 4, left: 2),
        child: Align(
          alignment: Alignment.topLeft,
          child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 6, children: [
            Text('Try ', style: TextStyle(color: b.muted)),
            for (final (i, w) in _ideas[_lang]!.indexed) ...[
              if (i > 0) Text(',  ', style: TextStyle(color: b.muted)),
              LinkText(w, style: serif(21, color: b.ink), onTap: () => _search(w)),
            ],
          ]),
        ),
      );
    } else if (entries.isEmpty && examples.isEmpty) {
      results = Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.only(top: 4, left: 2),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Nothing for “${_q.trim()}” in this direction.', style: TextStyle(color: b.ink)),
            const SizedBox(height: 6),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => widget.onTranslate(_q.trim()),
              child: const Text('Translate it instead'),
            ),
          ]),
        ),
      );
    } else {
      final entryList = [
        for (final (i, e) in entries.indexed) ...[
          if (i > 0) Divider(color: b.line),
          _Entry(entry: e, featured: i == 0, onTranslate: widget.onTranslate, onSense: _reverse),
        ],
      ];
      final exampleList = [
        if (examples.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text.rich(TextSpan(children: [
              TextSpan(text: 'Examples', style: labelStyle(context, color: b.ink)),
              TextSpan(text: '   from Tatoeba', style: TextStyle(fontSize: 12, color: b.muted)),
            ])),
          ),
        for (final (i, x) in examples.indexed) ...[
          if (i > 0) Divider(color: b.line),
          _ExampleItem(example: x, query: _q, srcRtl: _lang == 'ar', tgtRtl: _tgt == 'ar'),
        ],
      ];
      final twoCols = MediaQuery.sizeOf(context).width >= 1100 && examples.isNotEmpty && entries.isNotEmpty;
      results = twoCols
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 11, child: ListView(children: entryList)),
              const SizedBox(width: 40),
              Expanded(flex: 9, child: ListView(children: exampleList)),
            ])
          : ListView(children: [
              ...entryList,
              if (examples.isNotEmpty) ...[const SizedBox(height: 28), ...exampleList],
            ]);
    }

    return PageFrame(
      maxWidth: 1180,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!compact)
          const PageHeader(
            title: 'Dictionary',
            subtitle: '345,000 entries and 170,000 example sentences, all on this device',
          ),
        if (compact) ...[
          search,
          const SizedBox(height: 8),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: dirs),
        ] else
          Row(children: [Expanded(child: search), const SizedBox(width: 12), dirs]),
        const SizedBox(height: 18),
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
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? b.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(radius - 2),
            border: Border.all(color: selected ? b.line : Colors.transparent),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13, fontWeight: selected ? FontWeight.w600 : FontWeight.w500, color: selected ? b.ink : b.muted)),
        ),
      ),
    );
  }
}

/// One dictionary entry: headword in the serif, part of speech in italics, numbered senses.
class _Entry extends StatefulWidget {
  const _Entry({required this.entry, required this.featured, required this.onTranslate, required this.onSense});

  final DictEntry entry;
  final bool featured;
  final void Function(String) onTranslate;
  final void Function(String) onSense;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: _content(context),
      );

  Widget _content(BuildContext context) {
    final b = Brand.of(context);
    final (featured, onTranslate, onSense) = (widget.featured, widget.onTranslate, widget.onSense);
    final e = widget.entry;
    final rtl = e.lang == 'ar';
    final tags = e.pos.split(' · ').where((t) => t.isNotEmpty).toList();
    final pos = tags.where((t) => t != 'Egyptian' && !t.startsWith('via')).join(', ');
    final via = tags.where((t) => t.startsWith('via')).join();
    return Padding(
      key: const Key('dict-entry'),
      padding: EdgeInsets.fromLTRB(2, featured ? 4 : 14, 0, 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(e.word,
                  textDirection: rtl ? TextDirection.rtl : null,
                  style: serif(featured ? (rtl ? 38 : 42) : (rtl ? 27 : 28), color: b.ink, height: 1.25)),
              if (pos.isNotEmpty) Text(pos, style: serif(featured ? 20 : 17, color: b.muted, style: FontStyle.italic)),
              if (tags.contains('Egyptian')) Tag('Egyptian', color: b.terracotta),
            ]),
            const SizedBox(height: 6),
            Wrap(spacing: 18, runSpacing: 4, children: [
              for (final (i, sense) in e.senses.indexed)
                Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  Text('${i + 1}', style: TextStyle(fontSize: 11.5, color: b.muted, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 5),
                  Flexible(
                    child: LinkText(sense,
                        onTap: () => onSense(sense),
                        style: TextStyle(
                            fontSize: i == 0 && featured ? 17 : 15.5,
                            fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400,
                            color: b.ink)),
                  ),
                ]),
            ]),
            if (via.isNotEmpty && featured)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Matched ${via.replaceFirst('via', 'through')}',
                    style: TextStyle(fontSize: 12, color: b.muted)),
              ),
          ]),
        ),
        // Shown on the main entry, and on the others while the pointer is over them.
        AnimatedOpacity(
          opacity: featured || _hover ? 1 : 0,
          duration: const Duration(milliseconds: 120),
          child: IconButton(
            tooltip: 'Translate in context',
            icon: Icon(Icons.translate, size: 19, color: b.muted),
            onPressed: () => onTranslate(e.word),
          ),
        ),
      ]),
    );
  }
}

class _ExampleItem extends StatelessWidget {
  const _ExampleItem({required this.example, required this.query, required this.srcRtl, required this.tgtRtl});

  final Example example;
  final String query;
  final bool srcRtl, tgtRtl;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text.rich(
          highlight(example.src, query, TextStyle(fontSize: 15, color: b.ink, height: 1.45),
              TextStyle(fontWeight: FontWeight.w600, backgroundColor: b.saffron.withValues(alpha: 0.18))),
          textDirection: srcRtl ? TextDirection.rtl : null,
        ),
        const SizedBox(height: 2),
        Text(example.tgt,
            textDirection: tgtRtl ? TextDirection.rtl : null,
            style: TextStyle(fontSize: 14.5, color: b.muted, height: 1.45)),
      ]),
    );
  }
}

// ------------------------------------------------------------------------------ history

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _dayLabel(DateTime t) {
  final now = DateTime.now();
  final diff = DateTime(now.year, now.month, now.day).difference(DateTime(t.year, t.month, t.day)).inDays;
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
        title: const Text('Clear history?'),
        content: const Text('Every saved translation on this device will be deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear history')),
        ],
      ),
    );
    if (ok == true) setState(widget.state.store.clearHistory);
  }

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final all = widget.state.store.history();
    final f = _filter.trim().toLowerCase();
    final items = f.isEmpty
        ? all
        : all.where((h) => h.text.toLowerCase().contains(f) || h.out.toLowerCase().contains(f)).toList();

    // Group by day.
    final groups = <(String, List<HistoryItem>)>[];
    for (final h in items) {
      final d = _dayLabel(h.ts);
      if (groups.isEmpty || groups.last.$1 != d) groups.add((d, []));
      groups.last.$2.add(h);
    }

    return PageFrame(
      maxWidth: 880,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageHeader(
          title: 'History',
          subtitle: all.isEmpty ? null : '${all.length} saved on this device',
          trailing: all.isEmpty ? null : TextButton(onPressed: _clear, child: const Text('Clear history')),
        ),
        if (all.isNotEmpty) ...[
          TextField(
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search_rounded, color: b.muted, size: 21),
              hintText: 'Search history',
            ),
            onChanged: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 8),
        ],
        Expanded(
          child: all.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 4, left: 2),
                  child: Text('Translations you make are saved here, on this device only.',
                      style: TextStyle(color: b.muted)),
                )
              : items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(top: 16, left: 2),
                      child: Text('Nothing matches “$_filter”.', style: TextStyle(color: b.muted)),
                    )
                  : ListView(children: [
                      for (final (day, list) in groups) ...[
                        GroupTitle(day),
                        Group(children: [for (final h in list) _HistoryRow(item: h, onTap: () => widget.onOpen(h))]),
                      ],
                      const SizedBox(height: 16),
                    ]),
        ),
      ]),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.item, required this.onTap});

  final HistoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final h = item;
    final compact = MediaQuery.sizeOf(context).width < 700;
    final meta = '${shortLang(h.src)} → ${shortLang(h.tgt)}  ·  ${presetLabels[h.preset] ?? h.preset}';
    final texts = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(h.text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textDirection: isRtl(h.src) ? TextDirection.rtl : TextDirection.ltr,
          style: TextStyle(fontSize: 15, color: b.ink, height: 1.45)),
      const SizedBox(height: 3),
      Text(h.out,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textDirection: isRtl(h.tgt) ? TextDirection.rtl : TextDirection.ltr,
          style: TextStyle(fontSize: 15, color: b.lapis, height: 1.45)),
    ]);
    return InkWell(
      key: const Key('history-item'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
        child: compact
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${_time(h.ts)}  ·  $meta', style: TextStyle(fontSize: 12, color: b.muted)),
                const SizedBox(height: 4),
                texts,
              ])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 150,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '${_time(h.ts)}\n', style: TextStyle(color: b.ink, fontWeight: FontWeight.w500)),
                        TextSpan(text: meta.replaceFirst('  ·  ', '\n')),
                      ]),
                      style: TextStyle(fontSize: 12.5, color: b.muted, height: 1.5),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: texts),
              ]),
      ),
    );
  }
}
