import '../domain/models/page_store.dart';
import '../domain/models/passage.dart';
import '../domain/models/study_library.dart';
import '../domain/models/study_space.dart';
import '../domain/models/study_tab.dart';
import '../domain/models/tab_page.dart';

/// Preview-only resource metadata: sidebar name and attribution line.
const _fixtureResources = <String, ({String name, String blurb})>{
  'kjv': (name: 'King James Version', blurb: 'King James Version'),
  'matthew-henry': (name: 'Matthew Henry', blurb: 'Commentary on John 1'),
};

/// Tabs the reference menu offers to open, in menu order. The tab carried by
/// a link is added to the current space as-is; spaces are never searched to
/// resolve one.
const fixtureLinkTabs = <StudyTab>[
  _johnTab,
  _psalmTab,
  _romansTab,
  _genesisTab,
];

const _johnTab = BibleTab(
  id: 'john',
  resourceId: 'kjv',
  isPinned: true,
  location: BibleLocation(bookId: 'john', chapter: 1),
);
const _psalmTab = BibleTab(
  id: 'psalm',
  resourceId: 'kjv',
  isPinned: true,
  location: BibleLocation(bookId: 'psalms', chapter: 23),
);
const _commentaryTab = CommentaryTab(
  id: 'commentary',
  resourceId: 'matthew-henry',
  isPinned: true,
  location: CommentaryLocation(entryId: 'john-1-1-5'),
);
const _romansTab = BibleTab(
  id: 'romans',
  resourceId: 'kjv',
  location: BibleLocation(bookId: 'romans', chapter: 8),
);
const _genesisTab = BibleTab(
  id: 'genesis',
  resourceId: 'kjv',
  location: BibleLocation(bookId: 'genesis', chapter: 1),
);

final fixtureSpaces = List<StudySpace>.unmodifiable([
  StudySpace(
    id: 'gospel-of-john',
    name: 'Gospel of John',
    tabs: [_johnTab, _psalmTab, _commentaryTab, _romansTab, _genesisTab],
    activeTabId: 'john',
  ),
  StudySpace(
    id: 'psalms-and-prayer',
    name: 'Psalms & prayer',
    tabs: [_psalmTab],
    activeTabId: 'psalm',
  ),
  StudySpace(
    id: 'beginnings',
    name: 'Beginnings',
    // Pin state belongs to the tab as held by a space, so these are this
    // space's own definitions rather than the link tabs above.
    tabs: const [
      BibleTab(
        id: 'genesis',
        resourceId: 'kjv',
        isPinned: true,
        location: BibleLocation(bookId: 'genesis', chapter: 1),
      ),
      BibleTab(
        id: 'john',
        resourceId: 'kjv',
        location: BibleLocation(bookId: 'john', chapter: 1),
      ),
    ],
    activeTabId: 'genesis',
  ),
]);

Passage _verse(int number, String text, {String? heading}) =>
    Passage(verseStart: number, verseEnd: number, text: text, heading: heading);

