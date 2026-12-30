import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Sends the forms that carry files. A phone that reaches nobody gives an answer here as every other request does: thrown instead, or never given,
/// it left the button that was pressed turning for as long as the page stood.
abstract final class Upload {
  /// The status of a form that reached nobody. No server of ours answers with it.
  static const int unreachable = 599;

  /// How long an answer is waited for: a minute, and a second more for every twenty kilobytes, which a slow network needs to carry them.
  static Duration patienceWith(http.BaseRequest form) =>
      Duration(seconds: 60 + (form.contentLength ?? 0) ~/ 20000);

  static Future<http.StreamedResponse> send(
      http.MultipartRequest request) async {
    try {
      return await request.send().timeout(patienceWith(request));
    } on http.ClientException {
      return _nobody(request);
    } on IOException {
      return _nobody(request);
    } on TimeoutException {
      return _nobody(request);
    }
  }

  /// Whether the shop refused the form because of this field of it.
  static bool isRefusedFor(String field, String answer) {
    try {
      return switch (jsonDecode(answer)) {
        {'errors': final List<dynamic> faults} => faults.any((fault) =>
            fault is Map &&
            (fault['error_code'] == field || fault['code'] == field)),
        _ => false,
      };
    } on FormatException {
      return false;
    }
  }

  static http.StreamedResponse _nobody(http.MultipartRequest request) =>
      http.StreamedResponse(const Stream<List<int>>.empty(), unreachable,
          request: request);

  /// What the shop said, which it writes as a sentence alone, as a message or as a list of errors; null where it said none, or answered with a page.
  static String? sentenceIn(String answer) {
    try {
      return switch (jsonDecode(answer)) {
        final String sentence => sentence,
        {'message': final String sentence} => sentence,
        {'errors': [{'message': final String sentence}, ...]} => sentence,
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }
}
