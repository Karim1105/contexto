import 'dart:convert';

import 'package:flutter/services.dart';

/// Language codes used everywhere (same keys as assets/prompt_spec.json):
/// en, es (source only), es-ES, es-419 (targets), ar (MSA), ar-EG (Egyptian).
const sourceLangs = ['en', 'es', 'ar', 'ar-EG'];
const langLabels = {
  'en': 'English',
  'es': 'Spanish',
  'es-ES': 'Spanish (Spain)',
  'es-419': 'Spanish (Latin America)',
  'ar': 'Arabic (formal)',
  'ar-EG': 'Arabic (Egyptian)',
};
const presetLabels = {
  'general': 'General',
  'friendly': 'Friendly',
  'formal': 'Formal',
  'political': 'Political',
  'business': 'Business',
  'academic': 'Academic',
  'legal': 'Legal',
  'medical': 'Medical',
  'technical': 'Technical',
};

bool isRtl(String lang) => lang.startsWith('ar');

/// Base language for glossary/dictionary lookups: es-ES → es, ar-EG → ar.
String baseLang(String lang) => lang.split('-').first;

/// Allowed targets for a source: EN/AR ↔ ES only.
List<String> targetsFor(String src) =>
    src == 'es' ? const ['en', 'ar', 'ar-EG'] : const ['es-ES', 'es-419'];

class PromptSpec {
  PromptSpec(this.lang, this.langShort, this.preset, this.core, this.temp, this.topP, this.topK,
      this.repeatPenalty);

  final Map<String, String> lang, langShort, preset;
  final String core;
  final double temp, topP, repeatPenalty;
  final int topK;

  static Future<PromptSpec> load() async {
    final j = jsonDecode(await rootBundle.loadString('assets/prompt_spec.json'));
    Map<String, String> m(String k) => Map<String, String>.from(j[k] as Map);
    return PromptSpec(m('lang'), m('lang_short'), m('preset'), j['core'] as String,
        (j['hymt_temp'] as num).toDouble(), (j['hymt_top_p'] as num).toDouble(),
        j['hymt_top_k'] as int, (j['repeat_penalty'] as num).toDouble());
  }

  /// Hy-MT prompt — must stay byte-identical to bench/run_bench.py `messages("hymt", …)`,
  /// because the fine-tuned model was trained on exactly this layout.
  String hymtPrompt(TranslateRequest r, {List<String> hints = const [], String? extraContext}) {
    final tasks = <String>[
      'The source text is ${lang[r.src]}.',
      'Use ${lang[r.tgt]}.',
      'The style must be ${preset[r.preset]}.',
      if (hints.isNotEmpty) 'Use these translations where they fit: ${hints.join('; ')}.',
      core,
    ];
    final ctxParts = [
      if (r.context.trim().isNotEmpty) r.context.trim(),
      if (extraContext != null && extraContext.isNotEmpty) 'Preceding text: $extraContext',
    ];
    final bg = ctxParts.isEmpty ? '' : '[Background Information]\n${ctxParts.join('\n')}\n\n';
    final body = [for (var i = 0; i < tasks.length; i++) '${i + 1}. ${tasks[i]}'].join('\n');
    return '$bg[Source Text]\n${r.text}\n\n[Translation Tasks]\n$body\n'
        '${tasks.length + 1}. Translate the [Source Text] into ${langShort[r.tgt]}.';
  }

  /// Instruction for general-purpose cloud LLMs.
  String cloudSystem(TranslateRequest r, {List<String> hints = const []}) =>
      'You are an expert translator from ${lang[r.src]} into ${lang[r.tgt]}. '
      'Style: ${preset[r.preset]}. $core'
      '${hints.isEmpty ? '' : '\nPreferred renderings: ${hints.join('; ')}.'}'
      '${r.context.trim().isEmpty ? '' : '\nContext of the conversation: ${r.context.trim()}'}';
}

class TranslateRequest {
  const TranslateRequest(
      {required this.src, required this.tgt, required this.preset, required this.text, this.context = ''});

  final String src, tgt, preset, text, context;

  String get cacheKey => [src, tgt, preset, context.trim(), text.trim()].join('\u0001');

  TranslateRequest withText(String t) =>
      TranslateRequest(src: src, tgt: tgt, preset: preset, text: t, context: context);
}
