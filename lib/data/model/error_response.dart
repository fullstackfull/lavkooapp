class ErrorResponse {
  List<Errors>? errors;

  ErrorResponse({this.errors});

  ErrorResponse.fromJson(Map<String, dynamic> json) {
    // The server writes its refusals as a list, as one refusal alone, as an empty map, or by the field each of them is about.
    final Object? refusals = json['errors'];
    if (refusals == null) return;
    if (refusals is Map && refusals.values.every((said) => said is List)) {
      errors = <Errors>[
        for (final MapEntry(key: field, value: said) in refusals.entries)
          Errors(code: '$field', message: (said as List).firstOrNull?.toString())
      ];
      return;
    }
    errors = <Errors>[
      for (final refusal in refusals is List ? refusals : [refusals])
        if (refusal is Map && refusal.isNotEmpty)
          Errors.fromJson(Map<String, dynamic>.from(refusal))
    ];
  }

  /// The first reason the shop gave, for whoever shows an error as it came. Empty where it gave none.
  @override
  String toString() =>
      errors
          ?.map((refusal) => refusal.message?.trim() ?? '')
          .firstWhere((reason) => reason.isNotEmpty, orElse: () => '') ??
      '';
}

class Errors {
  String? code;
  String? message;

  Errors({this.code, this.message});

  Errors.fromJson(Map<String, dynamic> json) {
    code = json['code']?.toString();
    message = json['message']?.toString();
  }

}

