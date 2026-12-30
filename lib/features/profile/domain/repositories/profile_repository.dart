import 'dart:io';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/data/datasource/remote/upload.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/profile/domain/copy_of_own_data.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/features/profile/domain/repositories/profile_repository_interface.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class ProfileRepository implements ProfileRepositoryInterface {
  final DioClient? dioClient;
  final SharedPreferences? sharedPreferences;
  ProfileRepository({required this.dioClient, required this.sharedPreferences});

  @override
  CopyOfOwnData get ownData => CopyOfOwnData(dioClient!);

  @override
  Future<ApiResponseModel> getProfileInfo() async {
    try {
      final response = await dioClient!.get(AppConstants.customerUri);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> delete(int customerId) async {
    try {
      final response = await dioClient!
          .get('${AppConstants.deleteCustomerAccount}/$customerId');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<http.StreamedResponse> updateProfile(
      ProfileModel userInfoModel, String pass, File? file, String token,
      {Map<String, String> marketingConsent = const <String, String>{}}) async {
    http.MultipartRequest request = http.MultipartRequest('POST',
        Uri.parse('${AppConstants.baseUrl}${AppConstants.updateProfileUri}'));
    request.headers.addAll(<String, String>{'Authorization': 'Bearer $token'});
    request.headers
        .addAll(dioClient?.uploadHeaders ?? const <String, String>{});
    if (file != null) {
      request.files.add(http.MultipartFile(
          'image', file.readAsBytes().asStream(), file.lengthSync(),
          filename: file.path.split('/').last));
    }
    Map<String, String> fields = {};
    if (pass.isEmpty) {
      fields.addAll(<String, String>{
        '_method': 'put',
        'f_name': userInfoModel.fName!,
        'l_name': userInfoModel.lName!,
        'phone': userInfoModel.phone!,
        'email': userInfoModel.email!
      });
    } else {
      fields.addAll(<String, String>{
        '_method': 'put',
        'f_name': userInfoModel.fName!,
        'l_name': userInfoModel.lName!,
        'phone': userInfoModel.phone!,
        'password': pass,
        'email': userInfoModel.email!
      });
    }
    // The marketing choice of the account page, keyed by the FIELD NAMES THE SERVER NAMED (A2-13). Empty for every shop that asks
    // nothing, which is every shop today, so this request is byte for byte the one it is now. `0` for an unticked channel rather than
    // an absent field, because on this screen unticking is a WITHDRAWAL the customer has just decided and silence is not.
    fields.addAll(marketingConsent);
    request.fields.addAll(fields);
    http.StreamedResponse response = await Upload.send(request);
    return response;
  }

  @override
  Future add(value) {
    // TODO: implement add
    throw UnimplementedError();
  }

  @override
  Future get(String id) {
    // TODO: implement get
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset = 1}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }
}
