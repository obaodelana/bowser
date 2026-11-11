/// The platform gateway for the Drift-backed [BibleDB]: native builds get
/// the real read-only SQLite implementation, web builds get a stub that
/// never runs (the provider layer answers the in-memory fake on the web).
///
/// Import this file, never `drift_bible_db_io.dart` — the io arm drags
/// `dart:ffi` in and would break web compilation.
library;

export 'drift_bible_db_io.dart'
    if (dart.library.js_interop) 'drift_bible_db_stub.dart';
