import '../../core/constants/app_users.dart';
import '../../domain/models/namaz_model.dart';
import '../../domain/repositories/namaz_repository.dart';
import 'local_json_storage.dart';

class LocalNamazRepository implements NamazRepository {
  static const String _filename = 'namaz.json';
  Map<String, NamazRecord>? _cachedRecords;

  Future<Map<String, NamazRecord>> _ensureLoaded() async {
    if (_cachedRecords != null) return _cachedRecords!;

    final data = await LocalJsonStorage.readJson(_filename);
    _cachedRecords = {};
    if (data is List) {
      for (final item in data) {
        final record = NamazRecord.fromJson(Map<String, dynamic>.from(item as Map));
        _cachedRecords!['${record.ownerUserId}_${record.date}'] = record;
      }
    }
    return _cachedRecords!;
  }

  Future<void> _persist() async {
    if (_cachedRecords == null) return;
    final list = _cachedRecords!.values.map((r) => r.toJson()).toList();
    await LocalJsonStorage.writeJson(_filename, list);
  }

  @override
  Future<NamazRecord> getRecordForDate(String date, {String? ownerUserId}) async {
    final records = await _ensureLoaded();
    final user = ownerUserId ?? AppUsers.savairaUid;
    final key = '${user}_$date';

    if (!records.containsKey(key)) {
      records[key] = NamazRecord.defaultForDate(date, ownerUserId: user);
      await _persist();
    }
    return records[key]!;
  }

  @override
  Future<void> saveRecord(NamazRecord record) async {
    final records = await _ensureLoaded();
    final key = '${record.ownerUserId}_${record.date}';
    final now = DateTime.now();
    final current = records[key];

    records[key] = record.copyWith(
      updatedAt: now,
      updatedBy: record.ownerUserId,
      version: current != null ? current.version + 1 : 1,
    );
    await _persist();
  }

  @override
  Future<void> updatePrayerStatus(
    String date,
    String prayerKey,
    String status, {
    String? ownerUserId,
  }) async {
    final record = await getRecordForDate(date, ownerUserId: ownerUserId);
    NamazRecord updated;

    switch (prayerKey.toLowerCase()) {
      case 'fajr':
        updated = record.copyWith(fajr: record.fajr.copyWith(status: status));
        break;
      case 'zuhar':
      case 'dhuhr':
        updated = record.copyWith(zuhar: record.zuhar.copyWith(status: status));
        break;
      case 'asar':
      case 'asr':
        updated = record.copyWith(asar: record.asar.copyWith(status: status));
        break;
      case 'maghrib':
        updated = record.copyWith(maghrib: record.maghrib.copyWith(status: status));
        break;
      case 'isha':
        updated = record.copyWith(isha: record.isha.copyWith(status: status));
        break;
      default:
        return;
    }
    await saveRecord(updated);
  }

  @override
  Future<void> updatePrayerTime(
    String date,
    String prayerKey,
    String newTime, {
    String? ownerUserId,
  }) async {
    final record = await getRecordForDate(date, ownerUserId: ownerUserId);
    NamazRecord updated;

    switch (prayerKey.toLowerCase()) {
      case 'fajr':
        updated = record.copyWith(fajr: record.fajr.copyWith(time: newTime));
        break;
      case 'zuhar':
      case 'dhuhr':
        updated = record.copyWith(zuhar: record.zuhar.copyWith(time: newTime));
        break;
      case 'asar':
      case 'asr':
        updated = record.copyWith(asar: record.asar.copyWith(time: newTime));
        break;
      case 'maghrib':
        updated = record.copyWith(maghrib: record.maghrib.copyWith(time: newTime));
        break;
      case 'isha':
        updated = record.copyWith(isha: record.isha.copyWith(time: newTime));
        break;
      default:
        return;
    }
    await saveRecord(updated);
  }
}
