import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service_interface.dart';
import 'package:syriapharmacy/features/address/widgets/delivery_postcode_widget.dart';

/// A shop that delivers to some postcodes only refuses an address without one, and the page had no place to give it.
void main() {
  testWidgets('one of the postcodes of the shop is chosen, and none is refused',
      (tester) async {
    final addresses = AddressController(addressServiceInterface: _Addresses());
    await addresses.getRestrictedDeliveryZipList();
    final postcode = TextEditingController();
    final form = GlobalKey<FormState>();

    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: addresses,
        child: MaterialApp(
            home: Scaffold(
                body: Form(
                    key: form,
                    child: DeliveryPostcodeWidget(postcode: postcode))))));

    expect(form.currentState!.validate(), isFalse);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('31952').last);
    await tester.pumpAndSettle();

    expect(postcode.text, '31952');
    expect(form.currentState!.validate(), isTrue);
  });

  test('the page of an address asks for it where the shop restricts them', () {
    final page =
        File('lib/features/address/screens/add_new_address_screen.dart')
            .readAsStringSync();

    expect(page, contains('if (_hasFixedPostcodes) ...['));
    expect(page, contains('postcode: _zipCodeController'));
  });
}

class _Addresses extends Fake implements AddressServiceInterface {
  @override
  Future<ApiResponseModel> getDeliveryRestrictedZipList() async =>
      ApiResponseModel.withSuccess(Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: jsonDecode(
              '[{"id":1,"zipcode":"31952"},{"id":2,"zipcode":"13972"}]')));
}
