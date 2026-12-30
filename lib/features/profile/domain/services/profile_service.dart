import 'dart:io';

import 'package:syriapharmacy/features/profile/domain/copy_of_own_data.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/features/profile/domain/repositories/profile_repository_interface.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service_interface.dart';

class ProfileService implements ProfileServiceInterface {
  ProfileRepositoryInterface profileRepositoryInterface;

  ProfileService({required this.profileRepositoryInterface});

  @override
  CopyOfOwnData get ownData => profileRepositoryInterface.ownData;

  @override
  Future delete(int id) async {
    return await profileRepositoryInterface.delete(id);
  }

  @override
  Future getProfileInfo() async {
    return await profileRepositoryInterface.getProfileInfo();
  }

  @override
  Future updateProfile(
      ProfileModel userInfoModel, String pass, File? file, String token,
      {Map<String, String> marketingConsent = const <String, String>{}}) async {
    return await profileRepositoryInterface.updateProfile(
        userInfoModel, pass, file, token,
        marketingConsent: marketingConsent);
  }
}
