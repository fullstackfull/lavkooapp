import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/features/marketing/domain/models/marketing_consent_block.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_gateways.dart';
import 'package:syriapharmacy/features/storefront/domain/models/currency_decimals.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_money_block.dart';
import 'package:syriapharmacy/features/shop/domain/enums/vacation_duration_type.dart';
import 'package:syriapharmacy/features/splash/domain/models/capabilities.dart';

class ConfigModel {
  /// The features the owner has switched on for this app.
  Capabilities capabilities = Capabilities.none;

  String? brandSetting;
  String? digitalProductSetting;
  int? systemDefaultCurrency;
  bool? digitalPayment;
  bool? cashOnDelivery;
  String? sellerRegistration;
  String? posActive;
  String? companyPhone;
  String? companyEmail;
  ImageFullUrl? companyLogo;
  ImageFullUrl? companyCoverImage;
  String? companyIcon;
  String? companyName;
  int? deliveryCountryRestriction;
  int? deliveryZipCodeAreaRestriction;

  /// Whether the shop serves the countries, the levels and the places an address is built from.
  bool offersPlaces = false;
  BaseUrls? baseUrls;
  StaticUrls? staticUrls;
  String? aboutUs;
  String? privacyPolicy;
  List<Faq>? faq;
  String? termsConditions;
  RefundPolicy? refundPolicy;
  RefundPolicy? returnPolicy;
  RefundPolicy? cancellationPolicy;
  RefundPolicy? shippingPolicy;
  List<CurrencyList>? currencyList;
  String? currencySymbolPosition;

  /// The money of the storefront this config was answered for (GCC-05, J-05, B-03): the currency it trades in, that currency's mark, the
  /// decimals the shop writes it with and which side the mark goes.
  ///
  /// Null for every shop that does not send it — which is every shop with storefronts off, and the default storefront of every shop — and
  /// null means the app writes money exactly as it did before: the global [currencySymbolPosition], the mark of [currencyList] and the
  /// decimals of its own table. Nothing here changes what the default storefront prints.
  StorefrontMoneyBlock? storefrontMoney;

  /// The decimals of each currency of [currencyList], where the prices are the platform's money. [CurrencyDecimals.none] for every shop that
  /// does not send them, and the app then writes those prices in whole numbers, as it always has.
  CurrencyDecimals currencyDecimals = CurrencyDecimals.none;

  /// What the shop says to ask the customer about marketing, and what to call the answer (A2-13): the purpose, the channels, and the
  /// field name per channel.
  ///
  /// Null for every shop that does not send it — which is every shop with the consent gate or the forms switch off — and null means no
  /// box is drawn anywhere and nothing is posted, so the registration and account screens are exactly what they are today.
  MarketingConsentBlock? marketingConsent;
  String? businessMode;
  bool? maintenanceMode;
  List<Language>? language;
  List<ColorsModel>? colors;
  List<String>? unit;
  String? shippingMethod;
  bool? emailVerification;
  bool? phoneVerification;
  bool? firebaseVerification;
  String? countryCode;
  List<SocialLogin>? socialLogin;
  String? currencyModel;
  String? forgotPasswordVerification;
  Announcement? announcement;
  String? softwareVersion;
  int? decimalPointSettings;
  String? inhouseSelectedShippingType;
  int? billingInputByCustomer;
  int? minimumOrderLimit;
  int? walletStatus;
  int? loyaltyPointStatus;
  double? loyaltyPointExchangeRate;
  int? loyaltyPointMinimumPoint;

  /// What an order earns, as a percentage of its value, in the storefront the customer is on (E-02, J-V2).
  ///
  /// The shop was telling the app whether loyalty runs, what a point converts at and how few may be converted, but never the earn rate, so
  /// the app could not say what an order is about to earn -- the one loyalty number a customer sees before they buy rather than after. A
  /// shop too old to send it leaves this null, and a screen that reads null says nothing, which is what every screen does today.
  double? loyaltyPointEarnRate;

  /// The GLOBAL gateway list, exactly as `payment_methods` has always carried it. Screens read [offeredPaymentMethods] instead.
  List<PaymentMethods>? paymentMethods;

  /// The gateways the storefront this config was asked for may offer (J-09.4), or null when the shop is too old to answer the question.
  List<PaymentMethods>? storefrontPaymentMethods;

  /// How an order of the storefront the customer is on may be paid later (D2-09); null when the server sent no such key, which is every shop
  /// that has paying later switched off. The checkout alone reads it, through [checkoutPaymentMethods].
  List<PayLaterMethod>? storefrontPayLaterMethods;

  /// Where the shop shows what may be paid later under a price. False from a server that says nothing of it, and then it is asked nothing.
  bool showsPlansOfAProduct = false;
  bool showsPlansOfTheBasket = false;

  OfflinePayment? offlinePayment;

  /// Whether this market answers, for one basket or one order, how it may be paid. Without it the lists above are all there is to know: an older
  /// server, or a market that still runs on its old settings.
  bool asksForTheWaysToPay = false;

  /// What was answered for the basket at hand. It belongs to one checkout and is never kept with the config.
  PaymentOptions? waysOfTheBasket;

  String? paymentMethodImagePath;
  String? refEarningStatus;
  String? activeTheme;
  List<PopularTags>? popularTags;
  int? guestCheckOut;
  int? addFundsToWallet;
  double? minimumAddFundAmount;
  double? maximumAddFundAmount;
  String? refSignup;
  int? orderVerification;
  InhouseTemporaryClose? inhouseTemporaryClose;
  InhouseVacationAdd? inhouseVacationAdd;
  int? mapApiStatus;
  DefaultLocation? defaultLocation;
  UserAppVersionControl? userAppVersionControl;
  UserAppVersionControl? vendorAppVersionControl;
  ImageFullUrl? companyFavIcon;
  String? primaryColorCode;
  String? secondaryColorCode;
  MaintenanceMode? maintenanceModeData;
  CustomerLogin? customerLogin;
  CustomerVerification? customerVerification;
  int? refundDayLimit;
  int? otpResendTime;
  bool? hasLocaldb;
  bool? localMaintenanceMode;
  String? blogUrl;
  double? productMaxUnitPriceRange;
  double? productMinUnitPriceRange;
  InHouseShop? inHouseShop;
  int? systemTaxIncludeStatus;
  int? systemImageFileUploadMaxSize;
  int? systemGeneralFileUploadMaxSize;
  List<CompanyReliability>? companyReliability;
  MetaAppTracking? metaAppTracking;

