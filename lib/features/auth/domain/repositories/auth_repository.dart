import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:syriapharmacy/data/datasource/local/session_secrets.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/recently_viewed.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/privacy/whose_answers.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/services/meta_tracking_service.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthRepository implements AuthRepoInterface {
  final DioClient? dioClient;
  final SharedPreferences? sharedPreferences;
  AuthRepository({required this.dioClient, required this.sharedPreferences});

  SessionSecrets get _secrets => SessionSecrets.of(sharedPreferences!);

  /// The guest the shop is making of this installation, while it is making it.
  Future<ApiResponseModel>? _guestBeingMade;

  @override
  Future<ApiResponseModel> socialLogin(Map<String, dynamic> socialLogin) async {
    try {
      Response response =
          await dioClient!.post(AppConstants.socialLoginUri, data: socialLogin);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> registration(Map<String, dynamic> register) async {
    try {
      Response response =
          await dioClient!.post(AppConstants.registrationUri, data: register);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> login(
      String? userInput, String? password, String? type) async {
    try {
      Response response = await dioClient!.post(
        AppConstants.loginUri,
        data: {"email_or_phone": userInput, "password": password, "type": type},
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyProfileInfo(
      String userInput, String token, String type) async {
    try {
      Response response = await dioClient!.post(AppConstants.verifyProfileInfo,
          data: {"email_or_phone": userInput, "token": token, "type": type});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> firebaseAuthTokenStore(
      String userInput, String token) async {
    try {
      Response response = await dioClient!.post(
          AppConstants.firebaseAuthTokenStore,
          data: {"identity": userInput, "token": token});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> logout() async {
    try {
      Response response = await dioClient!.get(AppConstants.logOut);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> updateDeviceToken() async {
    try {
      String? deviceToken = await _getDeviceToken();
      // Not awaited, exactly as the two subscribe calls this replaces were not: the token must reach the server whether or not Firebase
      // answers about a topic. Nothing in the subscriber throws out of it.
      unawaited(StorefrontTopicSubscriber.forDevice(sharedPreferences!).apply());
      Response response = await dioClient!.post(
        AppConstants.tokenUri,
        data: {
          "_method": "put",
          'guest_id': Provider.of<AuthController>(Get.context!, listen: false)
              .getGuestToken(),
          "cm_firebase_token": deviceToken
        },
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  Future<String?> _getDeviceToken() async {
    String? deviceToken;
    if (Platform.isIOS) {
      deviceToken = await FirebaseMessaging.instance.getToken();
    } else {
      deviceToken = await FirebaseMessaging.instance.getToken();
    }
    return deviceToken;
  }

  @override
  Future<void> saveUserToken(String token) async {
    // Before the first request with the pass, so that nobody else's yes goes with it.
    final Future<bool>? isToBeFoundOut =
        sharedPreferences == null ? null : WhoseAnswers(sharedPreferences!).signIn();
    dioClient!.updateHeader(token, null);
    await _secrets.write(AppConstants.userLoginToken, token);
    final bool asksWhoItIs = await isToBeFoundOut ?? false;
    // What is new to this customer is not what was new to the visitor before.
    final page = Get.context;
    if (page == null || !page.mounted) return;
    unawaited(Provider.of<NotificationController?>(page, listen: false)
        ?.getNotificationList(1));
    if (asksWhoItIs) {
      unawaited(Provider.of<ProfileController?>(page, listen: false)
          ?.getUserInfo());
    }
  }

  @override
  Future<ApiResponseModel> setLanguageCode(String languageCode) async {
    try {
      final response = await dioClient!.post(AppConstants.setCurrentLanguage,
          data: {
            'current_language': languageCode,
            // The route sits behind apiGuestCheck; pre-login switches carry no token.
            'guest_id': getGuestIdToken(),
            '_method': 'put',
          });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  String getUserToken() {
    return _secrets.read(AppConstants.userLoginToken) ?? "";
  }

  @override
  String? getGuestIdToken() {
    return sharedPreferences!.getString(AppConstants.guestId) ?? "1";
  }

  @override
  bool isGuestIdExist() {
    return sharedPreferences!.containsKey(AppConstants.guestId);
  }

  @override
  Future<bool> clearGuestId() async {
    sharedPreferences!.remove(AppConstants.guestId);
    _forgetTheSecretOfAForgottenGuest();
    return true;
  }

  /// A guest whose cart has joined an account has nothing left in the shop to come back for. The shop may say so after somebody signed out,
  /// when the cart kept here is that of the next guest.
  @override
  Future<void> forgetGuestCart(String? joinedCartId) async {
    if (joinedCartId != getGuestCartId()) {
      return;
    }

    await sharedPreferences!.remove(AppConstants.guestCartId);
    _forgetTheSecretOfAForgottenGuest();
  }

  /// A guest goes by two names, the id its requests carry and the cart a sign-in takes over. The first is let go of as soon as somebody
  /// signs in and the second when the cart has moved, and the shop asks for the secret at both: it goes with the last of them.
  void _forgetTheSecretOfAForgottenGuest() {
    if (dioClient?.guestId != null) {
      return;
    }

    unawaited(_secrets.remove(AppConstants.guestSecret));
    dioClient?.updateHeader(null, null);
  }

  @override
  bool isLoggedIn() {
    return _secrets.has(AppConstants.userLoginToken);
  }

  @override
  Future<bool> clearSharedData() async {
    // Before the headers are written without the pass, so that the yes of who leaves does not go on with whoever is here next.
    final Future<void>? isLeaving = sharedPreferences != null && isLoggedIn()
        ? WhoseAnswers(sharedPreferences!).signOut()
        : null;
    dioClient?.clearToken();
    unawaited(_secrets.remove(AppConstants.userLoginToken));
    sharedPreferences?.remove(AppConstants.guestId);
    _forgetTheSecretOfAForgottenGuest();
    await RecentlyViewed.forget();
    // Signing out takes the device off the market's marketing topics: whoever signs in next is not on the audience of the storefront the
    // person who left was shopping in. A build with storefronts off leaves nothing, as it always did.
    if (sharedPreferences != null) {
      await isLeaving;
      unawaited(MetaTrackingService().follow());
      await StorefrontTopicSubscriber.forDevice(sharedPreferences!)
          .leaveEverything();
    }
    return true;
  }

  @override
  Future<ApiResponseModel> sendOtpToEmail(
      String email, String temporaryToken) async {
    try {
      Response response = await dioClient!.post(AppConstants.sendOtpToEmail,
          data: {"email": email, "temporary_token": temporaryToken});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> resendEmailOtp(
      String email, String temporaryToken) async {
    try {
      Response response = await dioClient!.post(AppConstants.resendEmailOtpUri,
          data: {"email": email, "temporary_token": temporaryToken});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyEmail(
      String email, String token, String tempToken) async {
    try {
      Response response =
          await dioClient!.post(AppConstants.verifyEmailUri, data: {
        "email": email,
        "token": token,
      });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> sendOtpToPhone(
      String phone, String temporaryToken) async {
    try {
      Response response = await dioClient!.post(AppConstants.sendOtpToPhone,
          data: {"phone": phone, "temporary_token": temporaryToken});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> resendPhoneOtp(
      String phone, String temporaryToken) async {
    try {
      Response response = await dioClient!.post(AppConstants.resendPhoneOtpUri,
          data: {"phone": phone, "temporary_token": temporaryToken});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyPhone(
      String phone, String token, String otp) async {
    try {
      Response response = await dioClient!.post(AppConstants.verifyPhoneUri,
          data: {"phone": phone.trim(), "token": otp});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyOtp(String identity, String otp) async {
    try {
      Response response = await dioClient!.post(AppConstants.verifyOtpUri,
          data: {"phone": identity, "token": otp});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> resetPassword(String identity, String otp,
      String password, String confirmPassword) async {
    try {
      Response response =
          await dioClient!.post(AppConstants.resetPasswordUri, data: {
        "_method": "put",
        "identity": identity.trim(),
        "otp": otp,
        "password": password,
        "confirm_password": confirmPassword
      });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> firebaseAuthVerify(
      {required String phoneNumber,
      required String session,
      required String otp,
      required bool isForgetPassword}) async {
    try {
      Response response = await dioClient!.post(
        AppConstants.firebaseAuthVerify,
        data: {
          'sessionInfo': session,
          'phoneNumber': phoneNumber,
          'code': otp,
          'is_reset_token': isForgetPassword ? 1 : 0,
        },
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> registerWithOtp(String name,
      {String? email,
      required String phone,
      Map<String, String> marketingConsent = const <String, String>{}}) async {
    try {
      Response response = await dioClient!.post(
        AppConstants.registerWithOtp,
        data: {
          "name": name,
          "email": email,
          "phone": phone,
          ...marketingConsent,
        },
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> registerWithSocialMedia(String name,
      {required String email,
      String? phone,
      Map<String, String> marketingConsent = const <String, String>{}}) async {
    try {
      Response response = await dioClient!.post(
        AppConstants.registerWithSocialMedia,
        data: {
          "name": name,
          "email": email,
          "phone": phone,
          ...marketingConsent,
        },
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> existingAccountCheck(
      {required String email,
      required int userResponse,
      required String medium,
      String? temporaryToken}) async {
    try {
      Response response = await dioClient!.post(
        AppConstants.existingAccountCheck,
        data: {
          "email": email,
          "user_response": userResponse,
          "medium": medium,
          if (temporaryToken != null) "temporary_token": temporaryToken,
        },
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<void> saveUserEmailAndPassword(String userData) async {
    try {
      await sharedPreferences!.setString(AppConstants.userLogData, userData);
    } catch (e) {
      rethrow;
    }
  }

  @override
  String getUserEmail() {
    return sharedPreferences!.getString(AppConstants.userLogData) ?? "";
  }

  @override
  Future<bool> clearUserEmailAndPassword() async {
    await sharedPreferences!.remove(AppConstants.userLogData);
    await sharedPreferences!.remove(AppConstants.userPassword);
    return await sharedPreferences!.remove(AppConstants.userEmail);
  }

  @override
  Future<ApiResponseModel> forgetPassword(String identity, String type) async {
    try {
      Response response = await dioClient!.post(AppConstants.forgetPasswordUri,
          data: {"email_or_phone": identity, "type": type});

      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyToken(String email, String token) async {
    try {
      Response response = await dioClient!.post(AppConstants.verifyTokenUri,
          data: {"email_or_phone": email, "reset_token": token});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  /// Whoever asks while the shop is still answering is given the same answer: of two guests made at once the app could remember only one,
  /// and the other might already hold a cart.
  @override
  Future<ApiResponseModel> getGuestId() => _guestBeingMade ??=
      _becomeAGuest().whenComplete(() => _guestBeingMade = null);

  /// The phone may still hold who this is: a guest whose secret it has not given yet stays that guest, whose basket nobody else can reach,
  /// and a customer whose pass it has not given yet is waited for once more. A guest whose secret will not come any more is served nowhere:
  /// they become a new one.
  Future<ApiResponseModel?> _isSomebodyStill() async {
    final String? guest = dioClient?.guestId;
    final bool isAGuestStill =
        guest != null && _secrets.isAwaited(AppConstants.guestSecret);
    if (!isAGuestStill && !_secrets.isAwaited(AppConstants.userLoginToken)) {
      return null;
    }
    await _secrets.theRest();
    final bool isThatGuest =
        isAGuestStill && !_secrets.isGivenUp(AppConstants.guestSecret);
    if (!isThatGuest && !isLoggedIn()) return null;

    return ApiResponseModel.withSuccess(Response<dynamic>(
        requestOptions: RequestOptions(path: AppConstants.getGuestIdUri),
        statusCode: 200,
        data: <String, String?>{'guest_id': guest}));
  }

  Future<ApiResponseModel> _becomeAGuest() async {
    final ApiResponseModel? still = await _isSomebodyStill();
    if (still != null) return still;
    try {
      final response = await dioClient!.get(AppConstants.getGuestIdUri);
      await _rememberTheGuest(
        guestId: response.data['guest_id'].toString(),
        secret: response.data['guest_secret']?.toString(),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  /// The id, the cart's name and the secret change in one step, before anything is waited for: a request that left in between would name
  /// one guest and prove another. A server that gives no secret leaves none behind, the last guest's included.
  Future<void> _rememberTheGuest({required String guestId, String? secret}) {
    final List<Future<void>> kept = <Future<void>>[
      sharedPreferences!.setString(AppConstants.guestId, guestId),
      sharedPreferences!.setString(AppConstants.guestCartId, guestId),
      secret == null
          ? _secrets.remove(AppConstants.guestSecret)
          : _secrets.write(AppConstants.guestSecret, secret),
    ];
    dioClient!.updateHeader(null, null);

    return Future.wait(kept);
  }

  @override
  Future<ApiResponseModel> checkEmail(String email) async {
    try {
      Response response = await dioClient!
          .post(AppConstants.checkEmailUri, data: {"email": email});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> checkPhone(String phone) async {
    try {
      Response response = await dioClient!.post(
          AppConstants.baseUrl + AppConstants.checkPhoneUri + phone,
          data: {"phone": phone});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<void> setAppleLoginEmail(String email) async {
    try {
      await sharedPreferences!.setString(AppConstants.appleLoginEmail, email);
    } catch (e) {
      rethrow;
    }
  }

  @override
  String getAppleLoginEmail() {
    return sharedPreferences!.getString(AppConstants.appleLoginEmail) ?? "";
  }

  @override
  String? getGuestCartId() {
    return sharedPreferences!.getString(AppConstants.guestCartId) ?? "-1";
  }

  @override
  Future getList({int? offset}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future add(value) {
    // TODO: implement add
    throw UnimplementedError();
  }

  @override
  Future delete(int id) {
    // TODO: implement delete
    throw UnimplementedError();
  }

  @override
  Future get(String id) {
    // TODO: implement get
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }
}
