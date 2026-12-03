import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../core/spec.dart';
import '../data/store.dart';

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
  final _focus = FocusNode(); // the direction menu takes focus; give it back to the search box

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.state.dict;
    if (!d.available) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('The dictionary could not be loaded.',
              textAlign: TextAlign.center),
        ),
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
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('dict-search'),
              focusNode: _focus,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Look up a word'),
              textDirection: _lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          const SizedBox(width: 8),
          DropdownButton<String>(
            key: const Key('dict-dir'),
            value: '$_lang>$_tgt',
            items: const [
              DropdownMenuItem(value: 'en>es', child: Text('EN → ES')),
              DropdownMenuItem(value: 'ar>es', child: Text('AR → ES')),
              DropdownMenuItem(value: 'es>en', child: Text('ES → EN')),
              DropdownMenuItem(value: 'es>ar', child: Text('ES → AR')),
            ],
            onChanged: (v) {
              setState(() {
                _lang = v!.split('>')[0];
                _tgt = v.split('>')[1];
              });
              _focus.requestFocus();
            },
          ),
        ]),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(children: [
            for (final e in entries)
              Card(
                child: ListTile(
                  title: Text(e.word, textDirection: e.lang == 'ar' ? TextDirection.rtl : null),
                  subtitle: Text('${e.pos.isEmpty ? '' : '${e.pos} · '}${e.senses.join(' · ')}'),
                  trailing: IconButton(
                      tooltip: 'Translate in context',
                      icon: const Icon(Icons.translate),
                      onPressed: () => widget.onTranslate(e.word)),
                ),
              ),
            if (examples.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                child: Text('In context', style: Theme.of(context).textTheme.titleMedium),
              ),
              for (final x in examples)
                Card(
                  child: ListTile(
                    title: Text(x.src, textDirection: _lang == 'ar' ? TextDirection.rtl : null),
                    subtitle: Text(x.tgt, textDirection: _tgt == 'ar' ? TextDirection.rtl : null),
                  ),
                ),
            ],
          ]),
        ),
      ]),
    );
  }
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.state, required this.onOpen});

  final AppState state;
  final void Function(HistoryItem) onOpen;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  @override
  Widget build(BuildContext context) {
    final items = widget.state.store.history();
    if (items.isEmpty) return const Center(child: Text('No translations yet'));
    return ListView(padding: const EdgeInsets.all(12), children: [
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          icon: const Icon(Icons.delete_outline),
          label: const Text('Clear history'),
          onPressed: () => setState(widget.state.store.clearHistory),
        ),
      ),
      for (final h in items)
        Card(
          child: ListTile(
            onTap: () => widget.onOpen(h),
            title: Text(h.text, maxLines: 2, overflow: TextOverflow.ellipsis,
                textDirection: isRtl(h.src) ? TextDirection.rtl : null),
            subtitle: Text(h.out, maxLines: 2, overflow: TextOverflow.ellipsis,
                textDirection: isRtl(h.tgt) ? TextDirection.rtl : null),
            trailing: Text('${langLabels[h.src]} → ${langLabels[h.tgt]}\n${presetLabels[h.preset] ?? h.preset}',
                textAlign: TextAlign.end, style: Theme.of(context).textTheme.bodySmall),
          ),
        ),
    ]);
  }
}
