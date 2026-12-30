import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/chat/domain/models/chat_model.dart';
import 'package:syriapharmacy/features/chat/domain/services/chat_service_interface.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/notification/domain/models/notification_model.dart';
import 'package:syriapharmacy/features/notification/domain/services/notification_service_interface.dart';

/// Two people, one telephone. Whoever signed in after somebody else read the notices, the talks with the shops and the requests of the first
/// one, for as long as the shop had not answered for the second, and without a connection for good.
void main() {
  test('the notices and the talks of a customer who left are gone', () {
    final notices =
        NotificationController(notificationServiceInterface: _NobodyIsAsked())
          ..notificationModel = NotificationItemModel(notification: []);
    final talks = ChatController(chatServiceInterface: _NobodyIsAsked())
      ..chatModel = ChatModel(chat: [])
      ..deliverymanChatModel = ChatModel(chat: [])
      ..searchChatModel = ChatModel(chat: []);
    var told = 0;
    notices.addListener(() => told++);
    talks.addListener(() => told++);

    notices.forget();
    talks.forget();

    expect(notices.notificationModel, isNull);
    expect(talks.chatModel, isNull);
    expect(talks.deliverymanChatModel, isNull);
    expect(talks.searchChatModel, isNull);
    expect(talks.messageModel, isNull);
    expect(told, 2, reason: 'a page that shows them is drawn again');
  });

  test('leaving the account empties each of them', () {
    final leaving = File(
            'lib/features/more/widgets/logout_confirm_bottom_sheet_widget.dart')
        .readAsStringSync();
    final forgets = leaving.substring(
        leaving.indexOf('void forgetTheCustomer('), leaving.indexOf('class '));

    for (final held in [
      'NotificationController',
      'ChatController',
      'SupportTicketController',
      'WalletController',
      'LoyaltyPointController',
      'CouponController',
      'CompareController',
    ]) {
      expect(forgets, contains('context.read<$held>().forget();'),
          reason: held);
    }
    expect(forgets, contains('RestockController>().emptyReStockData()'));
  });
}

class _NobodyIsAsked
    implements NotificationServiceInterface, ChatServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
