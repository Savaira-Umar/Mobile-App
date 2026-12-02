import '../../core/constants/app_users.dart';
import '../../domain/models/night_review_model.dart';
import '../../domain/repositories/night_review_repository.dart';
import 'local_json_storage.dart';

class LocalNightReviewRepository implements NightReviewRepository {
  static const String _filename = 'reviews.json';
  Map<String, NightReview>? _cachedReviews;

  Future<Map<String, NightReview>> _ensureLoaded() async {
    if (_cachedReviews != null) return _cachedReviews!;

    final data = await LocalJsonStorage.readJson(_filename);
    _cachedReviews = {};
    if (data is List) {
      for (final item in data) {
        final review = NightReview.fromJson(Map<String, dynamic>.from(item as Map));
        _cachedReviews!['${review.ownerUserId}_${review.date}'] = review;
      }
    }
    return _cachedReviews!;
  }

  Future<void> _persist() async {
    if (_cachedReviews == null) return;
    final list = _cachedReviews!.values.map((r) => r.toJson()).toList();
    await LocalJsonStorage.writeJson(_filename, list);
  }

  @override
  Future<NightReview?> getReviewForDate(String date, {String? ownerUserId}) async {
    final reviews = await _ensureLoaded();
    final user = ownerUserId ?? AppUsers.savairaUid;
    return reviews['${user}_$date'];
  }

  @override
  Future<void> saveReview(NightReview review) async {
    final reviews = await _ensureLoaded();
    final key = '${review.ownerUserId}_${review.date}';
    final now = DateTime.now();
    final current = reviews[key];

    reviews[key] = review.copyWith(
      updatedAt: now,
      version: current != null ? current.version + 1 : 1,
    );
    await _persist();
  }
}