  /// Whether the shop sells in several countries, null where the server does not say.
  bool? sellsInSeveralCountries;

  ConfigModel({
    this.brandSetting,
    this.digitalProductSetting,
    this.systemDefaultCurrency,
    this.digitalPayment,
    this.cashOnDelivery,
    this.sellerRegistration,
    this.posActive,
    this.companyPhone,
    this.companyEmail,
    this.companyLogo,
    this.companyCoverImage,
    this.companyIcon,
    this.companyName,
    this.deliveryCountryRestriction,
    this.deliveryZipCodeAreaRestriction,
    this.baseUrls,
    this.staticUrls,
    this.aboutUs,
    this.privacyPolicy,
    this.faq,
    this.termsConditions,
    this.refundPolicy,
    this.returnPolicy,
    this.cancellationPolicy,
    this.shippingPolicy,
    this.currencyList,
    this.currencySymbolPosition,
    this.storefrontMoney,
    this.currencyDecimals = CurrencyDecimals.none,
    this.marketingConsent,
    this.businessMode,
    this.maintenanceMode,
    this.language,
    this.colors,
    this.unit,
    this.shippingMethod,
    this.emailVerification,
    this.phoneVerification,
    this.firebaseVerification,
    this.countryCode,
    this.socialLogin,
    this.currencyModel,
    this.forgotPasswordVerification,
    this.announcement,
    this.softwareVersion,
    this.decimalPointSettings,
    this.inhouseSelectedShippingType,
    this.billingInputByCustomer,
    this.minimumOrderLimit,
    this.walletStatus,
    this.loyaltyPointStatus,
    this.loyaltyPointExchangeRate,
    this.loyaltyPointEarnRate,
    this.loyaltyPointMinimumPoint,
    this.paymentMethods,
    this.storefrontPaymentMethods,
    this.storefrontPayLaterMethods,
    this.offlinePayment,
    this.paymentMethodImagePath,
    this.refEarningStatus,
    this.activeTheme,
    this.popularTags,
    this.guestCheckOut,
    this.addFundsToWallet,
    this.minimumAddFundAmount,
    this.maximumAddFundAmount,
    this.refSignup,
    this.orderVerification,
    this.inhouseTemporaryClose,
    this.inhouseVacationAdd,
    this.mapApiStatus,
    this.defaultLocation,
    this.userAppVersionControl,
    this.vendorAppVersionControl,
    this.companyFavIcon,
    this.primaryColorCode,
    this.secondaryColorCode,
    this.maintenanceModeData,
    this.customerLogin,
    this.customerVerification,
    this.refundDayLimit,
    this.otpResendTime,
    this.hasLocaldb,
    this.localMaintenanceMode,
    this.blogUrl,
    this.inHouseShop,
    this.productMaxUnitPriceRange,
    this.productMinUnitPriceRange,
    this.systemTaxIncludeStatus,
    this.systemImageFileUploadMaxSize,
    this.systemGeneralFileUploadMaxSize,
    this.companyReliability,
    this.metaAppTracking,
  });

