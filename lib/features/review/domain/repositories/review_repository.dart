import 'dart:developer';

import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'dart:io';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/data/datasource/remote/upload.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/review/domain/models/review_body.dart';
import 'package:syriapharmacy/features/review/domain/repositories/review_repository_interface.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class ReviewRepository implements ReviewRepositoryInterface {
  final DioClient dioClient;
  ReviewRepository({required this.dioClient});

  @override
  Future<ApiResponseModel> get(String productID,
      {int offset = 1, int limit = 10}) async {
    try {
      final response = await dioClient.get(
          '${AppConstants.productReviewUri}$productID?limit=$limit&offset=$offset');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<http.StreamedResponse> submitReview(
      ReviewBody reviewBody, List<File> files, bool update) async {
    http.MultipartRequest request = http.MultipartRequest(
        'POST',
        Uri.parse(update
            ? '${AppConstants.baseUrl}${AppConstants.updateOrderWiseReview}'
            : '${AppConstants.baseUrl}${AppConstants.submitReviewUri}'));
    request.headers.addAll(<String, String>{
      'Authorization':
          'Bearer ${Provider.of<AuthController>(Get.context!, listen: false).getUserToken()}'
    });
    request.headers.addAll(dioClient.uploadHeaders);
    for (int index = 0; index < files.length; index++) {
      if (files[index].path.isNotEmpty) {
        request.files.add(http.MultipartFile(
          'fileUpload[$index]',
          files[index].readAsBytes().asStream(),
          files[index].lengthSync(),
          filename: files[index].path.split('/').last,
        ));
      }
    }
    if (update) {
      request.fields.addAll(<String, String>{
        "id": reviewBody.id!,
        "order_id": reviewBody.orderId!,
        'product_id': reviewBody.productId!,
        'comment': reviewBody.comment!,
        '_method': "put",
        'rating': reviewBody.rating!
      });
    } else {
      request.fields.addAll(<String, String>{
        // No fabricated fallback: a missing order id must fail eligibility, not
        // attach the review to someone else's order.
        "order_id": reviewBody.orderId ?? '',
        'product_id': reviewBody.productId!,
        'comment': reviewBody.comment!,
        'rating': reviewBody.rating!
      });
    }

    log("Here is Body==> ${request.fields.toString()}===>");
    http.StreamedResponse response = await Upload.send(request);
    log("Here is Body==> ${request.fields.toString()}===> ${response.statusCode}/${response.stream.asBroadcastStream()}");
    return response;
  }

  @override
  Future<ApiResponseModel> getOrderWiseReview(
      String productID, String orderId) async {
    try {
      final response = await dioClient
          .get("${AppConstants.getOrderWiseReview}$productID/$orderId");
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> deleteOrderWiseReviewImage(
      String id, String name) async {
    try {
      final response = await dioClient.post(
          AppConstants.deleteOrderWiseReviewImage,
          data: {"id": id, "name": name, "_method": "delete"});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getDeliveryManReview(String orderId) async {
    try {
      final response =
          await dioClient.get("${AppConstants.getDeliveryManReview}$orderId");
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> submitDeliveryManReview(
      String orderId, String comment, String rating) async {
    try {
      final response = await dioClient.post(
        '${AppConstants.submitDeliveryManReview}$orderId',
        data: {
          'comment': comment,
          'rating': rating,
        },
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future add(value) {
    // TODO: implement add
    throw UnimplementedError();
  }

  @override
  Future delete(int id) {
    // TODO: implement delete
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset = 1}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }
}
