import 'package:flutter/foundation.dart';

import '../domain/models/study_space.dart';
import '../domain/models/study_tab.dart';

@immutable
class ReadingDocument {
  const ReadingDocument(
    this.id,
    this.title,
    this.kicker,
    this.heading,
    this.paragraphs, {
    this.commentary = false,
  });

  final String id;
  final String title;
  final String kicker;
  final String heading;
  final List<String> paragraphs;
  final bool commentary;
  String get tabTitle => commentary ? 'Matthew Henry' : title;
  String get resource =>
      commentary ? 'Commentary on John 1' : 'King James Version';
}

const documents = <String, ReadingDocument>{
  'john': ReadingDocument(
    'john',
    'John 1',
    'The Gospel according to John',
    'The Word made flesh',
    [
      'In the beginning was the Word, and the Word was with God, and the Word was God.',
      'The same was in the beginning with God.',
      'All things were made by him; and without him was not any thing made that was made.',
      'In him was life; and the life was the light of men.',
      'And the light shineth in darkness; and the darkness comprehended it not.',
      'There was a man sent from God, whose name was John.',
      'The same came for a witness, to bear witness of the Light, that all men through him might believe.',
      'He was not that Light, but was sent to bear witness of that Light.',
      'That was the true Light, which lighteth every man that cometh into the world.',
      'He was in the world, and the world was made by him, and the world knew him not.',
      'He came unto his own, and his own received him not.',
      'But as many as received him, to them gave he power to become the sons of God, even to them that believe on his name:',
      'Which were born, not of blood, nor of the will of the flesh, nor of the will of man, but of God.',
      'And the Word was made flesh, and dwelt among us, (and we beheld his glory, the glory as of the only begotten of the Father,) full of grace and truth.',
    ],
  ),
  'psalm': ReadingDocument(
    'psalm',
    'Psalm 23',
    'The Book of Psalms',
    'A Psalm of David',
    [
      'The LORD is my shepherd; I shall not want.',
      'He maketh me to lie down in green pastures: he leadeth me beside the still waters.',
      'He restoreth my soul: he leadeth me in the paths of righteousness for his name’s sake.',
      'Yea, though I walk through the valley of the shadow of death, I will fear no evil: for thou art with me; thy rod and thy staff they comfort me.',
      'Thou preparest a table before me in the presence of mine enemies: thou anointest my head with oil; my cup runneth over.',
      'Surely goodness and mercy shall follow me all the days of my life: and I will dwell in the house of the LORD for ever.',
    ],
  ),
  'romans': ReadingDocument(
    'romans',
    'Romans 8',
    'The Epistle to the Romans',
    'Life in the Spirit',
    [
      'There is therefore now no condemnation to them which are in Christ Jesus, who walk not after the flesh, but after the Spirit.',
      'For the law of the Spirit of life in Christ Jesus hath made me free from the law of sin and death.',
      'For what the law could not do, in that it was weak through the flesh, God sending his own Son in the likeness of sinful flesh, and for sin, condemned sin in the flesh:',
      'That the righteousness of the law might be fulfilled in us, who walk not after the flesh, but after the Spirit.',
      'For they that are after the flesh do mind the things of the flesh; but they that are after the Spirit the things of the Spirit.',
      'For to be carnally minded is death; but to be spiritually minded is life and peace.',
      'Because the carnal mind is enmity against God: for it is not subject to the law of God, neither indeed can be.',
      'So then they that are in the flesh cannot please God.',
    ],
  ),
  'genesis': ReadingDocument(
    'genesis',
    'Genesis 1',
    'The First Book of Moses',
    'The beginning',
    [
      'In the beginning God created the heaven and the earth.',
      'And the earth was without form, and void; and darkness was upon the face of the deep. And the Spirit of God moved upon the face of the waters.',
      'And God said, Let there be light: and there was light.',
      'And God saw the light, that it was good: and God divided the light from the darkness.',
      'And God called the light Day, and the darkness he called Night. And the evening and the morning were the first day.',
      'And God said, Let there be a firmament in the midst of the waters, and let it divide the waters from the waters.',
      'And God made the firmament, and divided the waters which were under the firmament from the waters which were above the firmament: and it was so.',
      'And God called the firmament Heaven. And the evening and the morning were the second day.',
    ],
  ),
  'commentary': ReadingDocument(
    'commentary',
    'John 1:1–5',
    'The Gospel according to John',
    'The eternal Word',
    [
      'In the beginning was the Word. The opening words of John’s Gospel direct our attention beyond the beginning of creation, to the One who already was.',
      'Here the Word is distinguished from the Father, and yet declared to be God. Before the world was made, there was fellowship; before there was time, there was the Word.',
      'The creation is not independent of its Creator. Every thing that has come into being owes its existence to him. The same Word who is revealed in the Gospel is the source of all life.',
      'Life and light belong together in this passage. The light shines in darkness: it is not extinguished by the darkness into which it comes. John begins with this assurance before he tells the story of the Word dwelling among us.',
    ],
    commentary: true,
  ),
};

const fixtureTabs = <StudyTab>[
  BibleTab(
    id: 'john',
    resourceId: 'kjv',
    isPinned: true,
    location: BibleLocation(bookId: 'john', chapter: 1),
  ),
  BibleTab(
    id: 'psalm',
    resourceId: 'kjv',
    isPinned: true,
    location: BibleLocation(bookId: 'psalms', chapter: 23),
  ),
  CommentaryTab(
    id: 'commentary',
    resourceId: 'matthew-henry',
    isPinned: true,
    location: CommentaryLocation(entryId: 'john-1-1-5'),
  ),
  BibleTab(
    id: 'romans',
    resourceId: 'kjv',
    location: BibleLocation(bookId: 'romans', chapter: 8),
  ),
  BibleTab(
    id: 'genesis',
    resourceId: 'kjv',
    location: BibleLocation(bookId: 'genesis', chapter: 1),
  ),
];

final fixtureSpaces = List<StudySpace>.unmodifiable([
  StudySpace(
    id: 'gospel-of-john',
    name: 'Gospel of John',
    tabs: fixtureTabs,
    activeTabId: 'john',
  ),
  StudySpace(
    id: 'psalms-and-prayer',
    name: 'Psalms & prayer',
    tabs: [fixtureTabs[1]],
    activeTabId: 'psalm',
  ),
  StudySpace(
    id: 'beginnings',
    name: 'Beginnings',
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

/// Preview-only resolution. Tabs never know where or how content is loaded.
ReadingDocument? fixtureDocumentFor(StudyTab? tab) {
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
  return documents[id];
}
