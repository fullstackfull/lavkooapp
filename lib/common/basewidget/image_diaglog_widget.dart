import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// One picture as large as the telephone, to be looked at closely with two fingers.
class ImageDialog extends StatelessWidget {
  final String imageUrl;
  const ImageDialog({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: ClipRRect(
              borderRadius: LavkooLook.of(context).innerCorners,
              child: InteractiveViewer(
                  maxScale: 4,
                  child:
                      CustomImageWidget(image: imageUrl, fit: BoxFit.contain)),
            ),
          ),
          const SizedBox(height: 14),
          LavkooRoundButton(
              icon: Icons.close_rounded,
              label: MaterialLocalizations.of(context).closeButtonTooltip,
              onTap: () => Navigator.of(context).pop()),
        ]),
      );
}
