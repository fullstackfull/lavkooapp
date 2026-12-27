import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

/// The shop holds a sign-in back for one thing only, and the app has the code sent there: a code sent elsewhere is asked for at every sign-in.
void main() {
  test('a customer is asked to confirm what the shop waits for', () {
    String? asked(int phone, int email, bool isPhone, bool isMail) =>
        CustomerVerification(status: 1, phone: phone, email: email)
            .askedAtSignIn(isPhoneVerified: isPhone, isMailVerified: isMail);

    expect(asked(1, 1, false, false), 'phone');
    expect(asked(1, 1, false, true), 'phone');
    expect(asked(1, 0, false, false), 'phone');
    expect(asked(1, 1, true, false), null);
    expect(asked(0, 1, false, false), 'email');
    expect(asked(0, 1, true, false), 'email');
    expect(asked(0, 1, false, true), null);
    expect(asked(0, 0, false, false), null);
  });
}
