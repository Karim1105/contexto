import 'package:contexto/data/store.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs the real bundled dictionary (assets/dict.sqlite) through the same queries the
/// Dictionary page makes, including the awkward inputs a user can type.
void main() {
  final d = Dictionary.openFile('assets/dict.sqlite');

  test('finds common words in every direction, best match first', () {
    expect(d.lookup('table', 'en', 'es').first.word, 'table');
    expect(d.lookup('table', 'en', 'es').first.senses.join(' '), contains('mesa'));
    expect(d.lookup('casa', 'es', 'en').first.word, 'casa');
    expect(d.lookup('casa', 'es', 'ar'), isNotEmpty);
    expect(d.lookup('كتاب', 'ar', 'es'), isNotEmpty);
    expect(d.lookup('كِتَاب', 'ar', 'es'), isNotEmpty, reason: 'diacritics are normalized');
    expect(d.examples('casa', 'es', 'en'), isNotEmpty);
  });

  test('never throws on odd input', () {
    for (final q in ['', ' ', '"', '""', '*', '(', ')', '-', 'a-b', 'NEAR', 'AND', 'OR NOT', "l'eau", '¿qué?', '١٢٣', '😀', 'x' * 300]) {
      for (final (s, t) in const [('en', 'es'), ('ar', 'es'), ('es', 'en'), ('es', 'ar')]) {
        d.lookup(q, s, t);
        d.examples(q, s, t);
      }
    }
  });
}