  ConfigModel.fromJson(Map<String, dynamic> json) {
    brandSetting = json['brand_setting'];
    digitalProductSetting = json['digital_product_setting'];
    if (json['system_default_currency'] != null) {
      try {
        systemDefaultCurrency =
            int.parse(json['system_default_currency'].toString());
      } catch (e) {
        systemDefaultCurrency = json['system_default_currency'];
      }
    }
    digitalPayment = json['digital_payment'];
    cashOnDelivery = json['cash_on_delivery'];
    sellerRegistration = json['seller_registration'];
    posActive = json['pos_active'];
    companyPhone = json['company_phone'].toString();
    companyEmail = json['company_email'];
    companyLogo = json['company_cover_image'] != null
        ? ImageFullUrl.fromJson(json['company_cover_image'])
        : null;
    companyCoverImage = json['company_logo'] != null
        ? ImageFullUrl.fromJson(json['company_logo'])
        : null;
    // companyIcon = json['company_fav_icon'];
    companyName = json['company_name'];
    if (json['delivery_country_restriction'] != null) {
      deliveryCountryRestriction = json['delivery_country_restriction'];
    } else {
      deliveryCountryRestriction = 0;
    }

    if (json['delivery_zip_code_area_restriction'] != null) {
      deliveryZipCodeAreaRestriction =
          json['delivery_zip_code_area_restriction'];
    } else {
      deliveryZipCodeAreaRestriction = 0;
    }
    final address = json['unified_address'];
    offersPlaces = address is Map && address['places'] is Map;

    baseUrls =
        json['base_urls'] != null ? BaseUrls.fromJson(json['base_urls']) : null;
    staticUrls = json['static_urls'] != null
        ? StaticUrls.fromJson(json['static_urls'])
        : null;
    aboutUs = json['about_us'];
    privacyPolicy = json['privacy_policy'];
    if (json['faq'] != null) {
      faq = <Faq>[];
      json['faq'].forEach((v) {
        faq!.add(Faq.fromJson(v));
      });
    }
    termsConditions = json['terms_&_conditions'];
    refundPolicy = json['refund_policy'] != null
        ? RefundPolicy.fromJson(json['refund_policy'])
        : null;
    returnPolicy = json['return_policy'] != null
        ? RefundPolicy.fromJson(json['return_policy'])
        : null;
    cancellationPolicy = json['cancellation_policy'] != null
        ? RefundPolicy.fromJson(json['cancellation_policy'])
        : null;
    shippingPolicy = json['shipping_policy'] != null
        ? RefundPolicy.fromJson(json['shipping_policy'])
        : null;
    if (json['currency_list'] != null) {
      currencyList = <CurrencyList>[];
      json['currency_list'].forEach((v) {
        final currency = CurrencyList.fromJson(v);
        currencyList!.add(currency);
      });
    }
    currencySymbolPosition = json['currency_symbol_position'];
    storefrontMoney = StorefrontMoneyBlock.fromJson(json['storefront_money']);
    currencyDecimals = CurrencyDecimals.fromJson(json['currency_decimals']);
    marketingConsent =
        MarketingConsentBlock.fromJson(json['marketing_consent']);
    businessMode = json['business_mode'];
    // maintenanceMode = json['maintenance_mode'];
    if (json['language'] != null) {
      language = <Language>[];
      json['language'].forEach((v) {
        language!.add(Language.fromJson(v));
      });
    }
    if (json['colors'] != null) {
      colors = <ColorsModel>[];
      json['colors'].forEach((v) {
        colors!.add(ColorsModel.fromJson(v));
      });
    }
    // The one list in this constructor that was read without a guard: a shop that sends no `unit` crashed the app at the splash screen with
    // NoSuchMethodError on null, where every other list here already answers null. Guarded, because the config response is the shop's and
    // not ours, and an older or partial one must leave the app usable rather than unopenable.
    unit = json['unit']?.cast<String>();
    shippingMethod = json['shipping_method'];
    emailVerification = json['email_verification'];
    phoneVerification = json['phone_verification'];
    firebaseVerification = json['firebase_verification'];
    countryCode = json['country_code'];
    if (json['social_login'] != null) {
      socialLogin = <SocialLogin>[];
      json['social_login'].forEach((v) {
        socialLogin!.add(SocialLogin.fromJson(v));
      });
    }
    currencyModel = json['currency_model'];
    forgotPasswordVerification = json['forgot_password_verification'];
    announcement = json['announcement'] != null
        ? Announcement.fromJson(json['announcement'])
        : null;
    softwareVersion = json['software_version'];
    if (json['decimal_point_settings'] != null) {
      decimalPointSettings =
          int.parse(json['decimal_point_settings'].toString());
    } else {
      decimalPointSettings = 1;
    }

    capabilities = Capabilities.fromConfig(json);
    inhouseSelectedShippingType = json['inhouse_selected_shipping_type'];
    billingInputByCustomer = json['billing_input_by_customer'];
    minimumOrderLimit = json['minimum_order_limit'];
    walletStatus = json['wallet_status'];
    loyaltyPointStatus = json['loyalty_point_status'];
    // The rate as the shop divides by it, from a shop that sends it: the older key is a whole number, and 162.5 points for a dinar read as
    // 162 would promise more than the wallet is given.
    final double? exactPointRate = double.tryParse(
        json['loyalty_point_exact_exchange_rate']?.toString() ?? '');
    if (exactPointRate != null) {
      loyaltyPointExchangeRate = exactPointRate;
    } else if (json['loyalty_point_exchange_rate'] != null) {
      loyaltyPointExchangeRate =
          double.parse(json['loyalty_point_exchange_rate'].toString());
    } else {
      loyaltyPointExchangeRate = 1;
    }

    loyaltyPointMinimumPoint = json['loyalty_point_minimum_point'];
    // Null when the shop does not send it, and null is "say nothing": a zero would read as "this order earns nothing", which is a claim.
    loyaltyPointEarnRate = json['loyalty_point_item_purchase_point'] == null
        ? null
        : double.tryParse(json['loyalty_point_item_purchase_point'].toString());
    if (json['payment_methods'] != null) {
      paymentMethods = <PaymentMethods>[];
      json['payment_methods'].forEach((v) {
        paymentMethods!.add(PaymentMethods.fromJson(v));
      });
    }
    // An absent key and an empty list are different answers: the first is a shop that cannot answer the question and leaves the global
    // list standing, the second is a market with no gateway a payment could go through. See [StorefrontGateways].
    if (json['storefront_payment_methods'] != null) {
      storefrontPaymentMethods = <PaymentMethods>[];
      json['storefront_payment_methods'].forEach((v) {
        storefrontPaymentMethods!.add(PaymentMethods.fromJson(v));
      });
    }
    if (json['storefront_pay_later_methods'] != null) {
      storefrontPayLaterMethods = <PayLaterMethod>[];
      json['storefront_pay_later_methods'].forEach((v) {
        storefrontPayLaterMethods!.add(PayLaterMethod.fromJson(v));
      });
    }
    if (json['pay_plans'] case {'product': final product, 'cart': final cart}) {
      showsPlansOfAProduct = product == true;
      showsPlansOfTheBasket = cart == true;
    }
    asksForTheWaysToPay = json['payment_options'] is Map;
    offlinePayment = json['offline_payment'] != null
        ? OfflinePayment.fromJson(json['offline_payment'])
        : null;
    paymentMethodImagePath = json['payment_method_image_path'];
    refEarningStatus = json['ref_earning_status'].toString();
    activeTheme = json['active_theme'];
    //activeTheme = 'theme_lifestyle';
    if (json['popular_tags'] != null) {
      popularTags = <PopularTags>[];
      json['popular_tags'].forEach((v) {
        popularTags!.add(PopularTags.fromJson(v));
      });
    }
    if (json['guest_checkout'] != null) {
      guestCheckOut = int.parse(json['guest_checkout'].toString());
    } else {
      guestCheckOut = 0;
    }
    if (json['add_funds_to_wallet'] != null) {
      addFundsToWallet =
          int.tryParse(json['add_funds_to_wallet'].toString()) ?? 0;
    } else {
      addFundsToWallet = 0;
    }
    if (json['minimum_add_fund_amount'] != null) {
      minimumAddFundAmount =
          double.parse(json['minimum_add_fund_amount'].toString());
    } else {
      minimumAddFundAmount = 0;
    }

    if (json['maximum_add_fund_amount'] != null) {
      maximumAddFundAmount =
          double.parse(json['maximum_add_fund_amount'].toString());
    } else {
      maximumAddFundAmount = 0;
    }
    refSignup = json['referral_customer_signup_url'];

    if (json['order_verification'] != null) {
      try {
        orderVerification = json['order_verification'];
      } catch (e) {
        orderVerification = int.parse(json['order_verification'].toString());
      }
    }

    inhouseTemporaryClose = json['inhouse_temporary_close'] != null
        ? InhouseTemporaryClose.fromJson(json['inhouse_temporary_close'])
        : null;
    inhouseVacationAdd = json['inhouse_vacation_add'] != null
        ? InhouseVacationAdd.fromJson(json['inhouse_vacation_add'])
        : null;
    mapApiStatus = json['map_api_status'] != null
        ? int.parse(json['map_api_status'].toString())
        : null;

    defaultLocation = json['default_location'] != null
        ? DefaultLocation.fromJson(json['default_location'])
        : null;

    userAppVersionControl = json['user_app_version_control'] != null
        ? UserAppVersionControl.fromJson(json['user_app_version_control'])
        : null;
    vendorAppVersionControl = json['seller_app_version_control'] != null
        ? UserAppVersionControl.fromJson(json['seller_app_version_control'])
        : null;

    // companyFavIcon
    companyFavIcon = json['company_fav_icon'] != null
        ? ImageFullUrl.fromJson(json['company_fav_icon'])
        : null;
    primaryColorCode = json['primary_color'];
    secondaryColorCode = json['secondary_color'];
    maintenanceModeData = json['maintenance_mode'] != null
        ? MaintenanceMode.fromJson(json['maintenance_mode'])
        : null;

    customerLogin = json['customer_login'] != null
        ? CustomerLogin.fromJson(json['customer_login'])
        : null;
    customerVerification = json['customer_verification'] != null
        ? CustomerVerification.fromJson(json['customer_verification'])
        : null;
    if (json['refund_day_limit'] != null) {
      refundDayLimit = int.tryParse(json['refund_day_limit'].toString());
    }
    otpResendTime = int.tryParse(json['otp_resend_time'].toString());
    hasLocaldb = json['has_local_db'];
    localMaintenanceMode = json['local_m_mode'];

    blogUrl = json['blog_page'];

    productMaxUnitPriceRange =
        double.tryParse(json['product_max_unit_price_range'].toString());
    productMinUnitPriceRange =
        double.tryParse(json['product_min_unit_price_range'].toString());

    if (json['in_house_shop'] != null) {
      inHouseShop = InHouseShop.fromJson(json['in_house_shop']);
    }
    systemTaxIncludeStatus =
        int.tryParse(json['system_tax_include_status'].toString());
    systemImageFileUploadMaxSize =
        int.tryParse(json['system_image_file_upload_max_size'].toString());
    systemGeneralFileUploadMaxSize =
        int.tryParse(json['system_general_file_upload_max_size'].toString());
    if (json['company_reliability'] != null) {
      companyReliability = <CompanyReliability>[];
      json['company_reliability'].forEach((v) {
        companyReliability!.add(CompanyReliability.fromJson(v));
      });
    }

    metaAppTracking = json['meta_app_tracking'] != null
        ? MetaAppTracking.fromJson(json['meta_app_tracking'])
        : null;
    final Object? sellsInSeveral = json['sells_in_several_countries'];
    sellsInSeveralCountries = sellsInSeveral is bool ? sellsInSeveral : null;
    features =
        json['features'] is Map<String, dynamic> ? json['features'] : const {};
  }

