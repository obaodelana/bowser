import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

/// The native arm of the translation installer: each canonical sqlite file
/// ships as an asset and is copied into the app's support directory on
/// first use, re-copied when the asset's content changes. Downloaded
/// translations later join the same directory through the same seam.
///
/// This file imports `dart:io` and is only compiled where
/// `dart:library.io` exists — import `translations.dart` (the platform
/// gateway), never this file directly.
final class TranslationStore {
  /// The translations shipped with the app: friendly id → asset path. The
  /// id doubles as the file name in the support directory and as the
  /// `resourceId` on study tabs.
  static const bundled = {
    'kjv': 'assets/translations/kjv.sqlite',
    'asv': 'assets/translations/asv.sqlite',
    'bsb': 'assets/translations/bsb.sqlite',
  };

  Directory? _dir;

  /// The directory holding installed translation files.
  Future<Directory> dir() async {
    final existing = _dir;
    if (existing != null) return existing;
    final support = await getApplicationSupportDirectory();
    return _dir = await Directory('${support.path}/translations')
        .create(recursive: true);
  }

  /// Copies every bundled translation into the support directory, skipping
  /// ones whose installed copy already matches the asset's content hash.
  /// Returns the ids that are available afterwards.
  Future<List<String>> ensureBundled() async {
    final dir = await this.dir();
    final stamps = await _readStamps(dir);
    final available = <String>[];
    for (final MapEntry(key: id, value: asset) in bundled.entries) {
      final bytes = await rootBundle.load(asset);
      final sha = sha256Hex(bytes);
      final target = File('${dir.path}/$id.sqlite');
      if (stamps[id] != sha || !target.existsSync()) {
        await target.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
        stamps[id] = sha;
      }
      available.add(id);
    }
    await _writeStamps(dir, stamps);
    return available;
  }

  /// Lists the translation ids installed in the support directory —
  /// bundled ones after [ensureBundled], downloaded ones as they arrive.
  Future<List<String>> installed() async {
    final dir = await this.dir();
    if (!dir.existsSync()) return const [];
    return [
      for (final entity in dir.listSync())
        if (entity is File && entity.path.endsWith('.sqlite'))
          entity.uri.pathSegments.last.replaceAll('.sqlite', ''),
    ];
  }

  /// The installed stamps — translation id → content hash — the search
  /// index reconciles against (its staleness enforcement point).
  Future<Map<String, String>> stamps() async => _readStamps(await dir());

  /// A writable file path in the support directory root — where the
  /// app-owned `search.sqlite` index lives today.
  Future<String> writablePath(String name) async =>
      '${(await dir()).parent.path}/$name';

  /// The installed path for [resourceId]; throws when the translation is
  /// not installed — callers resolve ids through [installed] first.
  Future<String> pathFor(String resourceId) async {
    final dir = await this.dir();
    return '${dir.path}/$resourceId.sqlite';
  }

  Future<Map<String, String>> _readStamps(Directory dir) async {
    final file = File('${dir.path}/installed.json');
    if (!file.existsSync()) return {};
    try {
      return (jsonDecode(file.readAsStringSync()) as Map<String, Object?>)
          .cast<String, String>();
    } on FormatException {
      return {};
    }
  }

  Future<void> _writeStamps(Directory dir, Map<String, String> stamps) =>
      File('${dir.path}/installed.json')
          .writeAsString(jsonEncode(stamps), flush: true);
}

/// The asset bytes' content hash, the version stamp for installed copies.
String sha256Hex(ByteData bytes) => sha256
    .convert(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes))
    .toString();
