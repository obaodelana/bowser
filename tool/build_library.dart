/// Builds or refreshes the app-owned scripture library — one file holding
/// every installed translation.
///
/// Usage:
/// ```
/// dart tool/build_library.dart --out <library.sqlite> [--rebuild] <src1.sqlite> [src2.sqlite ...]
/// dart tool/build_library.dart --verify <library.sqlite>
/// dart tool/build_library.dart --report <library.sqlite>
/// ```
///
/// Sources are canonical per-translation files the publisher emits (see
/// `tool/publish_translation.dart`). The merge replaces a translation
/// wholesale: its rows are deleted and reinserted.
///
/// CI uses this to produce the asset that ships in the app; the app uses
/// the same library class to merge downloads.
library;

// A dev-machine tool: its stdout is the operator's log.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bowser/data/library.dart';
import 'package:crypto/crypto.dart';

void main(List<String> args) {
  if (args.contains('--verify')) {
    final path = _flagValue(args, '--verify');
    if (path != null) _verify(path);
    _usage();
    return;
  }
  if (args.contains('--report')) {
    final path = _flagValue(args, '--report');
    if (path != null) _report(path);
    _usage();
    return;
  }
  final outIndex = args.indexOf('--out');
  if (outIndex < 0 || outIndex + 1 >= args.length) {
    _usage();
  }
  final out = args[outIndex + 1];
  final sources = [
    for (final arg in args)
      if (!arg.startsWith('--') && arg != out) arg,
  ];
  if (args.contains('--rebuild')) {
    Library.rebuild(out, sources);
  } else {
    Library.open(out, sources: sources).close();
  }
  _report(out);
}

String? _flagValue(List<String> args, String flag) {
  final index = args.indexOf(flag);
  if (index < 0 || index + 1 >= args.length) return null;
  return args[index + 1];
}

void _usage() {
  stderr
    ..writeln('Usage:')
    ..writeln(
      '  dart tool/build_library.dart --out <library.sqlite> [--rebuild] <src1.sqlite> [src2.sqlite ...]',
    )
    ..writeln('  dart tool/build_library.dart --verify <library.sqlite>')
    ..writeln('  dart tool/build_library.dart --report <library.sqlite>');
  exit(2);
}

void _report(String path) {
  final library = Library.open(path);
  try {
    final translations = library.installed();
    print('$path:');
    for (final id in translations) {
      final meta = library.meta(id)!;
      print(
        '  $id — ${meta['title']} '
        '(${meta['language']}, ${meta['verse_count']} verses, '
        "sha256=${(meta['content_sha256'] ?? '').substring(0, 12)}…)",
      );
    }
    if (translations.isEmpty) print('  (empty)');
  } finally {
    library.close();
  }
}

void _verify(String path) {
  if (!File(path).existsSync()) {
    stderr.writeln('$path does not exist');
    exit(1);
  }
  final library = Library.open(path);
  try {
    final translations = library.installed();
    var ok = true;
    for (final id in translations) {
      final meta = library.meta(id)!;
      final srcVerses = int.tryParse(meta['verse_count'] ?? '') ?? -1;
      final count =
          library.query(
                'SELECT COUNT(*) AS n FROM verses WHERE translation_id = ?',
                [id],
              ).first['n']
              as int;
      // Re-derive the content hash from the installed rows, in the same
      // order the publisher writes them — matches tool/publish_translation.dart.
      final bytes = BytesBuilder(copy: false);
      for (final row in library.query(
        'SELECT v.book_id, v.chapter, v.verse_start, v.verse_end, v.body FROM verses v '
        'JOIN books b ON b.book_id = v.book_id AND b.translation_id = v.translation_id '
        'WHERE v.translation_id = ? '
        'ORDER BY b.book_order, v.chapter, v.verse_start',
        [id],
      )) {
        bytes.add(
          utf8.encode(
            '${row['book_id']}|${row['chapter']}|${row['verse_start']}|${row['verse_end']}|${row['body']}\n',
          ),
        );
      }
      final derived = sha256.convert(bytes.takeBytes()).toString();
      final versesMatch = count == srcVerses;
      final shaMatch = derived == (meta['content_sha256'] ?? '');
      ok = ok && versesMatch && shaMatch;
      print(
        '$id — ${meta['verse_count']} verses '
        "(count: ${versesMatch ? 'ok' : 'MISMATCH'}), "
        'content_sha256: ${shaMatch ? 'ok' : 'MISMATCH'}',
      );
    }
    if (!ok) {
      stderr.writeln('\nVERIFY FAILED');
      exit(1);
    }
    print('\nVERIFY OK — ${translations.length} translation(s)');
  } finally {
    library.close();
  }
}