  /// What works in this shop at the moment, by the names its panel has for it.
  Map<String, dynamic> features = const {};

  bool offers(String feature) => features[feature] == true;

  /// The gateways the screens may offer: the storefront's own where the server answered them, and the global list everywhere else
  /// (J-09.4). Every screen that offers a gateway reads THIS and not [paymentMethods], and `storefront_payment_methods_test` fails for a
  /// file that reads the global list directly -- because the checkout keeps the customer's choice as an INDEX into the list it drew, so
  /// one screen reading the narrowed list while another read the global one would start a payment through the wrong gateway.
  List<PaymentMethods>? get offeredPaymentMethods => gateways.offered;

  /// The rule, so a screen can also ask whether this market offers no gateway at all.
  StorefrontGateways<PaymentMethods> get gateways =>
      StorefrontGateways<PaymentMethods>(
        storefrontsEnabled: StorefrontConfig.enabled,
        global: paymentMethods,
        ofTheStorefront: storefrontPaymentMethods,
      );

  /// What an ORDER may be paid with: the gateways above, and after them the ways of paying it later. A wallet top-up and what is left to pay of
  /// an edited order read [offeredPaymentMethods], because neither may be paid later.
  ///
  /// The checkout keeps the customer's choice as an index into this list, so it is one list whatever the order comes to; the sheet that offers
  /// it leaves out the ways the order is too small or too large for ([PayLaterMethod.takes]).
  ///
  /// Where the shop was asked about the basket itself, its answer is the whole list, the empty one included.
  List<PaymentMethods> get checkoutPaymentMethods =>
      waysOfTheBasket?.methods ??
      <PaymentMethods>[
        for (final method in offeredPaymentMethods ?? const <PaymentMethods>[])
          if (!(storefrontPayLaterMethods ?? const <PayLaterMethod>[])
              .any((later) => later.keyName == method.keyName))
            method,
        ...?storefrontPayLaterMethods,
      ];

  /// Whether a way that is the shop's own may be shown for the basket at hand, beside what the settings say of it.
  bool letsTheBasketPayBy(String ownWay) =>
      waysOfTheBasket?.lets(ownWay) ?? true;
}

class BaseUrls {
  String? productImageUrl;
  String? productThumbnailUrl;
  String? digitalProductUrl;
  String? brandImageUrl;
  String? customerImageUrl;
  String? bannerImageUrl;
  String? categoryImageUrl;
  String? reviewImageUrl;
  String? sellerImageUrl;
  String? shopImageUrl;
  String? notificationImageUrl;
  String? deliveryManImageUrl;

  BaseUrls(
      {this.productImageUrl,
      this.productThumbnailUrl,
      this.digitalProductUrl,
      this.brandImageUrl,
      this.customerImageUrl,
      this.bannerImageUrl,
      this.categoryImageUrl,
      this.reviewImageUrl,
      this.sellerImageUrl,
      this.shopImageUrl,
      this.notificationImageUrl,
      this.deliveryManImageUrl});

