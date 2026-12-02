import '../models/user_profile_model.dart';

abstract class ProfileRepository {
  Future<UserProfile> getProfile({String? userId});
  Future<void> saveProfile(UserProfile profile);
  Future<bool> verifyUser2Credentials(String name, String pin, {String? ownerUserId});
  Future<void> setupUser2(String name, String pin, {String? ownerUserId});
  Future<void> saveAvatar(String imagePath, {String userId = ''});
  Future<void> saveAvatarBase64(String base64Data, {required String userId});
}
