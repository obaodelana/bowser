// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'translation_library.dart';

// ignore_for_file: type=lint
class $TranslationsTable extends Translations
    with TableInfo<$TranslationsTable, TranslationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TranslationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _translationIdMeta = const VerificationMeta(
    'translationId',
  );
  @override
  late final GeneratedColumn<String> translationId = GeneratedColumn<String>(
    'translation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versificationMeta = const VerificationMeta(
    'versification',
  );
  @override
  late final GeneratedColumn<String> versification = GeneratedColumn<String>(
    'versification',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _licenseMeta = const VerificationMeta(
    'license',
  );
  @override
  late final GeneratedColumn<String> license = GeneratedColumn<String>(
    'license',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _buildDateMeta = const VerificationMeta(
    'buildDate',
  );
  @override
  late final GeneratedColumn<String> buildDate = GeneratedColumn<String>(
    'build_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _contentSha256Meta = const VerificationMeta(
    'contentSha256',
  );
  @override
  late final GeneratedColumn<String> contentSha256 = GeneratedColumn<String>(
    'content_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verseCountMeta = const VerificationMeta(
    'verseCount',
  );
  @override
  late final GeneratedColumn<int> verseCount = GeneratedColumn<int>(
    'verse_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileSha256Meta = const VerificationMeta(
    'fileSha256',
  );
  @override
  late final GeneratedColumn<String> fileSha256 = GeneratedColumn<String>(
    'file_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    translationId,
    title,
    language,
    versification,
    license,
    buildDate,
    contentSha256,
    verseCount,
    fileSha256,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'translations';
  @override
  VerificationContext validateIntegrity(
    Insertable<TranslationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('translation_id')) {
      context.handle(
        _translationIdMeta,
        translationId.isAcceptableOrUnknown(
          data['translation_id']!,
          _translationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_translationIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('versification')) {
      context.handle(
        _versificationMeta,
        versification.isAcceptableOrUnknown(
          data['versification']!,
          _versificationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_versificationMeta);
    }
    if (data.containsKey('license')) {
      context.handle(
        _licenseMeta,
        license.isAcceptableOrUnknown(data['license']!, _licenseMeta),
      );
    } else if (isInserting) {
      context.missing(_licenseMeta);
    }
    if (data.containsKey('build_date')) {
      context.handle(
        _buildDateMeta,
        buildDate.isAcceptableOrUnknown(data['build_date']!, _buildDateMeta),
      );
    }
    if (data.containsKey('content_sha256')) {
      context.handle(
        _contentSha256Meta,
        contentSha256.isAcceptableOrUnknown(
          data['content_sha256']!,
          _contentSha256Meta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentSha256Meta);
    }
    if (data.containsKey('verse_count')) {
      context.handle(
        _verseCountMeta,
        verseCount.isAcceptableOrUnknown(data['verse_count']!, _verseCountMeta),
      );
    } else if (isInserting) {
      context.missing(_verseCountMeta);
    }
    if (data.containsKey('file_sha256')) {
      context.handle(
        _fileSha256Meta,
        fileSha256.isAcceptableOrUnknown(data['file_sha256']!, _fileSha256Meta),
      );
    } else if (isInserting) {
      context.missing(_fileSha256Meta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {translationId};
  @override
  TranslationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TranslationRow(
      translationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translation_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      versification: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}versification'],
      )!,
      license: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license'],
      )!,
      buildDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}build_date'],
      )!,
      contentSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_sha256'],
      )!,
      verseCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_count'],
      )!,
      fileSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_sha256'],
      )!,
    );
  }

  @override
  $TranslationsTable createAlias(String alias) {
    return $TranslationsTable(attachedDatabase, alias);
  }
}