  BaseUrls.fromJson(Map<String, dynamic> json) {
    productImageUrl = json['product_image_url'];
    productThumbnailUrl = json['product_thumbnail_url'];
    digitalProductUrl = json['digital_product_url'];
    brandImageUrl = json['brand_image_url'];
    customerImageUrl = json['customer_image_url'];
    bannerImageUrl = json['banner_image_url'];
    categoryImageUrl = json['category_image_url'];
    reviewImageUrl = json['review_image_url'];
    sellerImageUrl = json['seller_image_url'];
    shopImageUrl = json['shop_image_url'];
    notificationImageUrl = json['notification_image_url'];
    deliveryManImageUrl = json['delivery_man_image_url'];
  }
}

class StaticUrls {
  String? contactUs;
  String? brands;
  String? categories;
  String? customerAccount;

  StaticUrls(
      {this.contactUs, this.brands, this.categories, this.customerAccount});

  StaticUrls.fromJson(Map<String, dynamic> json) {
    contactUs = json['contact_us'];
    brands = json['brands'];
    categories = json['categories'];
    customerAccount = json['customer_account'];
  }
}

class Faq {
  int? id;
  String? question;
  String? answer;
  int? ranking;
  int? status;
  String? createdAt;
  String? updatedAt;

  Faq(
      {this.id,
      this.question,
      this.answer,
      this.ranking,
      this.status,
      this.createdAt,
      this.updatedAt});

  Faq.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    question = json['question'];
    answer = json['answer'];
    ranking = json['ranking'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }
}

class RefundPolicy {
  int? status;
  String? content;

  RefundPolicy({this.status, this.content});

  RefundPolicy.fromJson(Map<String, dynamic> json) {
    if (json['status'] != null) {
      try {
        status = json['status'];
      } catch (e) {
        status = int.parse(json['status'].toString());
      }
    }

    content = json['content'];
  }
}

class CurrencyList {
  int? id;
  String? name;
  String? symbol;
  String? code;
  bool? status;
  double? exchangeRate;
  String? createdAt;
  String? updatedAt;

  CurrencyList(
      {this.id,
      this.name,
      this.symbol,
      this.code,
      this.status,
      this.exchangeRate,
      this.createdAt,
      this.updatedAt});

  CurrencyList.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    symbol = json['symbol'];
    code = json['code'];

    // Fix for Syrian Pound symbol displaying as "ل." from backend
    if (code?.toUpperCase() == 'SYP') {
      symbol = 'ل.س';
    }

    if (json['status'] != null) {
      status = json['status'] == 1 ||
          json['status'] == true ||
          json['status'] == '1' ||
          json['status'].toString().toLowerCase() == 'true';
    } else {
      status = true;
    }
    if (json['exchange_rate'] != null) {
      try {
        exchangeRate = json['exchange_rate'].toDouble();
      } catch (e) {
        exchangeRate = double.parse(json['exchange_rate'].toString());
      }
    }

    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }
}

class Language {
  String? code;
  String? name;

  Language({this.code, this.name});

  Language.fromJson(Map<String, dynamic> json) {
    code = json['code'];
    name = json['name'];
  }
}

class ColorsModel {
  int? id;
  String? name;
  String? code;
  String? createdAt;
  String? updatedAt;

  ColorsModel({this.id, this.name, this.code, this.createdAt, this.updatedAt});

  ColorsModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    code = json['code'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }
}

class SocialLogin {
  String? loginMedium;
  bool? status;

  SocialLogin({this.loginMedium, this.status});

  SocialLogin.fromJson(Map<String, dynamic> json) {
    loginMedium = json['login_medium'];
    status = json['status'];
  }
}

class Announcement {
  String? status;
  String? color;
  String? textColor;
  String? announcement;

  Announcement({this.status, this.color, this.textColor, this.announcement});

  Announcement.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    color = json['color'];
    textColor = json['text_color'];
    announcement = json['announcement'];
  }
}

class PaymentMethods {
  String? keyName;
  AdditionalDatas? additionalDatas;

  /// Where its mark is, for a gateway that has no picture of its own in the shop.
  String? logoUrl;

  /// Whether the shop marks it for a customer who has chosen none.
  bool isDefault = false;

  /// What can be paid with through it, as the shop names it. Empty where the shop does not say.
  List<String> kinds = const <String>[];

  /// What choosing it means, in one sentence of the shop.
  String? text;

  /// Whether the shop may have plans of it to choose between.
  bool hasPlans = false;

  /// Whether it is a wallet of the customer's and nothing else.
  bool get isAWallet => kinds.length == 1 && kinds.single == 'mobile_wallet';

  PaymentMethods({this.keyName, this.additionalDatas});

  PaymentMethods.fromJson(Map<String, dynamic> json) {
    keyName = json['key_name'];
    logoUrl = json['logo_url']?.toString();
    isDefault = json['is_default'] == true;
    kinds = <String>[
      for (final dynamic kind in json['kinds'] as List? ?? const []) '$kind'
    ];
    text = json['text']?.toString();
    hasPlans = json['has_plans'] == true;
    additionalDatas = json['additional_datas'] != null
        ? AdditionalDatas.fromJson(json['additional_datas'])
        : null;
  }
}

/// A way of paying later the market offers, and the orders its provider takes it for: from [minimum] to [maximum] of [currency] (D2-09).
class PayLaterMethod extends PaymentMethods {
  final String currency;
  final double? minimum;
  final double? maximum;

  PayLaterMethod.fromJson(super.json)
      : currency = '${json['currency'] ?? ''}',
        minimum = double.tryParse('${json['minimum']}'),
        maximum = double.tryParse('${json['maximum']}'),
        super.fromJson();

  /// Whether an order that comes to [amount] in [currency] may be paid with it. Not when the app cannot say what the order comes to in that
  /// currency, and not when the server named no two amounts: such a start would be refused.
  bool takes(double? amount) =>
      amount != null &&
      minimum != null &&
      maximum != null &&
      amount >= minimum! &&
      amount <= maximum!;
}

