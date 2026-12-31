import 'dart:io';

abstract class ProductDetailsServiceInterface{
  Future<dynamic> get(String productID);
  Future<dynamic> getCount(String productID);
  Future<dynamic> getSharableLink(String productID);
  Future<dynamic> getBoughtTogether(String slug);
  Future<dynamic> getQuestions(int productId, int page);
  Future<dynamic> ask(int productId, String question);
  Future<HttpClientResponse> previewDownload(String url);
}
