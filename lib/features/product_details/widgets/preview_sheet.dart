import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/enums/preview_type.dart';
import 'package:syriapharmacy/features/product_details/widgets/preview_of_a_file.dart';
import 'package:syriapharmacy/features/product_details/widgets/preview_of_a_sound.dart';
import 'package:syriapharmacy/features/product_details/widgets/preview_of_a_video.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// A look into a product that is read, heard or watched, before it is bought. What the app cannot show, or the phone does not open, is
/// offered to be kept.
class PreviewSheet extends StatefulWidget {
  const PreviewSheet._({
    required this.type,
    required this.url,
    required this.name,
    required this.file,
    required this.photo,
  });

  final PreviewType type;
  final String url;
  final String name;
  final String file;
  final String photo;

  static Future<void> open(BuildContext context,
          {required String url,
          required String name,
          required String file,
          required String photo}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PreviewSheet._(
          type: context.read<ProductDetailsController>().getFileType(url),
          url: url,
          name: name,
          file: file,
          photo: photo,
        ),
      );

  @override
  State<PreviewSheet> createState() => _PreviewSheetState();
}

class _PreviewSheetState extends State<PreviewSheet> {
  bool _canBeShown = true;

  void _offerTheFile() {
    if (mounted) setState(() => _canBeShown = false);
  }

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: widget.name,
        trailing: LavkooRoundButton(
            icon: Icons.close_rounded,
            label: MaterialLocalizations.of(context).closeButtonTooltip,
            onTap: () => Navigator.of(context).pop()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: switch (_canBeShown ? widget.type : PreviewType.others) {
            PreviewType.pdf =>
              _Pages(url: widget.url, onFailure: _offerTheFile),
            PreviewType.image => _Picture(url: widget.url),
            PreviewType.video =>
              PreviewOfAVideo(url: widget.url, onFailure: _offerTheFile),
            PreviewType.audio => PreviewOfASound(
                url: widget.url, photo: widget.photo, onFailure: _offerTheFile),
            PreviewType.others =>
              PreviewOfAFile(url: widget.url, file: widget.file),
          },
        ),
      );
}

/// How high what is read or looked at stands on this phone.
double _tall(BuildContext context) => MediaQuery.sizeOf(context).height * .6;

class _Pages extends StatelessWidget {
  const _Pages({required this.url, required this.onFailure});

  final String url;
  final VoidCallback onFailure;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: _tall(context),
        child: LavkooWindow(
          outline: RoundOutline(LavkooLook.of(context).innerCorners),
          isDimmed: false,
          child: SfPdfViewerTheme(
            data: const SfPdfViewerThemeData(backgroundColor: Colors.white),
            child: SfPdfViewer.network(url,
                onDocumentLoadFailed: (_) => onFailure()),
          ),
        ),
      );
}

class _Picture extends StatelessWidget {
  const _Picture({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: _tall(context),
        child: LavkooWindow(
          outline: RoundOutline(LavkooLook.of(context).innerCorners),
          child: ColoredBox(
            color: LavkooLook.of(context).garden.fill,
            child: InteractiveViewer(
              maxScale: 4,
              child: CustomImageWidget(image: url, fit: BoxFit.contain),
            ),
          ),
        ),
      );
}
