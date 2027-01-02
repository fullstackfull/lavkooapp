import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/recently_viewed.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/asked_question.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:syriapharmacy/features/product_details/enums/preview_type.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/only_https.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:open_file_manager/open_file_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../../services/meta_tracking_service.dart';

class ProductDetailsController extends ChangeNotifier
    with StorefrontChangeAware {
  final ProductDetailsServiceInterface productDetailsServiceInterface;
  ProductDetailsController({
    required this.productDetailsServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  int? _imageSliderIndex = 0;
  int? _orderCount;
  int? _wishCount;
  String? _sharableLink;
  bool _isDownloadLoading = false;

  /// What is chosen of each product that is open, on a page or in a sheet over it, by its number.
  final Map<int?, ProductChoice> _choices = {};

  /// The product whose choice changes from here on.
  int? _choosing;

  ProductChoice? get _choice => _choices[_choosing];
  ProductChoice get _chosen =>
      _choice ?? ProductChoice(ProductDetailsModel(), quantity: 0);

  void _choose(ProductChoice choice) {
    _choices[_choosing] = choice;
    notifyListeners();
  }

  /// The kind of a product that is chosen as soon as it is there: the same one was chosen at another seller.
  ({int productId, String kind})? _wished;

  void wish({required int productId, required String kind}) {
    _choices.remove(productId);
    _wished = (productId: productId, kind: kind);
  }

  /// What is chosen of [product], wherever it was chosen.
  ProductChoice choiceOf(ProductDetailsModel product) {
    final chosen = _choices[product.id];
    if (identical(chosen?.product, product)) return chosen!;

    final options = List.filled(product.choiceOptions?.length ?? 0, 0);
    final wished = switch (_wished) {
      final wish? when wish.productId == product.id =>
        ProductChoice.called(product, wish.kind),
      _ => null,
    };
    return _choices[product.id] =
        wished ?? ProductChoice(product, options: options);
  }

  /// What is chosen from here on is chosen of [product]: a sheet for another one may have been open
  /// over its page.
  void chooseOf(ProductDetailsModel product) {
    choiceOf(product);
    _choosing = product.id;
  }

  /// The product was read anew: what was chosen of it stays chosen where it still has it.
  void _goOnChoosing(ProductDetailsModel product) {
    final before = _choices[product.id];
    if (before == null || !identical(before.product, _productDetailsModel)) {
      return;
    }
    final chosen = ProductChoice(product,
        shade: before.shade,
        options: before.options,
        fileType: before.fileType,
        file: before.file,
        quantity: before.quantity);
    final isStillThere = chosen.kind == before.kind &&
        chosen.fileKey == before.fileKey &&
        chosen.isOffered;
    if (isStillThere) _choices[product.id] = chosen;
  }

  bool _isDetails = false;
  bool get isDetails => _isDetails;

  String? _askedAbout;

  /// Whether the product of [slug] was the last one asked for. Every product's page shares what is
  /// held here, so a page opened from another one takes its place.
  bool isAbout(String slug) => _askedAbout == slug;

  int? get imageSliderIndex => _imageSliderIndex;
  int? get quantity => _choice?.quantity ?? 0;
  int? get variantIndex => _choice?.shade;
  List<int>? get variationIndex => _choice?.options;
  int? get orderCount => _orderCount;
  int? get wishCount => _wishCount;
  String? get sharableLink => _sharableLink;
  ProductDetailsModel? _productDetailsModel;
  ProductDetailsModel? get productDetailsModel => _productDetailsModel;
  int? get digitalVariationIndex => _choice?.fileType ?? 0;
  int? get digitalVariationSubindex => _choice?.file ?? 0;
  bool get isDownloadLoading => _isDownloadLoading;

  /// [isAnew] for a product that is on screen already: it stays there while it is asked for, and where no answer comes.
  Future<void> getProductDetails(
      BuildContext context, String productId, String slug,
      {bool isAnew = false}) async {
    _isDetails = !isAnew;
    // The page of one product never shows what another one's was, not even where the shop does not
    // answer.
    if (!isAbout(slug)) _productDetailsModel = null;
    _askedAbout = slug;
    notifyListeners();
    log("=====slug===>$slug/ $productId");
    ApiResponseModel apiResponse =
    await productDetailsServiceInterface.get(slug);
    if (!isAbout(slug)) return;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _isDetails = false;
      // A product taken off sale, or of another market, is answered with nothing in it: the page says so.
      final Object? answer = apiResponse.response!.data;
      final product = answer is Map<String, dynamic> && answer['id'] != null
          ? ProductDetailsModel.fromJson(answer)
          : null;
      if (product != null) _goOnChoosing(product);
      _productDetailsModel = product;
      if (_productDetailsModel != null && !isAnew) {
        log("=====slug===>$slug/ $productId");

        // ✅ Meta Tracking: View Content event
        if (_productDetailsModel!.id != null) {
          unawaited(RecentlyViewed.add(_productDetailsModel!.id!));
          MetaTrackingService().logViewContent(
            contentId: _productDetailsModel!.id.toString(),
            contentType: 'product',
            contentName: _productDetailsModel!.name ?? 'Product',
            price: _productDetailsModel!.unitPrice ?? 0.0,
            currency: PriceConverter.analyticsCurrencyCode(Get.context),
          );
        }

        // Provider.of<SellerProductController>(Get.context!, listen: false).
        // getSellerProductList(_productDetailsModel?.addedBy == 'admin' ? '0' : productDetailsModel!.userId.toString(), 1, productId, reload: true);

        Provider.of<SellerProductController>(Get.context!, listen: false)
            .getSellerMoreProductList(
            _productDetailsModel?.addedBy == 'admin'
                ? Provider.of<SplashController>(Get.context!, listen: false)
                .configModel
                ?.inHouseShop
                ?.slug ??
                ''
                : productDetailsModel!.seller!.shop!.slug.toString(),
            1,
            productId);
      }
    } else if (!isAnew) {
      _isDetails = false;
      showCustomSnackBarWidget(apiResponse.error.toString(), Get.context!,
          snackBarType: SnackBarType.error);
    }
    _isDetails = false;
    notifyListeners();
  }


  /// The customer is on another storefront: the product a details page showed, and the choices made on it, belong to the one they left.
  /// The next product they open is asked for under the new storefront.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    _productDetailsModel = null;
    _isDetails = false;
    _imageSliderIndex = 0;
    _choices.clear();
    _choosing = null;
    _orderCount = null;
    _wishCount = null;
    _sharableLink = null;
    notifyListeners();
  }


  /// جلب تفاصيل منتج لنافذة "أضف للسلة" السريعة فقط.
  ///
  /// لا تغيّر حالة الكنترولر (المنتج المعروض، التحميل، منتجات البائع) ولا ترسل notifyListeners،
  /// حتى لا تتأثر صفحة التفاصيل المفتوحة عند الإضافة من قسم "منتجات أخرى" أسفلها.
  /// ترجع بلا منتج عند الفشل، ومعها السبب ليُقال حيث طُلب المنتج؛ وبلا سبب حين لا يوجد هذا المنتج في المتجر.
  Future<({ProductDetailsModel? product, String? trouble})> fetchProductForCartSheet(String slug) async {
    final ApiResponseModel apiResponse = await productDetailsServiceInterface.get(slug);
    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      final product = ProductDetailsModel.fromJson(apiResponse.response!.data);
      if (product.id != null) {
        MetaTrackingService().logViewContent(
          contentId: product.id.toString(),
          contentType: 'product',
          contentName: product.name ?? 'Product',
          price: product.unitPrice ?? 0.0,

          currency: PriceConverter.analyticsCurrencyCode(Get.context),

        );
      }
      return (product: product, trouble: null);
    }
    final reason = '${apiResponse.error ?? ''}';
    return (product: null, trouble: reason.isEmpty ? null : reason);
  }

  void initData(ProductDetailsModel product, int? minimumOrderQuantity,
      BuildContext context, {String? color}) {
    final picked = product.colors?.indexWhere((each) => each.code == color) ?? 0;
    chooseOf(product);
    _choices[_choosing] = ProductChoice(product,
        shade: picked < 0 ? 0 : picked,
        options: List.filled(product.choiceOptions?.length ?? 0, 0),
        quantity: minimumOrderQuantity);
  }

  void getCount(String productID, BuildContext context) async {
    ApiResponseModel apiResponse =
    await productDetailsServiceInterface.getCount(productID);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _orderCount = apiResponse.response!.data['order_count'];
      _wishCount = apiResponse.response!.data['wishlist_count'];
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  void getSharableLink(String productID, BuildContext context) async {
    ApiResponseModel apiResponse =
    await productDetailsServiceInterface.getSharableLink(productID);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _sharableLink = apiResponse.response!.data;
    } else {
      ApiChecker.checkApi(apiResponse);
    }
  }

  /// What the shop says goes with the product of [slug], each as the first kind of it that is there. What cannot be bought is left out.
  Future<List<ProductChoice>> boughtWith(String slug) async {
    final ApiResponseModel answer =
        await productDetailsServiceInterface.getBoughtTogether(slug);
    if (answer.response?.statusCode != 200) return const [];

    return [
      for (final told in answer.response!.data['products'] as List)
        if (ProductChoice.firstThatIsThere(ProductDetailsModel.fromJson(told))
            case final choice?)
          choice
    ];
  }

  /// What was asked about a product and answered, a page at a time. Null when the shop takes no questions.
  Future<AskedQuestions?> questionsAbout(int productId, {int page = 1}) async {
    final ApiResponseModel answer =
        await productDetailsServiceInterface.getQuestions(productId, page);

    return answer.response?.statusCode == 200
        ? AskedQuestions.fromJson(answer.response!.data)
        : null;
  }

  /// Sends a question, and answers with what stopped it, or null once it went.
  Future<String?> ask(int productId, String question) async {
    final ApiResponseModel answer =
        await productDetailsServiceInterface.ask(productId, question);

    return answer.response?.statusCode == 200 ? null : '${answer.error ?? ''}';
  }

  void setImageSliderSelectedIndex(int selectedIndex, {bool isUpdate = true}) {
    _imageSliderIndex = selectedIndex;
    if (isUpdate) {
      notifyListeners();
    }
  }

  void setQuantity(int value) => _choose(_chosen.copyWith(quantity: value));

  void setCartVariantIndex(
          int? minimumOrderQuantity, int index, BuildContext context) =>
      _choose(_chosen.copyWith(shade: index, quantity: minimumOrderQuantity));

  void setCartVariationIndex(int? minimumOrderQuantity, int index, int i,
          BuildContext context) =>
      _choose(_chosen.copyWith(
          options: [..._chosen.options]..[index] = i,
          quantity: minimumOrderQuantity));

  void removePrevLink() {
    _sharableLink = null;
  }

  bool isValidYouTubeUrl(String url) {
    RegExp regex = RegExp(
      r'^https?:\/\/(?:www\.)?(youtube\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?)\/|\S*?[?&]v=)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
    );

    return regex.hasMatch(url);
  }

  void setDigitalVariationIndex(int? minimumOrderQuantity, int index,
          int subIndex, BuildContext context) =>
      _choose(_chosen.copyWith(
          fileType: index, file: subIndex, quantity: minimumOrderQuantity));

  PreviewType getFileType(String url) {
    if (url.contains('.pdf')) {
      return PreviewType.pdf;
    } else if (url.contains('.jpg') ||
        url.contains('.jpeg') ||
        url.contains('.webp') ||
        url.contains('.gif') ||
        url.contains('.png')) {
      return PreviewType.image;
    } else if (url.contains('.mp4') ||
        url.contains('.mkv') ||
        url.contains('.avi') ||
        url.contains('.flv') ||
        url.contains('.mov') ||
        url.contains('.wmv') ||
        url.contains('.webm')) {
      return PreviewType.video;
    } else if (url.contains('.mp3') ||
        url.contains('.wav') ||
        url.contains('.aac') ||
        url.contains('.wma') ||
        url.contains('.amr')) {
      return PreviewType.audio;
    } else {
      return PreviewType.others;
    }
  }

  void previewDownload(
      {required String url,
        required String fileName,
        bool isIos = false}) async {
    _isDownloadLoading = true;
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
      await productDetailsServiceInterface.previewDownload(url);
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
          showCustomSnackBarWidget(
              getTranslated('file_already_downloaded', Get.context!),
              Get.context!,
              snackBarType: SnackBarType.warning);
          _isDownloadLoading = false;
        } else {
          apiResponse.listen((d) => downloadData.addAll(d), onDone: () {
            savedFile.writeAsBytes(downloadData);
          });
          showCustomSnackBarWidget(
              getTranslated('product_downloaded_successfully', Get.context!),
              Get.context!,
              snackBarType: SnackBarType.success);

          _isDownloadLoading = false;
          Navigator.of(Get.context!).pop();
        }
      } else {
        _isDownloadLoading = false;

        showCustomSnackBarWidget(
            getTranslated('product_download_failed', Get.context!),
            Get.context!,
            snackBarType: SnackBarType.error);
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
        task = await FlutterDownloader.enqueue(
          url: onlyHttps(url),
          savedDir: downloadDirectory.path,
          fileName: fileName,
          showNotification: true,
          saveInPublicStorage: true,
          openFileFromNotification: true,
        );

        if (task != null) {
          if (!fileTypes.contains(getFileExtension(fileName))) {
            showCustomSnackBarWidget(
                getTranslated('product_downloaded_successfully', Get.context!),
                Get.context!,
                snackBarType: SnackBarType.error);
            await openFileManager(
              androidConfig: AndroidConfig(
                folderType: selectedFolderType,
              ),
              iosConfig: IosConfig(
                folderPath: subFolderPathCtrl.text.trim(),
              ),
            );
          } else {
            Navigator.of(Get.context!).pop();
          }
        } else {
          showCustomSnackBarWidget(
              getTranslated('product_download_failed', Get.context!),
              Get.context!,
              snackBarType: SnackBarType.error);
          Navigator.of(Get.context!).pop();
        }
      }
      _isDownloadLoading = false;
    }
    notifyListeners();
  }

  String getFileExtension(String fileName) {
    if (fileName.contains('.')) {
      return '.${fileName.split('.').last}';
    }
    return '';
  }

  /// The product of [productId] is waited for now, or the one of the page where no other is named.
  void updateProductRestock({String? variantKey, int? productId}) {
    final product = _choices[productId]?.product ?? _productDetailsModel;
    if (product != null) {
      product.isRestockRequested = 1;
      if (variantKey != null && variantKey.isNotEmpty) {
        (product.restockRequestedList ??= []).add(variantKey);
      }
    }
    notifyListeners();
  }
}