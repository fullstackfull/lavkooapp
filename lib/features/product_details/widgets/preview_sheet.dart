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
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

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
        note: getTranslated('a_look_before_buying', context),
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
            PreviewType.video => PreviewOfAVideo(
                url: widget.url, name: widget.name, onFailure: _offerTheFile),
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

/// The first pages of a book, on the edges of those that follow, and which of them is open.
class _Pages extends StatefulWidget {
  const _Pages({required this.url, required this.onFailure});

  final String url;
  final VoidCallback onFailure;

  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> {
  int _open = 1;
  int? _all;

  static const int _edges = 2;
  static const double _edge = 5;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Column(children: [
      SizedBox(
        height: _tall(context),
        child: Stack(children: [
          for (var edge = _edges; edge >= 0; edge--)
            Positioned.fill(
              left: (_edges - edge) * _edge,
              right: (_edges - edge) * _edge,
              top: (_edges - edge) * _edge,
              bottom: edge * _edge,
              child: edge > 0
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                          color: look.garden.strongFill,
                          borderRadius: look.innerCorners,
                          border: Border.all(color: look.garden.strongLine)),
                    )
                  : LavkooWindow(
                      outline: RoundOutline(look.innerCorners),
                      isDimmed: false,
                      child: SfPdfViewerTheme(
                        data: SfPdfViewerThemeData(
                            backgroundColor: look.palette.surfaceAlt,
                            progressBarColor: look.garden.sand),
                        child: SfPdfViewer.network(widget.url,
                            onDocumentLoaded: (book) => setState(
                                () => _all = book.document.pages.count),
                            onPageChanged: (page) =>
                                setState(() => _open = page.newPageNumber),
                            onDocumentLoadFailed: (_) => widget.onFailure()),
                      ),
                    ),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      Text(
          _all == null
              ? ''
              : getTranslated('page_of_pages', context)!
                  .replaceFirst('{page}', '$_open')
                  .replaceFirst('{pages}', '$_all'),
          style: textMedium.copyWith(
              fontSize: 14, height: 1.4, color: look.palette.mutedText)),
    ]);
  }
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
