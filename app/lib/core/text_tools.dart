import 'dart:convert';

import 'package:flutter/services.dart';

import 'spec.dart';

/// Splits text into translation chunks. Short paragraphs are kept whole (more
/// context = better translation); long ones are cut into ~3-sentence chunks.
List<String> segment(String text, {int maxChars = 450}) {
  final out = <String>[];
  for (final para in text.split(RegExp(r'\n\s*\n|\n'))) {
    final p = para.trim();
    if (p.isEmpty) continue;
    if (p.length <= maxChars) {
      out.add(p);
      continue;
    }
    final sentences = p.split(RegExp(r'(?<=[.!?؟…])\s+'));
    var buf = StringBuffer();
    for (final s in sentences) {
      if (buf.isNotEmpty && buf.length + s.length > maxChars) {
        out.add(buf.toString().trim());
        buf = StringBuffer();
      }
      buf.write('$s ');
    }
    if (buf.isNotEmpty) out.add(buf.toString().trim());
  }
  return out;
}

final _diacritics = RegExp('[ً-ْٰـ]');

/// Normalization for matching: lowercase, strip Arabic diacritics/tatweel,
/// unify alef/yaa/taa-marbuta variants, collapse punctuation.
String normalize(String s) => s
    .toLowerCase()
    .replaceAll(_diacritics, '')
    .replaceAll(RegExp('[إأآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

/// Idiom / terminology table. When a known expression appears in the source,
/// its correct meaning is passed to the model as a hint (Hy-MT supports this).
class Glossary {
  Glossary(this._entries);

  final List<({String lang, String norm, String phrase, Map<String, String> tr})> _entries;

  static Future<Glossary> load() async {
    final list = jsonDecode(await rootBundle.loadString('assets/idioms.json')) as List;
    return Glossary([
      for (final e in list)
        for (final p in (e['phrases'] as List).cast<String>())
          (lang: e['lang'] as String, norm: normalize(p), phrase: p, tr: Map<String, String>.from(e['tr'] as Map))
    ]);
  }

  /// Known expressions found in [text] with their meaning in [tgt]; longest match wins per entry.
  List<({String phrase, String meaning})> matchesFor(String text, String src, String tgt) {
    final n = ' ${normalize(text)} ';
    final srcBase = baseLang(src), tgtBase = baseLang(tgt);
    final seen = <String>{};
    final hits = _entries
        .where((e) => baseLang(e.lang) == srcBase && e.tr[tgtBase] != null && n.contains(' ${e.norm} '))
        .toList()
      ..sort((a, b) => b.norm.length.compareTo(a.norm.length));
    return [
      for (final e in hits)
        if (seen.add(e.tr[tgtBase]!)) (phrase: e.phrase, meaning: e.tr[tgtBase]!.split(' / ').first.split(' (').first)
    ];
  }

  /// Hints for the model prompt, one per known expression in [text].
  List<String> hintsFor(String text, String src, String tgt) =>
      [for (final m in matchesFor(text, src, tgt)) 'translate "${m.phrase}" as "${m.meaning}"'];
}
