/// The platform gateway for the translation installer: native builds copy
/// the bundled canonical files into the app support directory; web builds
/// get a stub that never runs (the provider layer answers the in-memory
/// fake on the web).
///
/// Import this file, never `translations_io.dart` — the io arm drags
/// `dart:io` in and would break web compilation.
library;

export 'translations_io.dart'
    if (dart.library.js_interop) 'translations_stub.dart';
