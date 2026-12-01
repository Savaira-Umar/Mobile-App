import '../models/namaz_model.dart';

abstract class NamazRepository {
  Future<NamazRecord> getRecordForDate(String date, {String? ownerUserId});
  Future<void> saveRecord(NamazRecord record);
  Future<void> updatePrayerStatus(String date, String prayerKey, String status, {String? ownerUserId});
  Future<void> updatePrayerTime(String date, String prayerKey, String newTime, {String? ownerUserId});
}
