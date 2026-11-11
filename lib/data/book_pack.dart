import 'dart:async';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart' show rootBundle;

import 'book_names.dart';

/// Loads the language pack for [language] ('eng') from the bundled assets.
/// A missing or malformed pack answers [BookNames.empty] — a missing
/// language must never throw; every book falls back to its code.
///
/// The load is wrapped in a generous timeout whose `onTimeout` simply
/// re-awaits the same (cached) asset future rather than failing: on slow
/// storage the load eventually completes, and in widget tests the wrapper
/// matters because the automated binding delivers asset responses on a
/// schedule a bare `await` inside a provider chain can miss while
/// `pumpAndSettle` advances fake time.
Future<BookNames> loadBookPack(String language) async {
  final asset = 'assets/book-names/$language.json';
  try {
    final raw = await rootBundle
        .loadString(asset)
        .timeout(
          const Duration(minutes: 1),
          onTimeout: () => rootBundle.loadString(asset),
        );
    return BookNames.parse(raw);
  } on FormatException {
    return const BookNames.empty();
  } on FlutterError {
    return const BookNames.empty();
  }
}
