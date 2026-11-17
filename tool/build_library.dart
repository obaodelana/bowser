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
/// CI uses this to produce the asset that ships in the app; the app merges
/// downloaded translations with the same library class, at install time.
library;

// A dev-machine tool: its stdout is the operator's log.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bowser/data/translation_library.dart';
import 'package:crypto/crypto.dart';

void main(List<String> args) async {
  if (args.contains('--verify')) {
    final path = _flagValue(args, '--verify');
    if (path != null) await _verify(path);
    return;
  }
  if (args.contains('--report')) {
    final path = _flagValue(args, '--report');
    if (path != null) await _report(path);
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
  if (args.contains('--rebuild') && await File(out).exists()) {
    await File(out).delete();
  }
  final db = await openMergedLibrary(out, sources);
  await _report(out);
  await db.close();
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

Future<void> _report(String path) async {
  final db = await openMergedLibrary(path, const []);
  final translations = await db.select(db.translations).get();
  print('translation library:');
  for (final translation in translations) {
    print(
      '  ${translation.translationId} — ${translation.title} '
      '(${translation.language}, ${translation.verseCount} verses, '
      "sha256=${translation.contentSha256.substring(0, 12)}…)",
    );
  }
  if (translations.isEmpty) print('  (empty)');
  await db.close();
}

Future<void> _verify(String path) async {
  if (!File(path).existsSync()) {
    stderr.writeln('$path does not exist');
    exit(1);
  }
  final db = await openMergedLibrary(path, const []);
  var ok = true;
  for (final translation in await db.select(db.translations).get()) {
    final rows = await (db.select(
      db.verses,
    )..where((v) => v.translationId.equals(translation.translationId))).get();
    final books = await (db.select(
      db.books,
    )..where((b) => b.translationId.equals(translation.translationId))).get();
    final bookOrder = {for (final book in books) book.bookId: book.bookOrder};
    rows.sort((a, b) {
      final byOrder = bookOrder[a.bookId]!.compareTo(bookOrder[b.bookId]!);
      if (byOrder != 0) return byOrder;
      if (a.chapter != b.chapter) return a.chapter.compareTo(b.chapter);
      return a.verseStart.compareTo(b.verseStart);
    });
    final bytes = BytesBuilder(copy: false);
    for (final row in rows) {
      bytes.add(
        utf8.encode(
          '${row.bookId}|${row.chapter}|${row.verseStart}|'
          '${row.verseEnd}|${row.body}\n',
        ),
      );
    }
    final derived = sha256.convert(bytes.takeBytes()).toString();
    final versesMatch = rows.length == translation.verseCount;
    final shaMatch = derived == translation.contentSha256;
    ok = ok && versesMatch && shaMatch;
    print(
      '${translation.translationId} — ${translation.verseCount} verses '
      "(count: ${versesMatch ? 'ok' : 'MISMATCH'}), "
      'content_sha256: ${shaMatch ? 'ok' : 'MISMATCH'}',
    );
  }
  if (!ok) {
    stderr.writeln('\nVERIFY FAILED');
    exit(1);
  }
  print('\nVERIFY OK');
  await db.close();
}
