import 'package:syriapharmacy/features/support/domain/models/support_reply_model.dart';
import 'package:syriapharmacy/features/support/domain/models/support_ticket_body.dart';
import 'package:syriapharmacy/features/support/domain/models/support_ticket_model.dart';
import 'package:syriapharmacy/features/support/domain/services/support_ticket_service_interface.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/helper/image_size_checker.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class SupportTicketController extends ChangeNotifier {
  final SupportTicketServiceInterface supportTicketServiceInterface;
  SupportTicketController({required this.supportTicketServiceInterface});

  List<SupportTicketModel>? _supportTicketList;
  List<SupportReplyModel>? _supportReplyList;
  bool _isLoading = false;

  List<SupportTicketModel>? get supportTicketList => _supportTicketList;
  List<SupportReplyModel>? get supportReplyList => _supportReplyList != null
      ? _supportReplyList!.reversed.toList()
      : _supportReplyList;
  bool get isLoading => _isLoading;

  /// Whether the shop did not say which requests there are, or what was written about one.
  bool get couldNotRead => _couldNotRead;
  bool _couldNotRead = false;

  Future<http.StreamedResponse> createSupportTicket(
      SupportTicketBody supportTicketBody) async {
    _isLoading = true;
    notifyListeners();
    http.StreamedResponse response = await supportTicketServiceInterface
        .createNewSupportTicket(supportTicketBody, pickedImageFileStored);
    if (response.statusCode == 200) {
      showCustomSnackBarWidget(
          getTranslated('support_ticket_created_successfully', Get.context!),
          Get.context!,
          snackBarType: SnackBarType.success);
      Navigator.pop(Get.context!);
      getSupportTicketList();
      _forgetPictures();
    } else {
      _sayItWasNotSent();
    }
    _isLoading = false;
    notifyListeners();
    return response;
  }

  /// What a customer who left asked the shop is nobody else's to read.
  void forget() {
    _supportTicketList = null;
    _supportReplyList = null;
    _couldNotRead = false;
    _forgetPictures();
    notifyListeners();
  }

  void _forgetPictures() {
    _pickedImageFiles = [];
    pickedImageFileStored = [];
  }

  void _sayItWasNotSent() => showCustomSnackBarWidget(
      getTranslated('could_not_be_sent', Get.context!), Get.context!,
      snackBarType: SnackBarType.error);

  Future<void> getSupportTicketList() async {
    _couldNotRead = false;
    ApiResponseModel apiResponse =
        await supportTicketServiceInterface.getList();
    _couldNotRead = apiResponse.response?.statusCode != 200;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _supportTicketList = [];
      apiResponse.response!.data.forEach((supportTicket) =>
          _supportTicketList!.add(SupportTicketModel.fromJson(supportTicket)));
    } else {
      ApiChecker.checkApi(apiResponse, isQuiet: true);
    }
    notifyListeners();
  }

  Future<void> getSupportTicketReplyList(
      BuildContext context, int? ticketID) async {
    _supportReplyList = null;
    _couldNotRead = false;
    ApiResponseModel apiResponse = await supportTicketServiceInterface
        .getSupportReplyList(ticketID.toString());
    _couldNotRead = apiResponse.response?.statusCode != 200;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _supportReplyList = [];
      apiResponse.response!.data.forEach((supportReply) =>
          _supportReplyList!.add(SupportReplyModel.fromJson(supportReply)));
    } else {
      ApiChecker.checkApi(apiResponse, isQuiet: true);
    }
    notifyListeners();
  }

  Future<http.StreamedResponse> sendReply(int? ticketID, String message) async {
    _isLoading = true;
    notifyListeners();
    http.StreamedResponse response = await supportTicketServiceInterface
        .sendReply(ticketID.toString(), message, pickedImageFileStored);
    if (response.statusCode == 200) {
      getSupportTicketReplyList(Get.context!, ticketID);
      _forgetPictures();
    } else {
      _sayItWasNotSent();
    }
    _isLoading = false;
    notifyListeners();
    return response;
  }

  Future<void> closeSupportTicket(int? ticketID) async {
    ApiResponseModel apiResponse = await supportTicketServiceInterface
        .closeSupportTicket(ticketID.toString());
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      getSupportTicketList();
      showCustomSnackBarWidget(
          getTranslated('ticket_closed_successfully', Get.context!),
          Get.context!,
          snackBarType: SnackBarType.success);
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  /// Takes a request away for good, on the customer's word. The list lets go of it once the shop has.
  Future<bool> deleteSupportTicket(int? ticketID) async {
    final ApiResponseModel answer = await supportTicketServiceInterface
        .deleteSupportTicket(ticketID.toString());
    final bool isGone = answer.response?.statusCode == 200;
    if (isGone) {
      _supportTicketList =
          _supportTicketList?.where((one) => one.id != ticketID).toList();
      showCustomSnackBarWidget(
          getTranslated('the_request_is_deleted', Get.context!), Get.context!,
          snackBarType: SnackBarType.success);
    } else {
      ApiChecker.checkApi(answer);
    }
    notifyListeners();
    return isGone;
  }

  List<String> priority = ['urgent', 'high', 'medium', 'low'];
  int selectedPriorityIndex = -1;

  String get selectedPriorityEn =>
      selectedPriorityIndex < 0 ? '' : priority[selectedPriorityIndex];

  void setInitialSelectedPriority() => selectedPriorityIndex = -1;

  void setSelectedPriority(int index) {
    selectedPriorityIndex = index;
    notifyListeners();
  }

  List<XFile> _pickedImageFiles = [];
  List<XFile>? get pickedImageFile => _pickedImageFiles;
  List<XFile> pickedImageFileStored = [];
  void pickMultipleImage(bool isRemove, {int? index}) async {
    if (isRemove) {
      if (index != null) {
        pickedImageFileStored.removeAt(index);
      }
    } else {
      _pickedImageFiles =
          await ImageValidationHelper.validateAndPickMultipleImages(
        context: Get.context!,
      );

      for (XFile image in _pickedImageFiles) {
        pickedImageFileStored.add(image);
      }
    }
    notifyListeners();
  }
}
