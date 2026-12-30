import 'dart:io';

import 'package:syriapharmacy/features/profile/domain/copy_of_own_data.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';

abstract class ProfileServiceInterface {
  Future<dynamic> getProfileInfo();
  CopyOfOwnData get ownData;
  Future<dynamic> delete(int id);
  Future<dynamic> updateProfile(
      ProfileModel userInfoModel, String pass, File? file, String token,
      {Map<String, String> marketingConsent = const <String, String>{}});
}
