import 'package:flutter/material.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/notification/domain/models/notification_model.dart';
import 'package:syriapharmacy/features/notification/domain/services/notification_service_interface.dart';
import 'package:syriapharmacy/helper/api_checker.dart';

class NotificationController extends ChangeNotifier {
  final NotificationServiceInterface notificationServiceInterface;

  NotificationController({required this.notificationServiceInterface});

  NotificationItemModel? notificationModel;

  /// Whether the shop did not give them when they were asked for last.
  bool _areMissing = false;
  bool get areMissing => _areMissing;

  /// Reads a page of what the shop wrote. False where it did not come.
  Future<bool> getNotificationList(int offset) async {
    if (offset == 1 && _areMissing) {
      _areMissing = false;
      notifyListeners();
    }

    ApiResponseModel apiResponse =
        await notificationServiceInterface.getList(offset: offset);

    final bool hasCome = apiResponse.response?.statusCode == 200;
    if (hasCome) {
      _showPage(
          offset, NotificationItemModel.fromJson(apiResponse.response?.data));
    } else {
      _areMissing = notificationModel == null;
      ApiChecker.checkApi(apiResponse, isQuiet: true);
    }
    notifyListeners();
    return hasCome;
  }

  /// The notices of a customer who left are nobody else's to read.
  void forget() {
    notificationModel = null;
    _areMissing = false;
    notifyListeners();
  }

  void _showPage(int offset, NotificationItemModel page) {
    if (offset == 1) {
      notificationModel = page;
    } else {
      notificationModel
        ?..notification?.addAll(page.notification!)
        ..offset = page.offset
        ..totalSize = page.totalSize;
    }
  }

  Future<void> seenNotification(int id) async {
    ApiResponseModel apiResponse =
        await notificationServiceInterface.seenNotification(id);
    if (apiResponse.response != null &&
        apiResponse.response?.statusCode == 200) {
      getNotificationList(1);
    }
    notifyListeners();
  }
}
