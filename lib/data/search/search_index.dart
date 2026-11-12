/// The platform gateway for the on-device verse search index. Native
/// builds get the FTS5 index over the installed translations; web builds
/// get a compile-time stub that never runs (the provider layer answers an
/// in-memory fake on the web).
///
/// Import this file, never `search_index_io.dart` — the io arm drags
/// `dart:io` and `dart:ffi` in and would break web compilation. The
/// `SearchIndex` interface itself lives in `models/search_index.dart`,
/// after `BibleDB`'s pattern, so the arms and callers share one type.
library;

export 'search_index_io.dart'
    if (dart.library.js_interop) 'search_index_stub.dart';
