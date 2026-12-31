import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/domain/services/support_ticket_service_interface.dart';
import 'package:syriapharmacy/features/support/widgets/support_ticket_widget.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;

import '../app_screen_harness.dart';

class _Shop extends Fake implements SupportTicketServiceInterface {
  final List<String> deleted = <String>[];

  @override
  Future<dynamic> getList({int? offset = 1}) async => _answer([
        {
          'id': 4,
          'subject': 'Where is it?',
          'status': 'open',
          'priority': 'low'
        },
        {'id': 5, 'subject': 'Thank you', 'status': 'close', 'priority': 'low'},
      ]);

  @override
  Future<dynamic> deleteSupportTicket(String ticketID) async {
    deleted.add(ticketID);
    return _answer({'message': 'ok'});
  }

  static ApiResponseModel _answer(Object data) =>
      ApiResponseModel.withSuccess(Response<dynamic>(
          requestOptions: RequestOptions(), statusCode: 200, data: data));
}

void main() {
  testWidgets('a request goes once the customer has said so twice',
      (tester) async {
    final shop = _Shop();
    final support =
        SupportTicketController(supportTicketServiceInterface: shop);
    await support.getSupportTicketList();

    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: support,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        localizationsDelegates: appLocalizations,
        theme: ThemeData(),
        home: Scaffold(
          body: Consumer<SupportTicketController>(
            builder: (_, support, __) => ListView(children: [
              for (final one in support.supportTicketList!)
                one.status == 'close'
                    ? ClosedRequest(one)
                    : SupportTicketWidget(supportTicketModel: one),
            ]),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Slidable), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.delete_outline_rounded).last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(shop.deleted, isEmpty);
    expect(find.text(words('en', 'delete_request_title')), findsOneWidget);

    await tester.tap(find.text(words('en', 'delete')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(shop.deleted, ['5']);
    expect(find.text('Thank you'), findsNothing);
    expect(find.text('Where is it?'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });
}
