import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A file the app cannot show: what it is called, and a way to keep it on the phone.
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

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final details = context.watch<ProductDetailsController>();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const LavkooMark(icon: Icons.insert_drive_file_outlined),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(getTranslated('download_preview_file', context) ?? '',
                style: textBold.copyWith(fontSize: 16, color: palette.text)),
            Text(widget.file,
                textDirection: directionOf(widget.file),
                style: textRegular.copyWith(
                    fontSize: 14, height: 1.5, color: palette.mutedText)),
          ]),
        ),
      ]),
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
