class ErrorResponse {
  List<Errors>? errors;

  ErrorResponse({this.errors});

  ErrorResponse.fromJson(Map<String, dynamic> json) {
    // The server writes its refusals as a list, as one refusal alone, or as an empty map.
    final Object? refusals = json['errors'];
    if (refusals == null) return;
    errors = <Errors>[
      for (final refusal in refusals is List ? refusals : [refusals])
        if (refusal is Map && refusal.isNotEmpty)
          Errors.fromJson(Map<String, dynamic>.from(refusal))
    ];
  }

}

class Errors {
  String? code;
  String? message;

  Errors({this.code, this.message});

  Errors.fromJson(Map<String, dynamic> json) {
    code = json['code']?.toString();
    message = json['message'];
  }

}

