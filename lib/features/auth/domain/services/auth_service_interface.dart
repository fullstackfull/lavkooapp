abstract class AuthServiceInterface{

  Future<dynamic> socialLogin(Map<String, dynamic> body);

  Future<dynamic> registration(Map<String, dynamic> body, );

  Future<dynamic> login(String? userInput, String? password, String? type);

  Future<dynamic> logout();

  Future<dynamic> getGuestId();

  /// Tells the server where this phone's notices go. A sign-in does not wait for it: a phone without Google's services is answered after ten
  /// seconds or not at all. It throws nothing.
  Future<dynamic> updateDeviceToken();

  String getUserToken();

  String? getGuestIdToken();

  bool isGuestIdExist();

  bool isLoggedIn();

  Future<bool> clearSharedData();

  Future<bool> clearGuestId();

  String getUserEmail();

  String getUserPassword();

  Future<bool> clearUserEmailAndPassword();

  Future<void> saveUserToken(String token);

  Future<dynamic> setLanguageCode(String token);

  Future<dynamic> forgetPassword(String identity, String type);

  Future<dynamic> sendOtpToEmail(String email, String token);

  Future<dynamic> resendEmailOtp(String email, String token);

  Future<dynamic> verifyEmail(String email, String code, String token);

  Future<dynamic> sendOtpToPhone(String phone,  String token);

  Future<dynamic> resendPhoneOtp(String phone,  String token);

  Future<dynamic> verifyPhone(String phone,  String otp, String token);

  Future<dynamic> verifyOtp(String otp,  String identity);

  Future<void> saveUserEmailAndPassword(String userData);

  Future<dynamic> resetPassword(String otp,  String identity, String password, String confirmPassword);

  Future<dynamic> checkEmail(String checkMail);

  Future<dynamic> checkPhone(String checkPhone);

  Future<dynamic> firebaseAuthVerify({required String phoneNumber, required String session, required String otp, required bool isForgetPassword});

  Future<dynamic> registerWithOtp(String name, {String? email, required String phone, Map<String, String> marketingConsent});

  Future<dynamic> registerWithSocialMedia(String name, {required String email, String? phone, Map<String, String> marketingConsent});

  Future<dynamic> verifyToken(String email, String token);

  Future<dynamic> existingAccountCheck({required String email, required int userResponse, required String medium, String? temporaryToken});

  Future<dynamic>  verifyProfileInfo({required String userInput, required String token, required String type});

  Future<dynamic>  firebaseAuthTokenStore({required String userInput, required String token});

  Future<void> setAppleLoginEmail(String email);

  String getAppleLoginEmail();

  Future<void> forgetGuestCart(String? joinedCartId);

  String? getGuestCartId();


}
