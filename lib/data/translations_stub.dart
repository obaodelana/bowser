/// The web arm of the translation installer — a compile-time stub only.
/// Canonical sqlite files need `dart:io` to be copied onto the device; the
/// provider layer answers the in-memory `FakeBibleDB` on the web before
/// this is ever called. It exists so web builds compile the same call sites
/// as native ones.
final class TranslationStore {
  const TranslationStore();

  /// The translations shipped with the app; ids double as `resourceId`s.
  static const bundled = {
    'kjv': 'assets/translations/kjv.sqlite',
    'asv': 'assets/translations/asv.sqlite',
    'bsb': 'assets/translations/bsb.sqlite',
  };

  Future<List<String>> ensureBundled() async => const [];

  Future<List<String>> installed() async => const [];

  Future<Map<String, String>> stamps() async => const {};

  Future<String> writablePath(String name) async => throw UnsupportedError(
    'Translation files are native-only; the web preview answers the '
    'in-memory fake.',
  );

  Future<String> pathFor(String resourceId) async => throw UnsupportedError(
    'Translation files are native-only; the web preview answers the '
    'in-memory fake.',
  );
}
