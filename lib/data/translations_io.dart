import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

/// The native arm of the translation installer: the library asset ships
/// with the app, and the app's copy lives in the support directory. This
/// is the element that grows when downloads land later — the per-source
/// download flow will reuse this exact path (append to the open library).
///
/// This file imports `dart:io` and is only compiled where
/// `dart:library.io` exists — import `translations.dart` (the platform
/// gateway), never this file directly.
final class TranslationStore {
  /// The bundled asset carrying the merged library. Produced by
  /// `tool/build_library.dart` in CI (or locally).
  static const bundledLibrary = 'assets/library.sqlite';

  /// The translation ids the bundled asset carries — the registry the
  /// selector offers before the library refines it.
  static const bundled = ['kjv', 'asv', 'bsb', 'bab'];

  Directory? _dir;

  /// The directory the app owns the library in.
  Future<Directory> dir() async {
    final existing = _dir;
    if (existing != null) return existing;
    final support = await getApplicationSupportDirectory();
    return _dir = await Directory('${support.path}/library')
        .create(recursive: true);
  }

  /// Where the app reads its scripture from.
  Future<String> libraryPath() async {
    final dir = await this.dir();
    return '${dir.path}/library.sqlite';
  }

  /// Ensure the app-owned library copy is present and matches the bundled
  /// asset. Copies only when the installed copy is missing or stale.
  Future<List<String>> ensureBundled() async {
    final target = File(await libraryPath());
    final bundled = await rootBundle.load(bundledLibrary);
    final bytes = bundled.buffer.asUint8List(
      bundled.offsetInBytes,
      bundled.lengthInBytes,
    );
    if (target.existsSync() && _sameBytes(target, bytes)) {
      return const [];
    }
    await target.writeAsBytes(bytes, flush: true);
    return const [];
  }

  bool _sameBytes(File target, Uint8List bytes) {
    if (target.lengthSync() != bytes.length) return false;
    final installed = target.readAsBytesSync();
    // Byte compare: the copy is only ever a few MB.
    for (var i = 0; i < bytes.length; i++) {
      if (installed[i] != bytes[i]) return false;
    }
    return true;
  }

  /// A writable file path next to the library — where the FTS index lives.
  Future<String> writablePath(String name) async =>
      '${(await dir()).path}/$name';
}

/// The asset bytes as a stream, for the tools. Not used by the app.
Future<Uint8List> loadBundledLibrary() async {
  final byteData = await rootBundle.load(TranslationStore.bundledLibrary);
  return byteData.buffer.asUint8List(
    byteData.offsetInBytes,
    byteData.lengthInBytes,
  );
}
