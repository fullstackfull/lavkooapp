import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The row that says "delete account" opened the first page the shop had written, whatever that page was, and after an account was
/// deleted from the profile the name, the basket and the addresses of its customer were still held by the app.
void main() {
  String read(String path) => File('lib/features/$path').readAsStringSync();

  test('the row of the account page asks to delete the account', () {
    final page = read('more/screens/more_screen_view.dart');
    final row = page.substring(page.indexOf("'delete_account'"));

    expect(row.substring(0, row.indexOf('isDanger')),
        contains('DeleteAccountBottomSheet('));
  });

  test('a page the shop added stands under its own name', () {
    expect(read('more/screens/more_screen_view.dart'),
        contains('title: page.title'));
  });

  test('what was held of the customer goes with the account', () {
    for (final left in [
      'profile/widgets/delete_account_bottom_sheet_widget.dart',
      'more/widgets/logout_confirm_bottom_sheet_widget.dart'
    ]) {
      expect(read(left), contains('forgetTheCustomer(context)'), reason: left);
    }
  });
}
