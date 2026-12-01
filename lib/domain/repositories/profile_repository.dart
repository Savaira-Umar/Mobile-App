import '../models/user_profile_model.dart';

abstract class ProfileRepository {
  Future<UserProfile> getProfile({String? userId});
  Future<void> saveProfile(UserProfile profile);
  Future<bool> verifyUser2Credentials(String name, String pin);
  Future<void> setupUser2(String name, String pin);
  Future<void> saveAvatar(String imagePath, {String userId = 'savaira'});
}
