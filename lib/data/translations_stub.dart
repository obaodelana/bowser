/// Web arm of the translation installer: nothing ships bundled on the web,
/// so `ensureBundled` is a no-op and the library path is a stubbed-out
/// location the read path never reaches (the shell answers FakeBibleDB on
/// the web).
final class TranslationStore {
  static const bundled = ['kjv', 'asv', 'bsb', 'bab'];

  Future<String> libraryPath() async =>
      throw UnsupportedError('the library is not available on web');

  Future<List<String>> ensureBundled() async => const [];

  Future<String> writablePath(String name) async =>
      throw UnsupportedError('writablePath is not available on web');
}
