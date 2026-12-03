import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../core/text_tools.dart' show normalize;

class HistoryItem {
  HistoryItem(this.src, this.tgt, this.preset, this.text, this.out, this.ts);

  final String src, tgt, preset, text, out;
  final DateTime ts;
}

/// Translation cache + history (local SQLite).
class Store {
  Store._(this._db);

  final Database _db;

  static Future<Store> open() async {
    final dir = await getApplicationSupportDirectory();
    final db = sqlite3.open(p.join(dir.path, 'app.db'));
    db.execute('''
      CREATE TABLE IF NOT EXISTS cache(k TEXT PRIMARY KEY, out TEXT NOT NULL, engine TEXT NOT NULL);
      CREATE TABLE IF NOT EXISTS history(id INTEGER PRIMARY KEY, src TEXT, tgt TEXT, preset TEXT,
        text TEXT, out TEXT, ts INTEGER);
    ''');
    return Store._(db);
  }

  /// Cached translation; only results from the best engine tiers are cached.
  String? cached(String key) {
    final r = _db.select('SELECT out FROM cache WHERE k = ?', [key]);
    return r.isEmpty ? null : r.first['out'] as String;
  }

  void putCache(String key, String out, String engine) =>
      _db.execute('INSERT OR REPLACE INTO cache VALUES (?, ?, ?)', [key, out, engine]);

  void addHistory(String src, String tgt, String preset, String text, String out) {
    _db.execute('DELETE FROM history WHERE text = ? AND tgt = ?', [text, tgt]);
    _db.execute('INSERT INTO history(src,tgt,preset,text,out,ts) VALUES (?,?,?,?,?,?)',
        [src, tgt, preset, text, out, DateTime.now().millisecondsSinceEpoch]);
  }

  List<HistoryItem> history({int limit = 200}) => [
        for (final r in _db.select('SELECT * FROM history ORDER BY ts DESC LIMIT ?', [limit]))
          HistoryItem(r['src'], r['tgt'], r['preset'], r['text'], r['out'],
              DateTime.fromMillisecondsSinceEpoch(r['ts'] as int))
      ];

  void clearHistory() => _db.execute('DELETE FROM history');
}

class DictEntry {
  DictEntry(this.word, this.lang, this.pos, this.senses);

  final String word, lang, pos;
  final List<String> senses;
}

class Example {
  Example(this.src, this.tgt);

  final String src, tgt;
}

/// Offline dictionary (built by tools/build_dict.py from Wiktionary + Tatoeba).
class Dictionary {
  Dictionary._(this._db, this.file);

  final Database? _db;
  final File file;
  bool get available => _db != null;

  /// Opens a dictionary file directly (tests).
  factory Dictionary.openFile(String path) => Dictionary._(sqlite3.open(path, mode: OpenMode.readOnly), File(path));

  /// Bump when assets/dict.sqlite is rebuilt so installed apps refresh their copy.
  static const version = 2;

  static Future<Dictionary> open() async {
    final dir = (await getApplicationSupportDirectory()).path;
    final f = File(p.join(dir, 'dict.sqlite'));
    final marker = File(p.join(dir, 'dict.version'));
    final current = marker.existsSync() ? int.tryParse(marker.readAsStringSync()) : null;
    if (!f.existsSync() || current != version) {
      try {
        final data = await rootBundle.load('assets/dict.sqlite'); // shipped inside the app: offline from day one
        await f.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
        await marker.writeAsString('$version');
      } catch (_) {}
    }
    return Dictionary._(f.existsSync() ? sqlite3.open(f.path, mode: OpenMode.readOnly) : null, f);
  }

  List<DictEntry> lookup(String query, String lang, String targetLang) {
    final db = _db;
    if (db == null || query.trim().isEmpty) return [];
    final n = _norm(query);
    if (n.isEmpty) return [];
    final rows = db.select(
        'SELECT word, lang, pos, senses FROM entries WHERE lang = ? AND tgt = ? AND norm >= ? AND norm < ? '
        'ORDER BY norm = ? DESC, freq DESC, length(word) LIMIT 40',
        [lang, targetLang, n, '$n\u{FFFF}', n]);
    return [
      for (final r in rows) DictEntry(r['word'], r['lang'], r['pos'], (r['senses'] as String).split('\u001f'))
    ];
  }

  /// "In context" examples, like Reverso: real sentence pairs containing the word.
  List<Example> examples(String query, String lang, String targetLang, {int limit = 8}) {
    final db = _db;
    if (db == null || query.trim().isEmpty) return [];
    final q = '"${query.replaceAll('"', '').trim()}"';
    if (q == '""') return [];
    return [
      for (final r in db.select(
          'SELECT src, tgt FROM examples WHERE examples MATCH ? AND src_lang = ? AND tgt_lang = ? LIMIT ?',
          ['src:$q', lang, targetLang, limit]))
        Example(r['src'], r['tgt'])
    ];
  }

  static String _norm(String s) => normalize(s);
}
