import '../models/night_review_model.dart';

abstract class NightReviewRepository {
  Future<NightReview?> getReviewForDate(String date, {String? ownerUserId});
  Future<void> saveReview(NightReview review);
}
