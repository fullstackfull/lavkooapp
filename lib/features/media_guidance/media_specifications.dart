import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// What fits one upload field, as the server's own rules state it.
class MediaSpecification {
  const MediaSpecification({
    this.width,
    this.height,
    this.ratio,
    this.largestKb,
    this.formats = const <String>[],
  });

  factory MediaSpecification.fromJson(Map<String, dynamic> json) =>
      MediaSpecification(
        width: (json['width'] as num?)?.toInt(),
        height: (json['height'] as num?)?.toInt(),
        ratio: json['ratio'] as String?,
        largestKb: (json['largest_kb'] as num?)?.toInt(),
        formats: <String>[
          for (final Object? format
              in (json['formats'] as List<dynamic>? ?? const <dynamic>[]))
            '$format'
        ],
      );

  final int? width;
  final int? height;
  final String? ratio;
  final int? largestKb;
  final List<String> formats;
}

/// The table of [MediaSpecification]s, asked for once, when the first upload field is on the screen.
///
/// A server that does not know the address yet answers nothing, and every field keeps the words it had.
class MediaSpecifications {
  MediaSpecifications._();

  static final ValueNotifier<Map<String, MediaSpecification>> table =
      ValueNotifier<Map<String, MediaSpecification>>(
          const <String, MediaSpecification>{});
  static bool _isAsked = false;

  static Future<void> ask() async {
    if (_isAsked || !sl.isRegistered<DioClient>()) {
      return;
    }
    _isAsked = true;
    try {
      read((await sl<DioClient>().get(AppConstants.mediaSpecificationsUri))
          .data);
    } catch (_) {
      _isAsked = false;
    }
  }

  static void read(Object? answer) {
    final Object? sent = answer is Map ? answer['specifications'] : null;
    if (sent is Map) {
      table.value = <String, MediaSpecification>{
        for (final MapEntry<dynamic, dynamic> entry in sent.entries)
          if (entry.value is Map)
            '${entry.key}': MediaSpecification.fromJson(
                Map<String, dynamic>.from(entry.value as Map)),
      };
    }
  }

  @visibleForTesting
  static void forget() {
    _isAsked = false;
    table.value = const <String, MediaSpecification>{};
  }
}
