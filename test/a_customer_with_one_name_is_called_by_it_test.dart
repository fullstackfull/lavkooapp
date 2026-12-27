import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';

/// A customer who signed in with a code gave one name.
void main() {
  test('a name that is not there is not written', () {
    expect(ProfileModel.fromJson({'f_name': 'Sami', 'l_name': null}).fullName,
        'Sami');
    expect(
        ProfileModel.fromJson({'f_name': 'Nora', 'l_name': 'Tajribi'}).fullName,
        'Nora Tajribi');
  });
}
