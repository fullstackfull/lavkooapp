class RegisterModel {
  String? email;
  String? password;
  String? fName;
  String? lName;
  String? phone;
  String? socialId;
  String? loginMedium;
  String? referCode;

  /// The marketing choice this registration carries, already keyed by the FIELD NAMES THE SERVER NAMED (A2-13).
  ///
  /// Empty for every shop that asks nothing, which is every shop today, and an empty map adds no field to the request -- so the
  /// registration this app sends is byte for byte the one it sends now. The names are the server's because the endpoint that files the
  /// answer reads `marketing_consent_<channel>`: a name this app invented would be a box the customer answered and nobody read.
  Map<String, String> marketingConsent = const <String, String>{};

  RegisterModel(
      {this.email,
      this.password,
      this.fName,
      this.lName,
      this.socialId,
      this.loginMedium,
      this.referCode,
      this.marketingConsent = const <String, String>{}});

  RegisterModel.fromJson(Map<String, dynamic> json) {
    email = json['email'];
    password = json['password'];
    fName = json['f_name'];
    lName = json['l_name'];
    phone = json['phone'];
    socialId = json['social_id'];
    loginMedium = json['login_medium'];
    referCode = json['referral_code'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['email'] = email;
    data['password'] = password;
    data['f_name'] = fName;
    data['l_name'] = lName;
    data['phone'] = phone;
    data['social_id'] = socialId;
    data['login_medium'] = loginMedium;
    data['referral_code'] = referCode;
    data.addAll(marketingConsent);
    return data;
  }
}
