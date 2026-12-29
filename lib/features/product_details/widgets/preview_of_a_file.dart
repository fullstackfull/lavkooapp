import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A file the app does not show: a sheet of paper with the kind of file on it, what it is called, and a way to keep it on the phone.
class PreviewOfAFile extends StatefulWidget {
  const PreviewOfAFile({super.key, required this.url, required this.file});

  final String url;
  final String file;

  @override
  State<PreviewOfAFile> createState() => _PreviewOfAFileState();
}

class _PreviewOfAFileState extends State<PreviewOfAFile> {
  static const String _port = 'downloader_send_port';
  final ReceivePort _news = ReceivePort();

  @override
  void initState() {
    super.initState();
    IsolateNameServer.registerPortWithName(_news.sendPort, _port);
    FlutterDownloader.registerCallback(_tell);
  }

  @override
  void dispose() {
    IsolateNameServer.removePortNameMapping(_port);
    _news.close();
    super.dispose();
  }

  @pragma('vm:entry-point')
  static void _tell(String id, int status, int progress) =>
      IsolateNameServer.lookupPortByName(_port)?.send([id, status, progress]);

  String get _kind =>
      widget.file.contains('.') ? widget.file.split('.').last : '';

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final details = context.watch<ProductDetailsController>();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(child: _Paper(_kind)),
      const SizedBox(height: 14),
      Text(widget.file,
          textAlign: TextAlign.center,
          textDirection: directionOf(widget.file),
          style: textBold.copyWith(fontSize: 16, color: palette.text)),
      const SizedBox(height: 2),
      Text(getTranslated('download_preview_file', context) ?? '',
          textAlign: TextAlign.center,
          style: textRegular.copyWith(
              fontSize: 14, height: 1.5, color: palette.mutedText)),
      const SizedBox(height: 18),
      CustomButton(
        isLoading: details.isDownloadLoading,
        buttonText: getTranslated('download_now', context),
        onTap: () =>
            details.previewDownload(url: widget.url, fileName: widget.file),
      ),
    ]);
  }
}

class _Paper extends StatelessWidget {
  const _Paper(this.kind);

  final String kind;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return SizedBox(
      width: 104,
      height: 132,
      child: CustomPaint(
        painter: _PaperPainter(look),
        child: Align(
          alignment: const Alignment(0, -.1),
          child: LavkooWholeWords(Text(kind,
              maxLines: 1, style: look.figure(26, color: look.palette.text))),
        ),
      ),
    );
  }
}

/// A sheet with one corner turned down and three lines at its foot.
class _PaperPainter extends CustomPainter {
  const _PaperPainter(this.look);

  final LavkooLook look;

  static const double _corner = 28;
  static const double _round = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final garden = look.garden;
    final sheet = Path()
      ..moveTo(_round, 0)
      ..lineTo(size.width - _corner, 0)
      ..lineTo(size.width, _corner)
      ..lineTo(size.width, size.height - _round)
      ..quadraticBezierTo(
          size.width, size.height, size.width - _round, size.height)
      ..lineTo(_round, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - _round)
      ..lineTo(0, _round)
      ..quadraticBezierTo(0, 0, _round, 0)
      ..close();
    final turned = Path()
      ..moveTo(size.width - _corner, 0)
      ..lineTo(size.width, _corner)
      ..lineTo(size.width - _corner + 6, _corner)
      ..quadraticBezierTo(
          size.width - _corner, _corner, size.width - _corner, _corner - 6)
      ..close();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.2
      ..color = garden.strongLine;

    canvas
      ..drawPath(sheet, Paint()..color = garden.fill)
      ..drawPath(sheet, line)
      ..drawPath(turned, Paint()..color = garden.sand);
    for (final (row, share) in const [1.0, .8, .55].indexed) {
      final height = size.height - 40 + row * 10;
      canvas.drawLine(Offset(20, height),
          Offset(20 + (size.width - 40) * share, height), line);
    }
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.look != look;
}
