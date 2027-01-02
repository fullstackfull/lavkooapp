abstract class SplashServiceInterface {
  Future<dynamic> getConfig();
  Future<dynamic> getBusinessPages(String type);
  void initSharedData();
  String getCurrency();
  void setCurrency(String currencyCode);
  void disableIntro();
  bool? showIntro();

  /// What the shop's configuration says about selling in several countries: `StorefrontConfig.hear`.
  void hearWhereTheShopSells(
      {required bool inSeveralCountries, required bool nothingIsShownYet});
}
