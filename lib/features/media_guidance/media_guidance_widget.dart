import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/media_guidance/media_specifications.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The line under an upload field: its best size, its shape, the formats and the weight it takes. [otherwise] stands there until the server has said.
class MediaGuidanceWidget extends StatefulWidget {
  const MediaGuidanceWidget(
      {super.key,
      required this.of,
      this.otherwise,
      this.style,
      this.textAlign});

  final String of;
  final String? otherwise;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  State<MediaGuidanceWidget> createState() => _MediaGuidanceWidgetState();
}

class _MediaGuidanceWidgetState extends State<MediaGuidanceWidget> {
  static const Map<String, String> _written = <String, String>{
    'targz': 'TAR.GZ'
  };
  static const int _formatsNamed = 6;

  @override
  void initState() {
    super.initState();
    MediaSpecifications.ask();
  }

  String _words(BuildContext context, MediaSpecification fits) {
    final List<String> formats = <String>[
      for (final String format in fits.formats)
        if (!(format == 'jpeg' && fits.formats.contains('jpg')))
          _written[format] ?? format.toUpperCase(),
    ];
    final int? kb = fits.largestKb;

    return <String>[
      if (fits.width != null && fits.height != null)
        '${getTranslated('best_size', context)}: \u2066${fits.width} × ${fits.height}\u2069 ${getTranslated('pixels', context)}'
            '${fits.ratio == null ? '' : ' (\u2066${fits.ratio}\u2069)'}',
      if (formats.isNotEmpty)
        '${getTranslated('file_types', context)}: \u2066${formats.take(_formatsNamed).join(', ')}${formats.length > _formatsNamed ? '…' : ''}\u2069',
      if (kb != null)
        '${getTranslated('at_most', context)} ${kb < 1024 ? '\u2066$kb KB\u2069' : '${(kb / 1024).toStringAsFixed(kb % 1024 == 0 ? 0 : 1)} ${getTranslated('mb', context)}'}',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<Map<String, MediaSpecification>>(
        valueListenable: MediaSpecifications.table,
        builder:
            (BuildContext context, Map<String, MediaSpecification> table, _) {
          final MediaSpecification? fits = table[widget.of];
          final String words =
              fits == null ? widget.otherwise ?? '' : _words(context, fits);

          return words.isEmpty
              ? const SizedBox.shrink()
              : Text(
                  words,
                  textAlign: widget.textAlign,
                  style: widget.style ??
                      textRegular.copyWith(
                          fontSize: 12.5,
                          height: 1.5,
                          color: LavkooLook.of(context).palette.mutedText),
                );
        },
      );
}
