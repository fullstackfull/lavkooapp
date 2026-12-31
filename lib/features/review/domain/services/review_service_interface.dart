import 'dart:io';
import 'package:syriapharmacy/features/review/domain/models/review_body.dart';
import 'package:syriapharmacy/features/review/domain/models/review_sort.dart';

abstract class ReviewServiceInterface {
  Future<dynamic> submitReview(
      ReviewBody reviewBody, List<File> files, bool update);

  Future<dynamic> get(String id,
      {int offset = 1, int limit = 10, ReviewSort sort = ReviewSort.newest});

  Future<dynamic> getOrderWiseReview(String productID, String orderId);

  Future<dynamic> deleteOrderWiseReviewImage(String id, String name);

  Future<dynamic> getDeliveryManReview(String orderId);

  Future<dynamic> submitDeliveryManReview(
      String orderId, String comment, String rating);
}
