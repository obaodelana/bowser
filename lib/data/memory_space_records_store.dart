import '../models/space_records.dart';

/// The in-memory [SpaceRecordsStore] for previews and tests: nothing
/// survives a reload.
final class MemorySpaceRecordsStore implements SpaceRecordsStore {
  final _records = <String, SpaceRecords>{};

  @override
  Future<Map<String, SpaceRecords>> load() async => Map.of(_records);

  @override
  Future<void> save(String spaceId, SpaceRecords records) async {
    _records[spaceId] = records;
  }

  @override
  Future<void> delete(String spaceId) async {
    _records.remove(spaceId);
  }

  @override
  Future<void> close() async {}
}
