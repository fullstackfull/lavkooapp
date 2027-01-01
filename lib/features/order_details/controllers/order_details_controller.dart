import 'dart:io';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/domain/models/track_order_details_model.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/helper/only_https.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/digital_file_address.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';
import 'package:open_file_manager/open_file_manager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class OrderDetailsController with ChangeNotifier {
  final OrderDetailsServiceInterface orderDetailsServiceInterface;
  OrderDetailsController({required this.orderDetailsServiceInterface});

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  bool _isDownloaodLoading = false;
  bool get isDownloaodLoading => _isDownloaodLoading;
  int _downloaodIndex = -1;
  int get downloaodIndex => _downloaodIndex;

  XFile? _imageFile;
  XFile? get imageFile => _imageFile;
  List<XFile?> _refundImage = [];
  List<XFile?> get refundImage => _refundImage;
  List<File> reviewImages = [];
  bool _isInvoiceLoading = false;
  bool get isInvoiceLoading => _isInvoiceLoading;

  bool _onlyDigital = true;
  bool get onlyDigital => _onlyDigital;

  void digitalOnly(bool value, {bool isUpdate = false}) {
    _onlyDigital = value;
    if (isUpdate) {
      notifyListeners();
    }
  }

  List<OrderDetailsModel>? _orderDetails;
  List<OrderDetailsModel>? get orderDetails => _orderDetails;

  TrackOrderDetailsModel? _trackOrderDetailsModel;
  TrackOrderDetailsModel? get trackOrderDetailsModel => _trackOrderDetailsModel;

  // bool isRefundRequestedForOrder(int orderId) {
  //   if (_orderDetails == null || _orderDetails!.isEmpty) return false;
  //
  //   return _orderDetails!.any((orderDetail) => orderDetail.orderId == orderId && orderDetail.refundReq != null && orderDetail.refundReq != 0);
  // }

  /// Whether the shop has answered, and shows no such order to whoever asks.
  bool _isUnreadable = false;
  bool get isUnreadable => _isUnreadable;

  /// Whether the order [id] and what is in it are here. The order that was looked at before stays until the next one has come.
  bool holds(int? id) =>
      _orderDetails != null && orders != null && orders!.id == id;

  Future<ApiResponseModel> getOrderDetails(String orderID) async {
    _orderDetails = null;
    _isUnreadable = false;
    ApiResponseModel apiResponse =
        await orderDetailsServiceInterface.getOrderDetails(orderID);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _orderDetails = null;
      _orderDetails = [];
      apiResponse.response!.data.forEach((order) {
        OrderDetailsModel orderDetailsModel = OrderDetailsModel.fromJson(order);
        _orderDetails!.add(orderDetailsModel);
      });
    }
    _isUnreadable = _orderDetails == null;
    notifyListeners();
    return apiResponse;
  }

  void emptyOrderDetails() {
    _orderDetails = null;
    orders = null;
    _isUnreadable = false;
    notifyListeners();
  }

  Future<ApiResponseModel> getOrderInvoice(String orderID, context) async {
    _isInvoiceLoading = true;
    notifyListeners();
    ApiResponseModel apiResponse =
        await orderDetailsServiceInterface.getOrderInvoice(orderID);
    final isSaved = apiResponse.response?.statusCode == 200 &&
        await _keepInvoice(orderID, List<int>.from(apiResponse.response!.data));
    showCustomSnackBarWidget(
        getTranslated(
            isSaved
                ? 'invoice_downloaded_successfully'
                : 'invoice_download_failed',
            context),
        Get.context!,
        snackBarType: isSaved ? SnackBarType.success : SnackBarType.error);
    _isInvoiceLoading = false;
    notifyListeners();
    return apiResponse;
  }

  /// Writes the paper beside the customer's other downloads and opens it; false where the telephone does not let it be written.
  Future<bool> _keepInvoice(String orderID, List<int> paper) async {
    try {
      await requestPermissions();
      final folder = Platform.isAndroid
          ? '/storage/emulated/0/Download'
          : (await getApplicationDocumentsDirectory()).path;
      var file = File(path.join(folder, '$orderID.pdf'));
      for (var copy = 1; await file.exists(); copy++) {
        file = File(path.join(folder, '$orderID($copy).pdf'));
      }
      await file.writeAsBytes(paper);
      await OpenFile.open(file.path);
      return true;
    } on FileSystemException {
      return false;
    }
  }

  Orders? orders;
  Future<void> getOrderFromOrderId(String orderID) async {
    ApiResponseModel apiResponse =
        await orderDetailsServiceInterface.getOrderFromOrderId(orderID);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      orders = Orders.fromJson(apiResponse.response!.data);
    } else {
      _isUnreadable = true;
    }
    notifyListeners();
  }

  void pickImage(bool isRemove, {bool fromReview = false}) async {
    if (isRemove) {
      _imageFile = null;
      _refundImage = [];
      reviewImages = [];
    } else {
      _imageFile = await ImagePicker().pickImage(
          source: ImageSource.gallery, imageQuality: AppConstants.imageQuality);
      if (_imageFile != null) {
        if (fromReview) {
          reviewImages.add(File(_imageFile!.path));
        } else {
          _refundImage.add(_imageFile);
        }
      }
    }
    notifyListeners();
  }

  void removeImage(int index, {bool fromReview = false}) {
    if (fromReview) {
      reviewImages.removeAt(index);
    } else {
      _refundImage.removeAt(index);
    }

    notifyListeners();
  }

  bool searching = false;

  /// The telephone an order was last opened with here.
  String? trackedPhone;
  Future<ApiResponseModel> trackOrder(
      {String? orderId, String? phoneNumber, bool isUpdate = true}) async {
    searching = true;
    if (isUpdate) {
      notifyListeners();
    }

    ApiResponseModel apiResponse =
        await orderDetailsServiceInterface.trackOrder(orderId!, phoneNumber!);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      searching = false;
      trackedPhone = phoneNumber;
      _orderDetails = [];
      apiResponse.response!.data.forEach(
          (order) => _orderDetails!.add(OrderDetailsModel.fromJson(order)));
    } else {
      searching = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> getTrackOrderDetailsId(
      {String? orderId, bool isUpdate = true}) async {
    searching = true;
    _trackOrderDetailsModel = null;
    if (isUpdate) {
      notifyListeners();
    }

    ApiResponseModel apiResponse =
        await orderDetailsServiceInterface.getTrackOrderDetailsId(orderId!);
    // An order opened by its number and its telephone is not one the shop tells the hours of: how far it has come was already told.
    final opened = _orderDetails
        ?.where((line) => line.orderId.toString() == orderId)
        .firstOrNull;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      searching = false;
      _trackOrderDetailsModel =
          TrackOrderDetailsModel.fromJson(apiResponse.response?.data);
    } else if (opened?.order?.status case final status?) {
      searching = false;
      _trackOrderDetailsModel = TrackOrderDetailsModel.ofStatus(status,
          isDigital: _orderDetails!
              .every((line) => line.productDetails?.productType == 'digital'));
    } else {
      searching = false;
      ApiChecker.checkApi(apiResponse, isQuiet: true);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> downloadDigitalProduct({int? orderDetailsId}) async {
    ApiResponseModel apiResponse = await orderDetailsServiceInterface
        .downloadDigitalProduct(orderDetailsId!);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final int? wait = secondsOfACode(apiResponse.response!.data);
      if (wait == null) {
        _sayWhyThereIsNoFile(apiResponse.response!.data);
      } else {
        Provider.of<AuthController>(Get.context!, listen: false).resendTime =
            wait;
      }
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  /// How long the code the shop has sent is waited for before another may be asked for, or null where the shop has sent none: it answers
  /// 200 with a sentence as well, to an order that is not paid for.
  static int? secondsOfACode(dynamic answer) =>
      answer is Map && answer['time_count_in_second'] is num
          ? (answer['time_count_in_second'] as num).toInt()
          : null;

  void _sayWhyThereIsNoFile(dynamic answer) => showCustomSnackBarWidget(
      '${answer is Map && answer['message'] != null ? answer['message'] : getTranslated('product_download_failed', Get.context!)}',
      Get.context!,
      snackBarType: SnackBarType.warning);

  Future<ApiResponseModel> resentDigitalProductOtp({int? orderId}) async {
    ApiResponseModel apiResponse =
        await orderDetailsServiceInterface.resentDigitalProductOtp(orderId!);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final dynamic answer = apiResponse.response!.data;
      final int? wait = secondsOfACode(answer) ??
          (answer is Map && answer['new_time'] is num
              ? (answer['new_time'] as num).toInt()
              : null);
      if (wait == null) {
        _sayWhyThereIsNoFile(answer);
      } else {
        Provider.of<AuthController>(Get.context!, listen: false).resendTime =
            wait;
      }
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> verifyDigitalProductOtp(
      {required int orderId, required String otp}) async {
    ApiResponseModel apiResponse = await orderDetailsServiceInterface
        .verifyDigitalProductOtp(orderId, otp);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200 &&
        apiResponse.response!.data is Map) {
      _sayWhyThereIsNoFile(apiResponse.response!.data);
    } else if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _launchUrl(Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.otpVerificationForDigitalProduct}?order_details_id=$orderId&otp=$otp&guest_id=1&action=download'));
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  /// What a fetch of [url] has to carry, and what it must not: {@see DigitalFileAddress}. Both download paths ask the same question of
  /// the same rule, so the queued Android download and the iOS fetch cannot disagree about where this app's credential goes.
  Map<String, String> _headersOfADownload(String url) =>
      DigitalFileAddress.headersFor(url,
          baseUrl: AppConstants.baseUrl, token: _ownToken());

  /// [url] with a guest's basket identity added where that is the only identity there is, and untouched everywhere else.
  String _addressOfADownload(String url) =>
      onlyHttps(DigitalFileAddress.addressFor(url,
              baseUrl: AppConstants.baseUrl,
              token: _ownToken(),
              guestId: Provider.of<AuthController>(Get.context!, listen: false)
                  .getGuestToken()) ??
          url);

  String? _ownToken() {
    final String token =
        Provider.of<AuthController>(Get.context!, listen: false).getUserToken();

    return token.trim().isEmpty ? null : token;
  }

  void productDownload(
      {required String url,
      required String fileName,
      required int index,
      bool isIos = false}) async {
    _isDownloaodLoading = true;
    _downloaodIndex = index;
    notifyListeners();

    var status = await Permission.storage.status;
    if (!status.isGranted) {
      await Permission.storage.request();
    }

    var selectedFolderType = AndroidFolderType.download;
    final subFolderPathCtrl = TextEditingController();

    List<String> fileTypes = [
      '.txt',
      '.jpg',
      '.jpeg',
      '.png',
      '.gif',
      '.bmp',
      '.webp',
      '.mp3',
      '.wav',
      '.ogg',
      '.m4a',
      '.aac',
      '.mp4',
      '.avi',
      '.mkv',
      '.webm',
      '.3gp',
      '.pdf',
      '.doc'
    ];

    if (isIos) {
      HttpClientResponse apiResponse =
          await orderDetailsServiceInterface.productDownload(url);
      if (apiResponse.statusCode == 200) {
        List<int> downloadData = [];
        Directory downloadDirectory;

        if (Platform.isIOS) {
          downloadDirectory = await getApplicationDocumentsDirectory();
        } else {
          downloadDirectory = Directory('/storage/emulated/0/Download');
          if (!await downloadDirectory.exists())
            downloadDirectory = (await getExternalStorageDirectory())!;
        }

        String filePathName = "${downloadDirectory.path}/$fileName";
        File savedFile = File(filePathName);
        bool fileExists = await savedFile.exists();

        if (fileExists) {
          ScaffoldMessenger.of(Get.context!).showSnackBar(SnackBar(
              content: Text(
                  getTranslated('file_already_downloaded', Get.context!) ??
                      'File already downloaded')));
        } else {
          apiResponse.listen((d) => downloadData.addAll(d), onDone: () {
            savedFile.writeAsBytes(downloadData);
          });
          showCustomSnackBarWidget(
              getTranslated('product_downloaded_successfully', Get.context!),
              Get.context!,
              snackBarType: SnackBarType.success);
        }
        _isDownloaodLoading = false;
        await OpenFile.open(filePathName);
        Navigator.of(Get.context!).pop();
      } else {
        _isDownloaodLoading = false;
        showCustomSnackBarWidget(
            getTranslated('product_download_failed', Get.context!),
            Get.context!,
            snackBarType: SnackBarType.warning);
        Navigator.of(Get.context!).pop();
      }
    } else {
      String? task;
      Directory downloadDirectory = Directory('/storage/emulated/0/Download');
      String filePathName = "${downloadDirectory.path}/$fileName";
      File savedFile = File(filePathName);
      bool fileExists = await savedFile.exists();

      if (fileExists) {
        showCustomSnackBarWidget(
            getTranslated('file_already_downloaded', Get.context!),
            Get.context!,
            snackBarType: SnackBarType.warning);
      } else {
        // The same identity the iOS fetch carries, for the same reason: with DIGITAL_FILES_PRIVATE on, this address is this app's own
        // authenticated route and a download queued with no headers comes back 401. The downloader runs the request itself, outside the
        // app's HTTP client, so it has to be told -- and DigitalFileAddress gives it nothing for a public address.
        task = await FlutterDownloader.enqueue(
          url: _addressOfADownload(url),
          savedDir: downloadDirectory.path,
          fileName: fileName,
          headers: _headersOfADownload(url),
          showNotification: true,
          saveInPublicStorage: true,
          openFileFromNotification: true,
        );

        if (task != null) {
          showCustomSnackBarWidget(
              getTranslated('product_downloaded_successfully', Get.context!),
              Get.context!,
              snackBarType: SnackBarType.success);

          if (!fileTypes.contains(getFileExtension(fileName))) {
            await openFileManager(
              androidConfig: AndroidConfig(
                folderType: selectedFolderType,
              ),
              iosConfig: IosConfig(
                folderPath: subFolderPathCtrl.text.trim(),
              ),
            );
          }
        } else {
          showCustomSnackBarWidget(
              getTranslated('product_download_failed', Get.context!),
              Get.context!,
              snackBarType: SnackBarType.error);
        }
      }
      _isDownloaodLoading = false;
    }

    notifyListeners();
  }

  String getFileExtension(String fileName) {
    if (fileName.contains('.')) {
      return '.${fileName.split('.').last}';
    }
    return '';
  }

  Future<void> setOrderReviewExpanded(int index, bool status) async {
    if (status) {
      final reviewController =
          Provider.of<ReviewController>(Get.context!, listen: false);
      reviewController.orderWiseReview = null;
    }

    if (_orderDetails != null) {
      for (int i = 0; i < _orderDetails!.length; i++) {
        if (i == index) {
          _orderDetails![i].isExpanded = status;
        } else {
          _orderDetails![i].isExpanded = false;
        }
      }
    }
    notifyListeners();
  }

  Future<void> requestPermissions() async {
    var status = await Permission.storage.status;
    if (!status.isGranted) {
      await Permission.storage.request();
    }
  }

  bool isOfflineChecked = false;
  bool isCODChecked = false;
  bool isWalletChecked = false;

  int _paymentMethodIndex = -1;
  int get paymentMethodIndex => _paymentMethodIndex;

  /// One way is chosen at a time, and pressing the chosen one again leaves it chosen.
  void setOfflineChecked(String type, {bool notify = true}) {
    if (type == 'offline') {
      isOfflineChecked = true;
      isCODChecked = false;
      isWalletChecked = false;
      _paymentMethodIndex = -1;
      setOfflinePaymentMethodSelectedIndex(
          0,
          Provider.of<CheckoutController>(Get.context!, listen: false)
              .offlinePaymentModel,
          notify: false);
    } else if (type == 'cod') {
      isCODChecked = true;
      isOfflineChecked = false;
      isWalletChecked = false;
      _paymentMethodIndex = -1;
      Provider.of<CheckoutController>(Get.context!, listen: false)
          .setOfflineChecked('cod');
    } else if (type == 'wallet') {
      isWalletChecked = true;
      isOfflineChecked = false;
      isCODChecked = false;
      _paymentMethodIndex = -1;
      Provider.of<CheckoutController>(Get.context!, listen: false)
          .setOfflineChecked('wallet');
    }

    if (notify) {
      notifyListeners();
    }
  }

  String selectedDigitalPaymentMethodName = '';

  void setDigitalPaymentMethodName(int index, String name) {
    _paymentMethodIndex = index;
    selectedDigitalPaymentMethodName = name;
    isCODChecked = false;
    isWalletChecked = false;
    isOfflineChecked = false;
    notifyListeners();
  }

  /// What is chosen is looked for by its name among the ways the shop now answers, and let go where it is not one of them.
  void keepWhatIsStillOffered(PaymentOptions options) {
    if (options.methods == null) return;
    if (_paymentMethodIndex != -1) {
      _paymentMethodIndex = options.methods!
          .indexWhere((way) => way.keyName == selectedDigitalPaymentMethodName);
    }
    isCODChecked = isCODChecked && options.lets(PaymentOptions.cash);
    isWalletChecked = isWalletChecked && options.lets(PaymentOptions.wallet);
    isOfflineChecked =
        isOfflineChecked && options.lets(PaymentOptions.transfer);

    final int marked =
        options.methods!.indexWhere((way) => way.keyName == options.marked);
    final bool hasAWay = _paymentMethodIndex != -1 ||
        isCODChecked ||
        isWalletChecked ||
        isOfflineChecked;
    if (!hasAWay && marked != -1) {
      _paymentMethodIndex = marked;
      selectedDigitalPaymentMethodName = options.marked!;
    }
    notifyListeners();
  }

  List<TextEditingController> inputFieldControllerList = [];
  List<String?> keyList = [];
  int offlineMethodSelectedIndex = -1;
  int offlineMethodSelectedId = 0;
  String offlineMethodSelectedName = '';

  void setOfflinePaymentMethodSelectedIndex(
      int index, OfflinePaymentModel? offlinePaymentModel,
      {bool notify = true}) {
    keyList = [];
    inputFieldControllerList = [];
    offlineMethodSelectedIndex = index;
    if (offlinePaymentModel != null &&
        offlinePaymentModel.offlineMethods != null &&
        offlinePaymentModel.offlineMethods!.isNotEmpty) {
      offlineMethodSelectedId =
          offlinePaymentModel.offlineMethods![offlineMethodSelectedIndex].id!;
      offlineMethodSelectedName = offlinePaymentModel
          .offlineMethods![offlineMethodSelectedIndex].methodName!;
    }

    if (offlinePaymentModel!.offlineMethods != null &&
        offlinePaymentModel.offlineMethods!.isNotEmpty &&
        offlinePaymentModel
            .offlineMethods![index].methodInformations!.isNotEmpty) {
      for (int i = 0;
          i <
              offlinePaymentModel
                  .offlineMethods![index].methodInformations!.length;
          i++) {
        inputFieldControllerList.add(TextEditingController());
        keyList.add(offlinePaymentModel
            .offlineMethods![index].methodInformations![i].customerInput);
      }
    }
    if (notify) {
      notifyListeners();
    }
  }

  Future<ApiResponseModel> duePaymentByCod(
      int orderId, String paymentMethod, String? bringChangeAmount) async {
    _isLoading = true;
    notifyListeners();
    ApiResponseModel apiResponse = await orderDetailsServiceInterface
        .duePaymentByCod(orderId, paymentMethod, bringChangeAmount);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      getOrderDetails(orderId.toString());
      getOrderFromOrderId(orderId.toString());
      _isLoading = false;
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> duePaymentByDigitalPayment(int orderId,
      String paymentMethod, String? guestId, String? orderDuePaymentNote,
      {String? paymentSeen}) async {
    _isLoading = true;
    notifyListeners();
    ApiResponseModel apiResponse =
        await orderDetailsServiceInterface.duePaymentByDigitalPayment(
            orderId,
            paymentMethod,
            guestId,
            orderDuePaymentNote,
            PriceConverter.currencyCodeToSend(Get.context!),
            paymentSeen: paymentSeen);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      RouterHelper.getDigitalPaymentScreenRoute(
        url: apiResponse.response?.data['redirect_link'] ?? '',
        fromWallet: false,
        orderId: orderId.toString(),
        action: RouteAction.pushReplacement,
      );

      getOrderDetails(orderId.toString());
      getOrderFromOrderId(orderId.toString());
      _isLoading = false;
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> duePaymentByWallet(
      int orderId, String paymentMethod) async {
    _isLoading = true;
    notifyListeners();
    ApiResponseModel apiResponse = await orderDetailsServiceInterface
        .duePaymentByWallet(orderId, paymentMethod);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      getOrderDetails(orderId.toString());
      getOrderFromOrderId(orderId.toString());
      _isLoading = false;
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> duePaymentByOfflinePayment(
      int orderId, String paymentMethod, String? orderDueNote, String? methodId,
      {Map<String, String> written = const {}}) async {
    _isLoading = true;
    notifyListeners();
    ApiResponseModel apiResponse =
        await orderDetailsServiceInterface.duePaymentByOfflinePayment(
            orderId, paymentMethod, orderDueNote, methodId,
            written: written);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      getOrderDetails(orderId.toString());
      getOrderFromOrderId(orderId.toString());
      _isLoading = false;
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }
}

Future<void> _launchUrl(Uri url) async {
  if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
    throw 'Could not launch $url';
  }
}