class TranslationRow extends DataClass implements Insertable<TranslationRow> {
  final String translationId;
  final String title;
  final String language;
  final String versification;
  final String license;
  final String buildDate;
  final String contentSha256;
  final int verseCount;
  final String fileSha256;
  const TranslationRow({
    required this.translationId,
    required this.title,
    required this.language,
    required this.versification,
    required this.license,
    required this.buildDate,
    required this.contentSha256,
    required this.verseCount,
    required this.fileSha256,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['translation_id'] = Variable<String>(translationId);
    map['title'] = Variable<String>(title);
    map['language'] = Variable<String>(language);
    map['versification'] = Variable<String>(versification);
    map['license'] = Variable<String>(license);
    map['build_date'] = Variable<String>(buildDate);
    map['content_sha256'] = Variable<String>(contentSha256);
    map['verse_count'] = Variable<int>(verseCount);
    map['file_sha256'] = Variable<String>(fileSha256);
    return map;
  }

  TranslationsCompanion toCompanion(bool nullToAbsent) {
    return TranslationsCompanion(
      translationId: Value(translationId),
      title: Value(title),
      language: Value(language),
      versification: Value(versification),
      license: Value(license),
      buildDate: Value(buildDate),
      contentSha256: Value(contentSha256),
      verseCount: Value(verseCount),
      fileSha256: Value(fileSha256),
    );
  }

  factory TranslationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TranslationRow(
      translationId: serializer.fromJson<String>(json['translationId']),
      title: serializer.fromJson<String>(json['title']),
      language: serializer.fromJson<String>(json['language']),
      versification: serializer.fromJson<String>(json['versification']),
      license: serializer.fromJson<String>(json['license']),
      buildDate: serializer.fromJson<String>(json['buildDate']),
      contentSha256: serializer.fromJson<String>(json['contentSha256']),
      verseCount: serializer.fromJson<int>(json['verseCount']),
      fileSha256: serializer.fromJson<String>(json['fileSha256']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'translationId': serializer.toJson<String>(translationId),
      'title': serializer.toJson<String>(title),
      'language': serializer.toJson<String>(language),
      'versification': serializer.toJson<String>(versification),
      'license': serializer.toJson<String>(license),
      'buildDate': serializer.toJson<String>(buildDate),
      'contentSha256': serializer.toJson<String>(contentSha256),
      'verseCount': serializer.toJson<int>(verseCount),
      'fileSha256': serializer.toJson<String>(fileSha256),
    };
  }

  TranslationRow copyWith({
    String? translationId,
    String? title,
    String? language,
    String? versification,
    String? license,
    String? buildDate,
    String? contentSha256,
    int? verseCount,
    String? fileSha256,
  }) => TranslationRow(
    translationId: translationId ?? this.translationId,
    title: title ?? this.title,
    language: language ?? this.language,
    versification: versification ?? this.versification,
    license: license ?? this.license,
    buildDate: buildDate ?? this.buildDate,
    contentSha256: contentSha256 ?? this.contentSha256,
    verseCount: verseCount ?? this.verseCount,
    fileSha256: fileSha256 ?? this.fileSha256,
  );
  TranslationRow copyWithCompanion(TranslationsCompanion data) {
    return TranslationRow(
      translationId: data.translationId.present
          ? data.translationId.value
          : this.translationId,
      title: data.title.present ? data.title.value : this.title,
      language: data.language.present ? data.language.value : this.language,
      versification: data.versification.present
          ? data.versification.value
          : this.versification,
      license: data.license.present ? data.license.value : this.license,
      buildDate: data.buildDate.present ? data.buildDate.value : this.buildDate,
      contentSha256: data.contentSha256.present
          ? data.contentSha256.value
          : this.contentSha256,
      verseCount: data.verseCount.present
          ? data.verseCount.value
          : this.verseCount,
      fileSha256: data.fileSha256.present
          ? data.fileSha256.value
          : this.fileSha256,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TranslationRow(')
          ..write('translationId: $translationId, ')
          ..write('title: $title, ')
          ..write('language: $language, ')
          ..write('versification: $versification, ')
          ..write('license: $license, ')
          ..write('buildDate: $buildDate, ')
          ..write('contentSha256: $contentSha256, ')
          ..write('verseCount: $verseCount, ')
          ..write('fileSha256: $fileSha256')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    translationId,
    title,
    language,
    versification,
    license,
    buildDate,
    contentSha256,
    verseCount,
    fileSha256,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TranslationRow &&
          other.translationId == this.translationId &&
          other.title == this.title &&
          other.language == this.language &&
          other.versification == this.versification &&
          other.license == this.license &&
          other.buildDate == this.buildDate &&
          other.contentSha256 == this.contentSha256 &&
          other.verseCount == this.verseCount &&
          other.fileSha256 == this.fileSha256);
}

class TranslationsCompanion extends UpdateCompanion<TranslationRow> {
  final Value<String> translationId;
  final Value<String> title;
  final Value<String> language;
  final Value<String> versification;
  final Value<String> license;
  final Value<String> buildDate;
  final Value<String> contentSha256;
  final Value<int> verseCount;
  final Value<String> fileSha256;
  final Value<int> rowid;
  const TranslationsCompanion({
    this.translationId = const Value.absent(),
    this.title = const Value.absent(),
    this.language = const Value.absent(),
    this.versification = const Value.absent(),
    this.license = const Value.absent(),
    this.buildDate = const Value.absent(),
    this.contentSha256 = const Value.absent(),
    this.verseCount = const Value.absent(),
    this.fileSha256 = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TranslationsCompanion.insert({
    required String translationId,
    required String title,
    required String language,
    required String versification,
    required String license,
    this.buildDate = const Value.absent(),
    required String contentSha256,
    required int verseCount,
    required String fileSha256,
    this.rowid = const Value.absent(),
  }) : translationId = Value(translationId),
       title = Value(title),
       language = Value(language),
       versification = Value(versification),
       license = Value(license),
       contentSha256 = Value(contentSha256),
       verseCount = Value(verseCount),
       fileSha256 = Value(fileSha256);
  static Insertable<TranslationRow> custom({
    Expression<String>? translationId,
    Expression<String>? title,
    Expression<String>? language,
    Expression<String>? versification,
    Expression<String>? license,
    Expression<String>? buildDate,
    Expression<String>? contentSha256,
    Expression<int>? verseCount,
    Expression<String>? fileSha256,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (translationId != null) 'translation_id': translationId,
      if (title != null) 'title': title,
      if (language != null) 'language': language,
      if (versification != null) 'versification': versification,
      if (license != null) 'license': license,
      if (buildDate != null) 'build_date': buildDate,
      if (contentSha256 != null) 'content_sha256': contentSha256,
      if (verseCount != null) 'verse_count': verseCount,
      if (fileSha256 != null) 'file_sha256': fileSha256,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TranslationsCompanion copyWith({
    Value<String>? translationId,
    Value<String>? title,
    Value<String>? language,
    Value<String>? versification,
    Value<String>? license,
    Value<String>? buildDate,
    Value<String>? contentSha256,
    Value<int>? verseCount,
    Value<String>? fileSha256,
    Value<int>? rowid,
  }) {
    return TranslationsCompanion(
      translationId: translationId ?? this.translationId,
      title: title ?? this.title,
      language: language ?? this.language,
      versification: versification ?? this.versification,
      license: license ?? this.license,
      buildDate: buildDate ?? this.buildDate,
      contentSha256: contentSha256 ?? this.contentSha256,
      verseCount: verseCount ?? this.verseCount,
      fileSha256: fileSha256 ?? this.fileSha256,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (translationId.present) {
      map['translation_id'] = Variable<String>(translationId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (versification.present) {
      map['versification'] = Variable<String>(versification.value);
    }
    if (license.present) {
      map['license'] = Variable<String>(license.value);
    }
    if (buildDate.present) {
      map['build_date'] = Variable<String>(buildDate.value);
    }
    if (contentSha256.present) {
      map['content_sha256'] = Variable<String>(contentSha256.value);
    }
    if (verseCount.present) {
      map['verse_count'] = Variable<int>(verseCount.value);
    }
    if (fileSha256.present) {
      map['file_sha256'] = Variable<String>(fileSha256.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TranslationsCompanion(')
          ..write('translationId: $translationId, ')
          ..write('title: $title, ')
          ..write('language: $language, ')
          ..write('versification: $versification, ')
          ..write('license: $license, ')
          ..write('buildDate: $buildDate, ')
          ..write('contentSha256: $contentSha256, ')
          ..write('verseCount: $verseCount, ')
          ..write('fileSha256: $fileSha256, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BooksTable extends Books with TableInfo<$BooksTable, BookRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _translationIdMeta = const VerificationMeta(
    'translationId',
  );
  @override
  late final GeneratedColumn<String> translationId = GeneratedColumn<String>(
    'translation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookOrderMeta = const VerificationMeta(
    'bookOrder',
  );
  @override
  late final GeneratedColumn<int> bookOrder = GeneratedColumn<int>(
    'book_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usfmMeta = const VerificationMeta('usfm');
  @override
  late final GeneratedColumn<String> usfm = GeneratedColumn<String>(
    'usfm',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    translationId,
    bookId,
    name,
    bookOrder,
    usfm,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'books';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('translation_id')) {
      context.handle(
        _translationIdMeta,
        translationId.isAcceptableOrUnknown(
          data['translation_id']!,
          _translationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_translationIdMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('book_order')) {
      context.handle(
        _bookOrderMeta,
        bookOrder.isAcceptableOrUnknown(data['book_order']!, _bookOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_bookOrderMeta);
    }
    if (data.containsKey('usfm')) {
      context.handle(
        _usfmMeta,
        usfm.isAcceptableOrUnknown(data['usfm']!, _usfmMeta),
      );
    } else if (isInserting) {
      context.missing(_usfmMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {translationId, bookId};
  @override
  BookRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookRow(
      translationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translation_id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      bookOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_order'],
      )!,
      usfm: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}usfm'],
      )!,
    );
  }

  @override
  $BooksTable createAlias(String alias) {
    return $BooksTable(attachedDatabase, alias);
  }
}

class BookRow extends DataClass implements Insertable<BookRow> {
  final String translationId;
  final String bookId;
  final String name;
  final int bookOrder;
  final String usfm;
  const BookRow({
    required this.translationId,
    required this.bookId,
    required this.name,
    required this.bookOrder,
    required this.usfm,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['translation_id'] = Variable<String>(translationId);
    map['book_id'] = Variable<String>(bookId);
    map['name'] = Variable<String>(name);
    map['book_order'] = Variable<int>(bookOrder);
    map['usfm'] = Variable<String>(usfm);
    return map;
  }

  BooksCompanion toCompanion(bool nullToAbsent) {
    return BooksCompanion(
      translationId: Value(translationId),
      bookId: Value(bookId),
      name: Value(name),
      bookOrder: Value(bookOrder),
      usfm: Value(usfm),
    );
  }

  factory BookRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookRow(
      translationId: serializer.fromJson<String>(json['translationId']),
      bookId: serializer.fromJson<String>(json['bookId']),
      name: serializer.fromJson<String>(json['name']),
      bookOrder: serializer.fromJson<int>(json['bookOrder']),
      usfm: serializer.fromJson<String>(json['usfm']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'translationId': serializer.toJson<String>(translationId),
      'bookId': serializer.toJson<String>(bookId),
      'name': serializer.toJson<String>(name),
      'bookOrder': serializer.toJson<int>(bookOrder),
      'usfm': serializer.toJson<String>(usfm),
    };
  }

  BookRow copyWith({
    String? translationId,
    String? bookId,
    String? name,
    int? bookOrder,
    String? usfm,
  }) => BookRow(
    translationId: translationId ?? this.translationId,
    bookId: bookId ?? this.bookId,
    name: name ?? this.name,
    bookOrder: bookOrder ?? this.bookOrder,
    usfm: usfm ?? this.usfm,
  );
  BookRow copyWithCompanion(BooksCompanion data) {
    return BookRow(
      translationId: data.translationId.present
          ? data.translationId.value
          : this.translationId,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      name: data.name.present ? data.name.value : this.name,
      bookOrder: data.bookOrder.present ? data.bookOrder.value : this.bookOrder,
      usfm: data.usfm.present ? data.usfm.value : this.usfm,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookRow(')
          ..write('translationId: $translationId, ')
          ..write('bookId: $bookId, ')
          ..write('name: $name, ')
          ..write('bookOrder: $bookOrder, ')
          ..write('usfm: $usfm')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(translationId, bookId, name, bookOrder, usfm);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookRow &&
          other.translationId == this.translationId &&
          other.bookId == this.bookId &&
          other.name == this.name &&
          other.bookOrder == this.bookOrder &&
          other.usfm == this.usfm);
}

class BooksCompanion extends UpdateCompanion<BookRow> {
  final Value<String> translationId;
  final Value<String> bookId;
  final Value<String> name;
  final Value<int> bookOrder;
  final Value<String> usfm;
  final Value<int> rowid;
  const BooksCompanion({
    this.translationId = const Value.absent(),
    this.bookId = const Value.absent(),
    this.name = const Value.absent(),
    this.bookOrder = const Value.absent(),
    this.usfm = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BooksCompanion.insert({
    required String translationId,
    required String bookId,
    required String name,
    required int bookOrder,
    required String usfm,
    this.rowid = const Value.absent(),
  }) : translationId = Value(translationId),
       bookId = Value(bookId),
       name = Value(name),
       bookOrder = Value(bookOrder),
       usfm = Value(usfm);
  static Insertable<BookRow> custom({
    Expression<String>? translationId,
    Expression<String>? bookId,
    Expression<String>? name,
    Expression<int>? bookOrder,
    Expression<String>? usfm,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (translationId != null) 'translation_id': translationId,
      if (bookId != null) 'book_id': bookId,
      if (name != null) 'name': name,
      if (bookOrder != null) 'book_order': bookOrder,
      if (usfm != null) 'usfm': usfm,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BooksCompanion copyWith({
    Value<String>? translationId,
    Value<String>? bookId,
    Value<String>? name,
    Value<int>? bookOrder,
    Value<String>? usfm,
    Value<int>? rowid,
  }) {
    return BooksCompanion(
      translationId: translationId ?? this.translationId,
      bookId: bookId ?? this.bookId,
      name: name ?? this.name,
      bookOrder: bookOrder ?? this.bookOrder,
      usfm: usfm ?? this.usfm,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (translationId.present) {
      map['translation_id'] = Variable<String>(translationId.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (bookOrder.present) {
      map['book_order'] = Variable<int>(bookOrder.value);
    }
    if (usfm.present) {
      map['usfm'] = Variable<String>(usfm.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BooksCompanion(')
          ..write('translationId: $translationId, ')
          ..write('bookId: $bookId, ')
          ..write('name: $name, ')
          ..write('bookOrder: $bookOrder, ')
          ..write('usfm: $usfm, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VersesTable extends Verses with TableInfo<$VersesTable, VerseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VersesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _translationIdMeta = const VerificationMeta(
    'translationId',
  );
  @override
  late final GeneratedColumn<String> translationId = GeneratedColumn<String>(
    'translation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterMeta = const VerificationMeta(
    'chapter',
  );
  @override
  late final GeneratedColumn<int> chapter = GeneratedColumn<int>(
    'chapter',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verseStartMeta = const VerificationMeta(
    'verseStart',
  );
  @override
  late final GeneratedColumn<int> verseStart = GeneratedColumn<int>(
    'verse_start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verseEndMeta = const VerificationMeta(
    'verseEnd',
  );
  @override
  late final GeneratedColumn<int> verseEnd = GeneratedColumn<int>(
    'verse_end',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _headingMeta = const VerificationMeta(
    'heading',
  );
  @override
  late final GeneratedColumn<String> heading = GeneratedColumn<String>(
    'heading',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    translationId,
    bookId,
    chapter,
    verseStart,
    verseEnd,
    body,
    heading,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'verses';
  @override
  VerificationContext validateIntegrity(
    Insertable<VerseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('translation_id')) {
      context.handle(
        _translationIdMeta,
        translationId.isAcceptableOrUnknown(
          data['translation_id']!,
          _translationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_translationIdMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('chapter')) {
      context.handle(
        _chapterMeta,
        chapter.isAcceptableOrUnknown(data['chapter']!, _chapterMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterMeta);
    }
    if (data.containsKey('verse_start')) {
      context.handle(
        _verseStartMeta,
        verseStart.isAcceptableOrUnknown(data['verse_start']!, _verseStartMeta),
      );
    } else if (isInserting) {
      context.missing(_verseStartMeta);
    }
    if (data.containsKey('verse_end')) {
      context.handle(
        _verseEndMeta,
        verseEnd.isAcceptableOrUnknown(data['verse_end']!, _verseEndMeta),
      );
    } else if (isInserting) {
      context.missing(_verseEndMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('heading')) {
      context.handle(
        _headingMeta,
        heading.isAcceptableOrUnknown(data['heading']!, _headingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    translationId,
    bookId,
    chapter,
    verseStart,
  };
  @override
  VerseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VerseRow(
      translationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translation_id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      chapter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter'],
      )!,
      verseStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_start'],
      )!,
      verseEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_end'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      heading: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}heading'],
      )!,
    );
  }

  @override
  $VersesTable createAlias(String alias) {
    return $VersesTable(attachedDatabase, alias);
  }
}

class VerseRow extends DataClass implements Insertable<VerseRow> {
  final String translationId;
  final String bookId;
  final int chapter;
  final int verseStart;
  final int verseEnd;
  final String body;
  final String heading;
  const VerseRow({
    required this.translationId,
    required this.bookId,
    required this.chapter,
    required this.verseStart,
    required this.verseEnd,
    required this.body,
    required this.heading,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['translation_id'] = Variable<String>(translationId);
    map['book_id'] = Variable<String>(bookId);
    map['chapter'] = Variable<int>(chapter);
    map['verse_start'] = Variable<int>(verseStart);
    map['verse_end'] = Variable<int>(verseEnd);
    map['body'] = Variable<String>(body);
    map['heading'] = Variable<String>(heading);
    return map;
  }

  VersesCompanion toCompanion(bool nullToAbsent) {
    return VersesCompanion(
      translationId: Value(translationId),
      bookId: Value(bookId),
      chapter: Value(chapter),
      verseStart: Value(verseStart),
      verseEnd: Value(verseEnd),
      body: Value(body),
      heading: Value(heading),
    );
  }

  factory VerseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VerseRow(
      translationId: serializer.fromJson<String>(json['translationId']),
      bookId: serializer.fromJson<String>(json['bookId']),
      chapter: serializer.fromJson<int>(json['chapter']),
      verseStart: serializer.fromJson<int>(json['verseStart']),
      verseEnd: serializer.fromJson<int>(json['verseEnd']),
      body: serializer.fromJson<String>(json['body']),
      heading: serializer.fromJson<String>(json['heading']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'translationId': serializer.toJson<String>(translationId),
      'bookId': serializer.toJson<String>(bookId),
      'chapter': serializer.toJson<int>(chapter),
      'verseStart': serializer.toJson<int>(verseStart),
      'verseEnd': serializer.toJson<int>(verseEnd),
      'body': serializer.toJson<String>(body),
      'heading': serializer.toJson<String>(heading),
    };
  }

  VerseRow copyWith({
    String? translationId,
    String? bookId,
    int? chapter,
    int? verseStart,
    int? verseEnd,
    String? body,
    String? heading,
  }) => VerseRow(
    translationId: translationId ?? this.translationId,
    bookId: bookId ?? this.bookId,
    chapter: chapter ?? this.chapter,
    verseStart: verseStart ?? this.verseStart,
    verseEnd: verseEnd ?? this.verseEnd,
    body: body ?? this.body,
    heading: heading ?? this.heading,
  );
  VerseRow copyWithCompanion(VersesCompanion data) {
    return VerseRow(
      translationId: data.translationId.present
          ? data.translationId.value
          : this.translationId,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      chapter: data.chapter.present ? data.chapter.value : this.chapter,
      verseStart: data.verseStart.present
          ? data.verseStart.value
          : this.verseStart,
      verseEnd: data.verseEnd.present ? data.verseEnd.value : this.verseEnd,
      body: data.body.present ? data.body.value : this.body,
      heading: data.heading.present ? data.heading.value : this.heading,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VerseRow(')
          ..write('translationId: $translationId, ')
          ..write('bookId: $bookId, ')
          ..write('chapter: $chapter, ')
          ..write('verseStart: $verseStart, ')
          ..write('verseEnd: $verseEnd, ')
          ..write('body: $body, ')
          ..write('heading: $heading')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    translationId,
    bookId,
    chapter,
    verseStart,
    verseEnd,
    body,
    heading,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VerseRow &&
          other.translationId == this.translationId &&
          other.bookId == this.bookId &&
          other.chapter == this.chapter &&
          other.verseStart == this.verseStart &&
          other.verseEnd == this.verseEnd &&
          other.body == this.body &&
          other.heading == this.heading);
}

class VersesCompanion extends UpdateCompanion<VerseRow> {
  final Value<String> translationId;
  final Value<String> bookId;
  final Value<int> chapter;
  final Value<int> verseStart;
  final Value<int> verseEnd;
  final Value<String> body;
  final Value<String> heading;
  final Value<int> rowid;
  const VersesCompanion({
    this.translationId = const Value.absent(),
    this.bookId = const Value.absent(),
    this.chapter = const Value.absent(),
    this.verseStart = const Value.absent(),
    this.verseEnd = const Value.absent(),
    this.body = const Value.absent(),
    this.heading = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VersesCompanion.insert({
    required String translationId,
    required String bookId,
    required int chapter,
    required int verseStart,
    required int verseEnd,
    required String body,
    this.heading = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : translationId = Value(translationId),
       bookId = Value(bookId),
       chapter = Value(chapter),
       verseStart = Value(verseStart),
       verseEnd = Value(verseEnd),
       body = Value(body);
  static Insertable<VerseRow> custom({
    Expression<String>? translationId,
    Expression<String>? bookId,
    Expression<int>? chapter,
    Expression<int>? verseStart,
    Expression<int>? verseEnd,
    Expression<String>? body,
    Expression<String>? heading,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (translationId != null) 'translation_id': translationId,
      if (bookId != null) 'book_id': bookId,
      if (chapter != null) 'chapter': chapter,
      if (verseStart != null) 'verse_start': verseStart,
      if (verseEnd != null) 'verse_end': verseEnd,
      if (body != null) 'body': body,
      if (heading != null) 'heading': heading,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VersesCompanion copyWith({
    Value<String>? translationId,
    Value<String>? bookId,
    Value<int>? chapter,
    Value<int>? verseStart,
    Value<int>? verseEnd,
    Value<String>? body,
    Value<String>? heading,
    Value<int>? rowid,
  }) {
    return VersesCompanion(
      translationId: translationId ?? this.translationId,
      bookId: bookId ?? this.bookId,
      chapter: chapter ?? this.chapter,
      verseStart: verseStart ?? this.verseStart,
      verseEnd: verseEnd ?? this.verseEnd,
      body: body ?? this.body,
      heading: heading ?? this.heading,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (translationId.present) {
      map['translation_id'] = Variable<String>(translationId.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (chapter.present) {
      map['chapter'] = Variable<int>(chapter.value);
    }
    if (verseStart.present) {
      map['verse_start'] = Variable<int>(verseStart.value);
    }
    if (verseEnd.present) {
      map['verse_end'] = Variable<int>(verseEnd.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (heading.present) {
      map['heading'] = Variable<String>(heading.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VersesCompanion(')
          ..write('translationId: $translationId, ')
          ..write('bookId: $bookId, ')
          ..write('chapter: $chapter, ')
          ..write('verseStart: $verseStart, ')
          ..write('verseEnd: $verseEnd, ')
          ..write('body: $body, ')
          ..write('heading: $heading, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$TranslationLibrary extends GeneratedDatabase {
  _$TranslationLibrary(QueryExecutor e) : super(e);
  $TranslationLibraryManager get managers => $TranslationLibraryManager(this);
  late final $TranslationsTable translations = $TranslationsTable(this);
  late final $BooksTable books = $BooksTable(this);
  late final $VersesTable verses = $VersesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    translations,
    books,
    verses,
  ];
}

typedef $$TranslationsTableCreateCompanionBuilder =
    TranslationsCompanion Function({
      required String translationId,
      required String title,
      required String language,
      required String versification,
      required String license,
      Value<String> buildDate,
      required String contentSha256,
      required int verseCount,
      required String fileSha256,
      Value<int> rowid,
    });
typedef $$TranslationsTableUpdateCompanionBuilder =
    TranslationsCompanion Function({
      Value<String> translationId,
      Value<String> title,
      Value<String> language,
      Value<String> versification,
      Value<String> license,
      Value<String> buildDate,
      Value<String> contentSha256,
      Value<int> verseCount,
      Value<String> fileSha256,
      Value<int> rowid,
    });

class $$TranslationsTableFilterComposer
    extends Composer<_$TranslationLibrary, $TranslationsTable> {
  $$TranslationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get translationId => $composableBuilder(
    column: $table.translationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get versification => $composableBuilder(
    column: $table.versification,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get license => $composableBuilder(
    column: $table.license,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get buildDate => $composableBuilder(
    column: $table.buildDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentSha256 => $composableBuilder(
    column: $table.contentSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseCount => $composableBuilder(
    column: $table.verseCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileSha256 => $composableBuilder(
    column: $table.fileSha256,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TranslationsTableOrderingComposer
    extends Composer<_$TranslationLibrary, $TranslationsTable> {
  $$TranslationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get translationId => $composableBuilder(
    column: $table.translationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get versification => $composableBuilder(
    column: $table.versification,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get license => $composableBuilder(
    column: $table.license,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get buildDate => $composableBuilder(
    column: $table.buildDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentSha256 => $composableBuilder(
    column: $table.contentSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseCount => $composableBuilder(
    column: $table.verseCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileSha256 => $composableBuilder(
    column: $table.fileSha256,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TranslationsTableAnnotationComposer
    extends Composer<_$TranslationLibrary, $TranslationsTable> {
  $$TranslationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get translationId => $composableBuilder(
    column: $table.translationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get versification => $composableBuilder(
    column: $table.versification,
    builder: (column) => column,
  );

  GeneratedColumn<String> get license =>
      $composableBuilder(column: $table.license, builder: (column) => column);

  GeneratedColumn<String> get buildDate =>
      $composableBuilder(column: $table.buildDate, builder: (column) => column);

  GeneratedColumn<String> get contentSha256 => $composableBuilder(
    column: $table.contentSha256,
    builder: (column) => column,
  );

  GeneratedColumn<int> get verseCount => $composableBuilder(
    column: $table.verseCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileSha256 => $composableBuilder(
    column: $table.fileSha256,
    builder: (column) => column,
  );
}

class $$TranslationsTableTableManager
    extends
        RootTableManager<
          _$TranslationLibrary,
          $TranslationsTable,
          TranslationRow,
          $$TranslationsTableFilterComposer,
          $$TranslationsTableOrderingComposer,
          $$TranslationsTableAnnotationComposer,
          $$TranslationsTableCreateCompanionBuilder,
          $$TranslationsTableUpdateCompanionBuilder,
          (
            TranslationRow,
            BaseReferences<
              _$TranslationLibrary,
              $TranslationsTable,
              TranslationRow
            >,
          ),
          TranslationRow,
          PrefetchHooks Function()
        > {
  $$TranslationsTableTableManager(
    _$TranslationLibrary db,
    $TranslationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TranslationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TranslationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TranslationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> translationId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> versification = const Value.absent(),
                Value<String> license = const Value.absent(),
                Value<String> buildDate = const Value.absent(),
                Value<String> contentSha256 = const Value.absent(),
                Value<int> verseCount = const Value.absent(),
                Value<String> fileSha256 = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TranslationsCompanion(
                translationId: translationId,
                title: title,
                language: language,
                versification: versification,
                license: license,
                buildDate: buildDate,
                contentSha256: contentSha256,
                verseCount: verseCount,
                fileSha256: fileSha256,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String translationId,
                required String title,
                required String language,
                required String versification,
                required String license,
                Value<String> buildDate = const Value.absent(),
                required String contentSha256,
                required int verseCount,
                required String fileSha256,
                Value<int> rowid = const Value.absent(),
              }) => TranslationsCompanion.insert(
                translationId: translationId,
                title: title,
                language: language,
                versification: versification,
                license: license,
                buildDate: buildDate,
                contentSha256: contentSha256,
                verseCount: verseCount,
                fileSha256: fileSha256,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TranslationsTable, TranslationRow>(table),
                  BaseReferences<
                    _$TranslationLibrary,
                    $TranslationsTable,
                    TranslationRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TranslationsTableProcessedTableManager =
    ProcessedTableManager<
      _$TranslationLibrary,
      $TranslationsTable,
      TranslationRow,
      $$TranslationsTableFilterComposer,
      $$TranslationsTableOrderingComposer,
      $$TranslationsTableAnnotationComposer,
      $$TranslationsTableCreateCompanionBuilder,
      $$TranslationsTableUpdateCompanionBuilder,
      (
        TranslationRow,
        BaseReferences<
          _$TranslationLibrary,
          $TranslationsTable,
          TranslationRow
        >,
      ),
      TranslationRow,
      PrefetchHooks Function()
    >;
typedef $$BooksTableCreateCompanionBuilder = BooksCompanion Function({
  required String translationId,
  required String bookId,
  required String name,
  required int bookOrder,
  required String usfm,
  Value<int> rowid,
});
typedef $$BooksTableUpdateCompanionBuilder = BooksCompanion Function({
  Value<String> translationId,
  Value<String> bookId,
  Value<String> name,
  Value<int> bookOrder,
  Value<String> usfm,
  Value<int> rowid,
});

class $$BooksTableFilterComposer
    extends Composer<_$TranslationLibrary, $BooksTable> {
  $$BooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get translationId => $composableBuilder(
    column: $table.translationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bookOrder => $composableBuilder(
    column: $table.bookOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get usfm => $composableBuilder(
    column: $table.usfm,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BooksTableOrderingComposer
    extends Composer<_$TranslationLibrary, $BooksTable> {
  $$BooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get translationId => $composableBuilder(
    column: $table.translationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bookOrder => $composableBuilder(
    column: $table.bookOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get usfm => $composableBuilder(
    column: $table.usfm,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BooksTableAnnotationComposer
    extends Composer<_$TranslationLibrary, $BooksTable> {
  $$BooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get translationId => $composableBuilder(
    column: $table.translationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get bookOrder =>
      $composableBuilder(column: $table.bookOrder, builder: (column) => column);

  GeneratedColumn<String> get usfm =>
      $composableBuilder(column: $table.usfm, builder: (column) => column);
}

class $$BooksTableTableManager
    extends
        RootTableManager<
          _$TranslationLibrary,
          $BooksTable,
          BookRow,
          $$BooksTableFilterComposer,
          $$BooksTableOrderingComposer,
          $$BooksTableAnnotationComposer,
          $$BooksTableCreateCompanionBuilder,
          $$BooksTableUpdateCompanionBuilder,
          (BookRow, BaseReferences<_$TranslationLibrary, $BooksTable, BookRow>),
          BookRow,
          PrefetchHooks Function()
        > {
  $$BooksTableTableManager(_$TranslationLibrary db, $BooksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> translationId = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> bookOrder = const Value.absent(),
                Value<String> usfm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BooksCompanion(
                translationId: translationId,
                bookId: bookId,
                name: name,
                bookOrder: bookOrder,
                usfm: usfm,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String translationId,
                required String bookId,
                required String name,
                required int bookOrder,
                required String usfm,
                Value<int> rowid = const Value.absent(),
              }) => BooksCompanion.insert(
                translationId: translationId,
                bookId: bookId,
                name: name,
                bookOrder: bookOrder,
                usfm: usfm,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BooksTable, BookRow>(table),
                  BaseReferences<_$TranslationLibrary, $BooksTable, BookRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BooksTableProcessedTableManager =
    ProcessedTableManager<
      _$TranslationLibrary,
      $BooksTable,
      BookRow,
      $$BooksTableFilterComposer,
      $$BooksTableOrderingComposer,
      $$BooksTableAnnotationComposer,
      $$BooksTableCreateCompanionBuilder,
      $$BooksTableUpdateCompanionBuilder,
      (BookRow, BaseReferences<_$TranslationLibrary, $BooksTable, BookRow>),
      BookRow,
      PrefetchHooks Function()
    >;
typedef $$VersesTableCreateCompanionBuilder = VersesCompanion Function({
  required String translationId,
  required String bookId,
  required int chapter,
  required int verseStart,
  required int verseEnd,
  required String body,
  Value<String> heading,
  Value<int> rowid,
});
typedef $$VersesTableUpdateCompanionBuilder = VersesCompanion Function({
  Value<String> translationId,
  Value<String> bookId,
  Value<int> chapter,
  Value<int> verseStart,
  Value<int> verseEnd,
  Value<String> body,
  Value<String> heading,
  Value<int> rowid,
});

class $$VersesTableFilterComposer
    extends Composer<_$TranslationLibrary, $VersesTable> {
  $$VersesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get translationId => $composableBuilder(
    column: $table.translationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseStart => $composableBuilder(
    column: $table.verseStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseEnd => $composableBuilder(
    column: $table.verseEnd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get heading => $composableBuilder(
    column: $table.heading,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VersesTableOrderingComposer
    extends Composer<_$TranslationLibrary, $VersesTable> {
  $$VersesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get translationId => $composableBuilder(
    column: $table.translationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseStart => $composableBuilder(
    column: $table.verseStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseEnd => $composableBuilder(
    column: $table.verseEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get heading => $composableBuilder(
    column: $table.heading,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VersesTableAnnotationComposer
    extends Composer<_$TranslationLibrary, $VersesTable> {
  $$VersesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get translationId => $composableBuilder(
    column: $table.translationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<int> get chapter =>
      $composableBuilder(column: $table.chapter, builder: (column) => column);

  GeneratedColumn<int> get verseStart => $composableBuilder(
    column: $table.verseStart,
    builder: (column) => column,
  );

  GeneratedColumn<int> get verseEnd =>
      $composableBuilder(column: $table.verseEnd, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get heading =>
      $composableBuilder(column: $table.heading, builder: (column) => column);
}

class $$VersesTableTableManager
    extends
        RootTableManager<
          _$TranslationLibrary,
          $VersesTable,
          VerseRow,
          $$VersesTableFilterComposer,
          $$VersesTableOrderingComposer,
          $$VersesTableAnnotationComposer,
          $$VersesTableCreateCompanionBuilder,
          $$VersesTableUpdateCompanionBuilder,
          (
            VerseRow,
            BaseReferences<_$TranslationLibrary, $VersesTable, VerseRow>,
          ),
          VerseRow,
          PrefetchHooks Function()
        > {
  $$VersesTableTableManager(_$TranslationLibrary db, $VersesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VersesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VersesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VersesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> translationId = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<int> chapter = const Value.absent(),
                Value<int> verseStart = const Value.absent(),
                Value<int> verseEnd = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> heading = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VersesCompanion(
                translationId: translationId,
                bookId: bookId,
                chapter: chapter,
                verseStart: verseStart,
                verseEnd: verseEnd,
                body: body,
                heading: heading,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String translationId,
                required String bookId,
                required int chapter,
                required int verseStart,
                required int verseEnd,
                required String body,
                Value<String> heading = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VersesCompanion.insert(
                translationId: translationId,
                bookId: bookId,
                chapter: chapter,
                verseStart: verseStart,
                verseEnd: verseEnd,
                body: body,
                heading: heading,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VersesTable, VerseRow>(table),
                  BaseReferences<_$TranslationLibrary, $VersesTable, VerseRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VersesTableProcessedTableManager =
    ProcessedTableManager<
      _$TranslationLibrary,
      $VersesTable,
      VerseRow,
      $$VersesTableFilterComposer,
      $$VersesTableOrderingComposer,
      $$VersesTableAnnotationComposer,
      $$VersesTableCreateCompanionBuilder,
      $$VersesTableUpdateCompanionBuilder,
      (VerseRow, BaseReferences<_$TranslationLibrary, $VersesTable, VerseRow>),
      VerseRow,
      PrefetchHooks Function()
    >;

class $TranslationLibraryManager {
  final _$TranslationLibrary _db;
  $TranslationLibraryManager(this._db);
  $$TranslationsTableTableManager get translations =>
      $$TranslationsTableTableManager(_db, _db.translations);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db, _db.books);
  $$VersesTableTableManager get verses =>
      $$VersesTableTableManager(_db, _db.verses);
}
