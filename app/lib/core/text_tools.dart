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

final _arabicLetter = RegExp('[\u0621-\u064A]');
final _latinLetter = RegExp(r'[A-Za-zÀ-ÿ]');
final _promptEcho = RegExp(r'^\s*(\[?source text\]?|the source text|translation:|النص الأصلي)', caseSensitive: false);
const _esWords = {
  'el',
  'la',
  'los',
  'las',
  'que',
  'qué',
  'y',
  'de',
  'del',
  'en',
  'por',
  'para',
  'con',
  'una',
  'es',
  'está',
  'son',
  'pero',
  'lo',
  'se',
  'mi',
  'tu',
  'su',
  'al',
  'muy',
  'yo',
};
const _enWords = {
  'the',
  'and',
  'of',
  'to',
  'is',
  'are',
  'you',
  'it',
  'that',
  'for',
  'with',
  'on',
  'my',
  'your',
  'this',
  'was',
  'be',
  'i',
  'not',
  'but',
  'he',
  'she',
  'we',
  'they',
};

/// True when a model output is clearly not a translation into [tgt]: empty, an echo of
/// the prompt, the source copied back, or text in the wrong language. Cheap heuristics,
/// tuned to flag only obvious failures (the caller retries once with a plainer prompt).
bool looksWrong(String output, String source, String tgt) {
  final t = output.trim();
  if (t.isEmpty || _promptEcho.hasMatch(t) || t.contains('[Translation Tasks]')) return true;
  if (normalize(t) == normalize(source) && source.trim().split(RegExp(r'\s+')).length > 2) return true;
  final ar = _arabicLetter.allMatches(t).length, la = _latinLetter.allMatches(t).length;
  if (tgt.startsWith('ar')) return la > ar;
  if (ar > la) return true;
  final words = normalize(t).split(' ');
  final es = words.where(_esWords.contains).length, en = words.where(_enWords.contains).length;
  return tgt == 'en' ? es >= 2 && es > en : en >= 2 && en > es;
}

final _harakat = RegExp('[\u064B-\u0652]');

/// The model sometimes fully vowels MSA (أَلَا تَرَى…), which reads as a children's book.
/// Strip the short vowels when most letters carry one; light, deliberate marks stay.
String tidyArabic(String s) {
  final letters = _arabicLetter.allMatches(s).length;
  return letters > 0 && _harakat.allMatches(s).length > letters * 0.4 ? s.replaceAll(_harakat, '') : s;
}

/// A known expression found in the source, with its meaning in the target language.
/// [region] is set for regional slang ("Mexico", "Spain"…), null for general idioms.
/// [quiet] entries are ordinary phrases with a set dialect rendering (es muy gracioso →
/// دمه خفيف): they guide the model but aren't shown to the user as idioms.
typedef IdiomMatch = ({String phrase, String meaning, String? region, bool quiet});

/// Idiom / terminology table. When a known expression appears in the source,
/// its correct meaning is passed to the model as a hint (Hy-MT supports this).
class Glossary {
  Glossary(this._entries);

  final List<({String lang, String norm, String phrase, Map<String, String> tr, String? region, bool quiet})> _entries;

  static Future<Glossary> load() async {
    final list = jsonDecode(await rootBundle.loadString('assets/idioms.json')) as List;
    return Glossary([
      for (final e in list)
        for (final p in (e['phrases'] as List).cast<String>())
          (
            lang: e['lang'] as String,
            norm: normalize(p),
            phrase: p,
            tr: Map<String, String>.from(e['tr'] as Map),
            region: e['region'] as String?,
            quiet: e['quiet'] == true,
          ),
    ]);
  }

  /// Egyptian targets only take Egyptian renderings: an MSA hint pulls the whole
  /// sentence into MSA. Other targets use their base language (es-ES → es).
  static String? _meaning(Map<String, String> tr, String tgt) => tgt == 'ar-EG' ? tr['ar-EG'] : tr[baseLang(tgt)];

  /// Known expressions found in [text] with their meaning in [tgt]; longest match wins per entry.
  List<IdiomMatch> matchesFor(String text, String src, String tgt) {
    final n = ' ${normalize(text)} ';
    final srcBase = baseLang(src);
    final seen = <String>{};
    final hits =
        _entries
            .where((e) => baseLang(e.lang) == srcBase && _meaning(e.tr, tgt) != null && n.contains(' ${e.norm} '))
            .toList()
          ..sort((a, b) => b.norm.length.compareTo(a.norm.length));
    return [
      for (final e in hits)
        if (seen.add(_meaning(e.tr, tgt)!))
          (
            phrase: e.phrase,
            meaning: _meaning(e.tr, tgt)!.split(' / ').first.split(' (').first,
            region: e.region,
            quiet: e.quiet,
          ),
    ];
  }

  /// Hints for the model prompt, one per known expression in [text]. Out of Spanish they
  /// are phrased as meanings for the model to inflect; into Spanish they keep the
  /// "translate X as Y" form the into-Spanish prompts were tuned with.
  List<String> hintsFor(String text, String src, String tgt) => [
    for (final m in matchesFor(text, src, tgt))
      src == 'es'
          ? (m.region != null
                ? '"${m.phrase}" is ${m.region} slang for "${m.meaning}"'
                : '"${m.phrase}" is an idiom meaning "${m.meaning}"')
          : 'translate "${m.phrase}" as "${m.meaning}"',
  ];
}