class AdditionalDatas {
  String? gatewayTitle;
  String? gatewayImage;

  AdditionalDatas({this.gatewayTitle, this.gatewayImage});

  AdditionalDatas.fromJson(Map<String, dynamic> json) {
    gatewayTitle = json['gateway_title'];
    gatewayImage = json['gateway_image'];
  }
}

class OfflinePayment {
  String? name;
  String? image;

  OfflinePayment({this.name, this.image});

  OfflinePayment.fromJson(Map<String, dynamic> json) {
    name = json['name'];
    image = json['image'];
  }
}

class PopularTags {
  int? id;
  String? tag;
  String? createdAt;
  String? updatedAt;

  PopularTags({this.id, this.tag, this.createdAt, this.updatedAt});

  PopularTags.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    tag = json['tag'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }
}

class InhouseTemporaryClose {
  bool? status;
  InhouseTemporaryClose({this.status});

  InhouseTemporaryClose.fromJson(Map<String, dynamic> json) {
    status = '${json['status']}'.contains('1') || json['status'] == true;
  }
}

class InhouseVacationAdd {
  bool? status;
  DateTime? vacationStartDate;
  DateTime? vacationEndDate;
  VacationDurationType? vacationDurationType;
  String? vacationNote;

  InhouseVacationAdd({
    this.status,
    this.vacationStartDate,
    this.vacationEndDate,
    this.vacationNote,
    this.vacationDurationType,
  });

  InhouseVacationAdd.fromJson(Map<String, dynamic> json) {
    status = '${json['status']}'.contains('1');
    vacationStartDate =
        DateTime.tryParse(json['vacation_start_date'].toString());
    vacationEndDate = DateTime.tryParse(json['vacation_end_date'].toString());
    vacationNote = json['vacation_note'];
    if (json['vacation_duration_type'] != null) {
      vacationDurationType =
          VacationDurationType.fromJson(json['vacation_duration_type']);
    }
  }
}

class DefaultLocation {
  String? lat;
  String? lng;

  DefaultLocation({this.lat, this.lng});

  DefaultLocation.fromJson(Map<String, dynamic> json) {
    lat = json['lat'];
    lng = json['lng'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['lat'] = lat;
    data['lng'] = lng;
    return data;
  }
}

class UserAppVersionControl {
  ForAndroid? forAndroid;
  ForAndroid? forIos;

  UserAppVersionControl({this.forAndroid, this.forIos});

  UserAppVersionControl.fromJson(Map<String, dynamic> json) {
    forAndroid = json['for_android'] != null
        ? ForAndroid.fromJson(json['for_android'])
        : null;
    forIos =
        json['for_ios'] != null ? ForAndroid.fromJson(json['for_ios']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (forAndroid != null) {
      data['for_android'] = forAndroid!.toJson();
    }
    if (forIos != null) {
      data['for_ios'] = forIos!.toJson();
    }
    return data;
  }
}

class ForAndroid {
  int? status;
  String? version;
  String? link;

  ForAndroid({this.status, this.version, this.link});

  ForAndroid.fromJson(Map<String, dynamic> json) {
    status = int.parse(json['status'].toString());
    version = json['version'];
    link = json['link'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['status'] = status;
    data['version'] = version;
    data['link'] = link;
    return data;
  }
}

class MaintenanceMode {
  int? maintenanceStatus;
  SelectedMaintenanceSystem? selectedMaintenanceSystem;
  MaintenanceMessages? maintenanceMessages;
  MaintenanceTypeAndDuration? maintenanceTypeAndDuration;

  MaintenanceMode(
      {this.maintenanceStatus,
      this.selectedMaintenanceSystem,
      this.maintenanceMessages,
      this.maintenanceTypeAndDuration});

  MaintenanceMode.fromJson(Map<String, dynamic> json) {
    maintenanceStatus = int.tryParse(json['maintenance_status'].toString());
    // A shop that never set these sends an empty list where the others send a map.
    selectedMaintenanceSystem =
        json['selected_maintenance_system'] is Map<String, dynamic>
            ? SelectedMaintenanceSystem.fromJson(
                json['selected_maintenance_system'])
            : null;
    maintenanceMessages = json['maintenance_messages'] is Map<String, dynamic>
        ? MaintenanceMessages.fromJson(json['maintenance_messages'])
        : null;

    maintenanceTypeAndDuration =
        json['maintenance_type_and_duration'] is Map<String, dynamic>
            ? MaintenanceTypeAndDuration.fromJson(
                json['maintenance_type_and_duration'])
            : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['maintenance_status'] = maintenanceStatus;
    if (selectedMaintenanceSystem != null) {
      data['selected_maintenance_system'] = selectedMaintenanceSystem!.toJson();
    }
    if (maintenanceMessages != null) {
      data['maintenance_messages'] = maintenanceMessages!.toJson();
    }
    if (maintenanceTypeAndDuration != null) {
      data['maintenance_type_and_duration'] =
          maintenanceTypeAndDuration!.toJson();
    }
    return data;
  }
}

class SelectedMaintenanceSystem {
  int? branchPanel;
  int? customerApp;
  int? webApp;
  int? deliverymanApp;

  SelectedMaintenanceSystem(
      {this.branchPanel, this.customerApp, this.webApp, this.deliverymanApp});

  SelectedMaintenanceSystem.fromJson(Map<String, dynamic> json) {
    customerApp = int.tryParse(json['user_app'].toString());
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['branch_panel'] = branchPanel;
    data['customer_app'] = customerApp;
    data['web_app'] = webApp;
    data['deliveryman_app'] = deliverymanApp;
    return data;
  }
}

class MaintenanceMessages {
  int? businessNumber;
  int? businessEmail;
  String? maintenanceMessage;
  String? messageBody;

  MaintenanceMessages(
      {this.businessNumber,
      this.businessEmail,
      this.maintenanceMessage,
      this.messageBody});

