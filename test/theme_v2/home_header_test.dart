import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service_interface.dart';
import 'package:syriapharmacy/features/home/widgets/lavkoo_home_header.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';

import 'worn.dart';

class _Addresses extends Fake implements AddressServiceInterface {}

void main() {
  for (final String language in <String>['ar', 'en']) {
    testWidgets(
        'the logo and the search field begin on the same line in $language',
        (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ChangeNotifierProvider<AddressController>(
        create: (_) => AddressController(addressServiceInterface: _Addresses()),
        child: wearing(
            lookOf(),
            CustomScrollView(slivers: <Widget>[
              LavkooHomeHeader(look: lookOf()),
            ]),
            language: language),
      ));
      await tester.pump(const Duration(seconds: 1));

      final Rect logo = tester.getRect(find.byType(LavkooBrand).first);
      final Rect search = tester.getRect(find
          .ancestor(
              of: find.byIcon(Icons.search_rounded),
              matching: find.byType(Material))
          .first);
      language == 'ar'
          ? expect(logo.right, search.right)
          : expect(logo.left, search.left);
    });
  }
}
