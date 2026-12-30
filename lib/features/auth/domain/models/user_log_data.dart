/// Who signs in on this phone, for "remember me". Never the password.
class UserLogData {
  String? countryCode;
  String? phoneNumber;
  String? email;

  UserLogData({this.countryCode, this.phoneNumber, this.email});

  UserLogData.fromJson(Map<String, dynamic> json) {
    countryCode = json['country_code'];
    phoneNumber = json['phone_number'];
    email = json['email'];
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'country_code': countryCode,
        'phone_number': phoneNumber,
        'email': email,
      };
}