final pages = <String, TabPage>{
  'john': TabPage(
    title: 'John 1',
    subtitle: 'The Gospel according to John',
    passages: [
      _verse(
        1,
        'In the beginning was the Word, and the Word was with God, and the Word was God.',
        heading: 'The Word made flesh',
      ),
      _verse(2, 'The same was in the beginning with God.'),
      _verse(
        3,
        'All things were made by him; and without him was not any thing made that was made.',
      ),
      _verse(4, 'In him was life; and the life was the light of men.'),
      _verse(
        5,
        'And the light shineth in darkness; and the darkness comprehended it not.',
      ),
      _verse(6, 'There was a man sent from God, whose name was John.'),
      _verse(
        7,
        'The same came for a witness, to bear witness of the Light, that all men through him might believe.',
      ),
      _verse(
        8,
        'He was not that Light, but was sent to bear witness of that Light.',
      ),
      _verse(
        9,
        'That was the true Light, which lighteth every man that cometh into the world.',
      ),
      _verse(
        10,
        'He was in the world, and the world was made by him, and the world knew him not.',
      ),
      _verse(11, 'He came unto his own, and his own received him not.'),
      _verse(
        12,
        'But as many as received him, to them gave he power to become the sons of God, even to them that believe on his name:',
      ),
      _verse(
        13,
        'Which were born, not of blood, nor of the will of the flesh, nor of the will of man, but of God.',
      ),
      _verse(
        14,
        'And the Word was made flesh, and dwelt among us, (and we beheld his glory, the glory as of the only begotten of the Father,) full of grace and truth.',
      ),
    ],
  ),
  'psalm': TabPage(
    title: 'Psalm 23',
    subtitle: 'The Book of Psalms',
    passages: [
      _verse(
        1,
        'The LORD is my shepherd; I shall not want.',
        heading: 'A Psalm of David',
      ),
      _verse(
        2,
        'He maketh me to lie down in green pastures: he leadeth me beside the still waters.',
      ),
      _verse(
        3,
        'He restoreth my soul: he leadeth me in the paths of righteousness for his name’s sake.',
      ),
      _verse(
        4,
        'Yea, though I walk through the valley of the shadow of death, I will fear no evil: for thou art with me; thy rod and thy staff they comfort me.',
      ),
      _verse(
        5,
        'Thou preparest a table before me in the presence of mine enemies: thou anointest my head with oil; my cup runneth over.',
      ),
      _verse(
        6,
        'Surely goodness and mercy shall follow me all the days of my life: and I will dwell in the house of the LORD for ever.',
      ),
    ],
  ),
  'romans': TabPage(
    title: 'Romans 8',
    subtitle: 'The Epistle to the Romans',
    passages: [
      _verse(
        1,
        'There is therefore now no condemnation to them which are in Christ Jesus, who walk not after the flesh, but after the Spirit.',
        heading: 'Life in the Spirit',
      ),
      _verse(
        2,
        'For the law of the Spirit of life in Christ Jesus hath made me free from the law of sin and death.',
      ),
      _verse(
        3,
        'For what the law could not do, in that it was weak through the flesh, God sending his own Son in the likeness of sinful flesh, and for sin, condemned sin in the flesh:',
      ),
      _verse(
        4,
        'That the righteousness of the law might be fulfilled in us, who walk not after the flesh, but after the Spirit.',
      ),
      _verse(
        5,
        'For they that are after the flesh do mind the things of the flesh; but they that are after the Spirit the things of the Spirit.',
      ),
      _verse(
        6,
        'For to be carnally minded is death; but to be spiritually minded is life and peace.',
      ),
      _verse(
        7,
        'Because the carnal mind is enmity against God: for it is not subject to the law of God, neither indeed can be.',
      ),
      _verse(8, 'So then they that are in the flesh cannot please God.'),
    ],
  ),
  'genesis': TabPage(
    title: 'Genesis 1',
    subtitle: 'The First Book of Moses',
    passages: [
      _verse(
        1,
        'In the beginning God created the heaven and the earth.',
        heading: 'The beginning',
      ),
      _verse(
        2,
        'And the earth was without form, and void; and darkness was upon the face of the deep. And the Spirit of God moved upon the face of the waters.',
      ),
      _verse(3, 'And God said, Let there be light: and there was light.'),
      _verse(
        4,
        'And God saw the light, that it was good: and God divided the light from the darkness.',
      ),
      _verse(
        5,
        'And God called the light Day, and the darkness he called Night. And the evening and the morning were the first day.',
      ),
      _verse(
        6,
        'And God said, Let there be a firmament in the midst of the waters, and let it divide the waters from the waters.',
      ),
      _verse(
        7,
        'And God made the firmament, and divided the waters which were under the firmament from the waters which were above the firmament: and it was so.',
      ),
      _verse(
        8,
        'And God called the firmament Heaven. And the evening and the morning were the second day.',
      ),
    ],
  ),
  'commentary': TabPage(
    title: 'John 1:1–5',
    subtitle: 'The Gospel according to John',
    passages: [
      const Passage(
        verseStart: 1,
        verseEnd: 2,
        text: 'In the beginning was the Word. The opening words of John’s Gospel direct our attention beyond the beginning of creation, to the One who already was.',
        heading: 'The eternal Word',
      ),
      const Passage(
        verseStart: 1,
        verseEnd: 2,
        text: 'Here the Word is distinguished from the Father, and yet declared to be God. Before the world was made, there was fellowship; before there was time, there was the Word.',
      ),
      const Passage(
        verseStart: 3,
        verseEnd: 3,
        text: 'The creation is not independent of its Creator. Every thing that has come into being owes its existence to him. The same Word who is revealed in the Gospel is the source of all life.',
        heading: 'All things were made by him',
      ),
      const Passage(
        verseStart: 4,
        verseEnd: 5,
        text: 'Life and light belong together in this passage. The light shines in darkness: it is not extinguished by the darkness into which it comes. John begins with this assurance before he tells the story of the Word dwelling among us.',
        heading: 'The light of men',
      ),
    ],
  ),
};

/// Preview-only resolution. Tabs never know where or how content is loaded.
const FixturePageStore fixturePageStore = FixturePageStore();

final class FixturePageStore implements PageStore {
  const FixturePageStore();

  @override
  TabPage? pageFor(StudyTab tab) {
    final id = switch (tab) {
      BibleTab(resourceId: 'kjv', location: final location) => switch ((
        location.bookId,
        location.chapter,
      )) {
        ('john', 1) => 'john',
        ('psalms', 23) => 'psalm',
        ('romans', 8) => 'romans',
        ('genesis', 1) => 'genesis',
        _ => null,
      },
      CommentaryTab(
        resourceId: 'matthew-henry',
        location: CommentaryLocation(entryId: 'john-1-1-5'),
      ) =>
        'commentary',
      _ => null,
    };
    return pages[id];
  }

  @override
  ({String name, String blurb})? resource(String resourceId) =>
      _fixtureResources[resourceId];
}

/// Null-tab convenience for provider wiring and tests.
TabPage? fixturePageFor(StudyTab? tab) =>
    tab == null ? null : fixturePageStore.pageFor(tab);

/// The preview study library: bundled spaces served as snapshots.
const FixtureLibrary fixtureLibrary = FixtureLibrary();

final class FixtureLibrary implements StudyLibrary {
  const FixtureLibrary();

  @override
  List<StudySpace> spaces() => fixtureSpaces;
}