  MaintenanceMessages.fromJson(Map<String, dynamic> json) {
    businessNumber = json['business_number'];
    businessEmail = json['business_email'];
    maintenanceMessage = json['maintenance_message'];
    messageBody = json['message_body'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['business_number'] = businessNumber;
    data['business_email'] = businessEmail;
    data['maintenance_message'] = maintenanceMessage;
    data['message_body'] = messageBody;
    return data;
  }
}

class MaintenanceTypeAndDuration {
  String? _maintenanceDuration;
  String? _startDate;
  String? _endDate;

  MaintenanceTypeAndDuration(
      {String? maintenanceDuration, String? startDate, String? endDate}) {
    if (maintenanceDuration != null) {
      _maintenanceDuration = maintenanceDuration;
    }
    if (startDate != null) {
      _startDate = startDate;
    }
    if (endDate != null) {
      _endDate = endDate;
    }
  }

  String? get maintenanceDuration => _maintenanceDuration;
  set setMaintenanceDuration(String? maintenanceDuration) =>
      _maintenanceDuration = maintenanceDuration;
  String? get startDate => _startDate;
  set setStartDate(String? startDate) => _startDate = startDate;
  String? get setEndDate => _endDate;
  set endDate(String? endDate) => _endDate = endDate;

  MaintenanceTypeAndDuration.fromJson(Map<String, dynamic> json) {
    _maintenanceDuration = json['maintenance_duration'];
    _startDate = json['start_date'];
    _endDate = json['end_date'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['maintenance_duration'] = _maintenanceDuration;
    data['start_date'] = _startDate;
    data['end_date'] = _endDate;
    return data;
  }
}

class CustomerLogin {
  LoginOption? loginOption;
  SocialMediaLoginOptions? socialMediaLoginOptions;

  CustomerLogin({this.loginOption, this.socialMediaLoginOptions});

