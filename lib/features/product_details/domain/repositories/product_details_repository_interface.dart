import 'dart:io';
import 'package:syriapharmacy/interface/repo_interface.dart';

abstract class ProductDetailsRepositoryInterface
    implements RepositoryInterface {
  Future<dynamic> getCount(String productID);
  Future<dynamic> getSharableLink(String productID);
  Future<dynamic> getBoughtTogether(String slug);
  Future<dynamic> getQuestions(int productId, int page);
  Future<dynamic> ask(int productId, String question);
  Future<HttpClientResponse> previewDownload(String url);
}
