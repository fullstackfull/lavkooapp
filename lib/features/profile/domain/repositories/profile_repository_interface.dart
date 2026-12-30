import 'dart:io';

import 'package:syriapharmacy/features/profile/domain/copy_of_own_data.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/interface/repo_interface.dart';

abstract class ProfileRepositoryInterface implements RepositoryInterface {
  Future<dynamic> getProfileInfo();
  CopyOfOwnData get ownData;
  Future<dynamic> updateProfile(
      ProfileModel userInfoModel, String pass, File? file, String token,
      {Map<String, String> marketingConsent = const <String, String>{}});
}