  CustomerLogin.fromJson(Map<String, dynamic> json) {
    loginOption = json['login_option'] != null
        ? LoginOption.fromJson(json['login_option'])
        : null;
    socialMediaLoginOptions = json['social_media_login_options'] != null
        ? SocialMediaLoginOptions.fromJson(json['social_media_login_options'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (loginOption != null) {
      data['login_option'] = loginOption!.toJson();
    }
    if (socialMediaLoginOptions != null) {
      data['social_media_login_options'] = socialMediaLoginOptions!.toJson();
    }
    return data;
  }
}

class LoginOption {
  int? manualLogin;
  int? otpLogin;
  int? socialMediaLogin;

  LoginOption({this.manualLogin, this.otpLogin, this.socialMediaLogin});

  LoginOption.fromJson(Map<String, dynamic> json) {
    manualLogin = int.tryParse(json['manual_login'].toString());
    otpLogin = int.tryParse(json['otp_login'].toString());
    socialMediaLogin = int.tryParse(json['social_login'].toString());
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['manual_login'] = manualLogin;
    data['otp_login'] = otpLogin;
    data['social_media_login'] = socialMediaLogin;
    return data;
  }
}

class SocialMediaLoginOptions {
  int? google;
  int? facebook;
  int? apple;

  SocialMediaLoginOptions({this.google, this.facebook, this.apple});

  SocialMediaLoginOptions.fromJson(Map<String, dynamic> json) {
    google = int.tryParse(json['google'].toString());
    facebook = int.tryParse(json['facebook'].toString());
    apple = int.tryParse(json['apple'].toString());
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['google'] = google;
    data['facebook'] = facebook;
    data['apple'] = apple;
    return data;
  }
}

class CustomerVerification {
  int? status;
  int? phone;
  int? email;
  int? firebase;

  CustomerVerification({this.status, this.phone, this.email, this.firebase});

  CustomerVerification.fromJson(Map<String, dynamic> json) {
    status = int.tryParse(json['status'].toString());
    phone = int.tryParse(json['phone'].toString());
    email = int.tryParse(json['email'].toString());
    firebase = int.tryParse(json['firebase'].toString());
  }

  /// What a customer who signs in is asked to confirm, by the rule of the shop: while telephone numbers are confirmed, an address is not.
  String? askedAtSignIn(
      {required bool isPhoneVerified, required bool isMailVerified}) {
    if (phone == 1) return isPhoneVerified ? null : 'phone';

    return email == 1 && !isMailVerified ? 'email' : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['status'] = status;
    data['phone'] = phone;
    data['email'] = email;
    data['firebase'] = firebase;
    return data;
  }
}

class InHouseShop {
  final int? id;
  final int? sellerId;
  final String? authorType;
  final String? name;
  final String? slug;
  final String? contact;
  final String? address;
  final String? image;
  final String? imageStorageType;
  final String? banner;
  final String? bannerStorageType;
  final String? offerBanner;
  final String? offerBannerStorageType;
  final String? bottomBanner;
  final String? bottomBannerStorageType;
  final int? vacationDurationType;
  final String? vacationStartDate;
  final String? vacationEndDate;
  final String? vacationNote;
  final bool? vacationStatus;
  final bool? temporaryClose;
  final String? updatedAt;
  final String? createdAt;

  final ImageFullUrl? imageFullUrl;
  final ImageFullUrl? bannerFullUrl;
  final ImageFullUrl? offerBannerFullUrl;
  final ImageFullUrl? bottomBannerFullUrl;
  final ImageFullUrl? tinCertificateFullUrl;

  InHouseShop({
    this.id,
    this.sellerId,
    this.authorType,
    this.name,
    this.slug,
    this.contact,
    this.address,
    this.image,
    this.imageStorageType,
    this.banner,
    this.bannerStorageType,
    this.offerBanner,
    this.offerBannerStorageType,
    this.bottomBanner,
    this.bottomBannerStorageType,
    this.vacationDurationType,
    this.vacationStartDate,
    this.vacationEndDate,
    this.vacationNote,
    this.vacationStatus,
    this.temporaryClose,
    this.updatedAt,
    this.createdAt,
    this.imageFullUrl,
    this.bannerFullUrl,
    this.offerBannerFullUrl,
    this.bottomBannerFullUrl,
    this.tinCertificateFullUrl,
  });

  factory InHouseShop.fromJson(Map<String, dynamic> json) => InHouseShop(
        id: json['id'],
        sellerId: json['seller_id'],
        authorType: json['author_type'],
        name: json['name'],
        slug: json['slug'],
        contact: json['contact'],
        address: json['address'],
        image: json['image'],
        imageStorageType: json['image_storage_type'],
        banner: json['banner'],
        bannerStorageType: json['banner_storage_type'],
        offerBanner: json['offer_banner'],
        offerBannerStorageType: json['offer_banner_storage_type'],
        bottomBanner: json['bottom_banner'],
        bottomBannerStorageType: json['bottom_banner_storage_type'],
        vacationDurationType:
            int.tryParse(json['vacation_duration_type'].toString()),
        vacationStartDate: json['vacation_start_date'],
        vacationEndDate: json['vacation_end_date'],
        vacationNote: json['vacation_note'],
        vacationStatus: json['vacation_status'],
        temporaryClose: json['temporary_close'],
        updatedAt: json['updated_at'],
        createdAt: json['created_at'],
        imageFullUrl: json['image_full_url'] != null
            ? ImageFullUrl.fromJson(json['image_full_url'])
            : null,
        bannerFullUrl: json['banner_full_url'] != null
            ? ImageFullUrl.fromJson(json['banner_full_url'])
            : null,
        offerBannerFullUrl: json['offer_banner_full_url'] != null
            ? ImageFullUrl.fromJson(json['offer_banner_full_url'])
            : null,
        bottomBannerFullUrl: json['bottom_banner_full_url'] != null
            ? ImageFullUrl.fromJson(json['bottom_banner_full_url'])
            : null,
        tinCertificateFullUrl: json['tin_certificate_full_url'] != null
            ? ImageFullUrl.fromJson(json['tin_certificate_full_url'])
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'seller_id': sellerId,
        'author_type': authorType,
        'name': name,
        'slug': slug,
        'contact': contact,
        'address': address,
        'image': image,
        'image_storage_type': imageStorageType,
        'banner': banner,
        'banner_storage_type': bannerStorageType,
        'offer_banner': offerBanner,
        'offer_banner_storage_type': offerBannerStorageType,
        'bottom_banner': bottomBanner,
        'bottom_banner_storage_type': bottomBannerStorageType,
        'vacation_duration_type': vacationDurationType,
        'vacation_start_date': vacationStartDate,
        'vacation_end_date': vacationEndDate,
        'vacation_note': vacationNote,
        'vacation_status': vacationStatus,
        'temporary_close': temporaryClose,
        'updated_at': updatedAt,
        'created_at': createdAt,
        'image_full_url': imageFullUrl?.toJson(),
        'banner_full_url': bannerFullUrl?.toJson(),
        'offer_banner_full_url': offerBannerFullUrl?.toJson(),
        'bottom_banner_full_url': bottomBannerFullUrl?.toJson(),
        'tin_certificate_full_url': tinCertificateFullUrl?.toJson(),
      };
}

class CompanyReliability {
  String? item;
  String? title;
  int? status;
  ImageFullUrl? imageFullUrl;

  CompanyReliability({this.item, this.title, this.status, this.imageFullUrl});

  CompanyReliability.fromJson(Map<String, dynamic> json) {
    item = json['item'];
    title = json['title'];
    status = int.tryParse(json['status'].toString());
    imageFullUrl = json['image_full_url'] != null
        ? ImageFullUrl.fromJson(json['image_full_url'])
        : null;
  }
}

// في نهاية ملف config_model.dart أو في ملف منفصل

class MetaAppTracking {
  MetaAppTrackingPlatform? android;
  MetaAppTrackingPlatform? ios;

  MetaAppTracking({this.android, this.ios});

  MetaAppTracking.fromJson(Map<String, dynamic> json) {
    android = json['android'] != null
        ? MetaAppTrackingPlatform.fromJson(json['android'])
        : null;
    ios = json['ios'] != null
        ? MetaAppTrackingPlatform.fromJson(json['ios'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (android != null) data['android'] = android!.toJson();
    if (ios != null) data['ios'] = ios!.toJson();
    return data;
  }
}

class MetaAppTrackingPlatform {
  bool? enabled;
  String? metaAppId;
  String? clientToken;
  String? packageName;
  String? bundleId;
  MetaAppTrackingEvents? events;

  MetaAppTrackingPlatform({
    this.enabled,
    this.metaAppId,
    this.clientToken,
    this.packageName,
    this.bundleId,
    this.events,
  });

  MetaAppTrackingPlatform.fromJson(Map<String, dynamic> json) {
    enabled = json['enabled'];
    metaAppId = json['meta_app_id'];
    clientToken = json['client_token'];
    packageName = json['package_name'];
    bundleId = json['bundle_id'];
    events = json['events'] != null
        ? MetaAppTrackingEvents.fromJson(json['events'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['enabled'] = enabled;
    data['meta_app_id'] = metaAppId;
    data['client_token'] = clientToken;
    data['package_name'] = packageName;
    data['bundle_id'] = bundleId;
    if (events != null) data['events'] = events!.toJson();
    return data;
  }
}

class MetaAppTrackingEvents {
  bool? appOpen;
  bool? completeRegistration;
  bool? search;
  bool? viewContent;
  bool? addToCart;
  bool? initiateCheckout;
  bool? purchase;

  MetaAppTrackingEvents({
    this.appOpen,
    this.completeRegistration,
    this.search,
    this.viewContent,
    this.addToCart,
    this.initiateCheckout,
    this.purchase,
  });

  MetaAppTrackingEvents.fromJson(Map<String, dynamic> json) {
    appOpen = json['app_open'];
    completeRegistration = json['complete_registration'];
    search = json['search'];
    viewContent = json['view_content'];
    addToCart = json['add_to_cart'];
    initiateCheckout = json['initiate_checkout'];
    purchase = json['purchase'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['app_open'] = appOpen;
    data['complete_registration'] = completeRegistration;
    data['search'] = search;
    data['view_content'] = viewContent;
    data['add_to_cart'] = addToCart;
    data['initiate_checkout'] = initiateCheckout;
    data['purchase'] = purchase;
    return data;
  }
}
