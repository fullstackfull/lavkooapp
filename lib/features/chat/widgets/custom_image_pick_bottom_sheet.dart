import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What may go with a message: a picture chosen or taken, side by side, and any other file below.
class CustomImagePickBottomSheet extends StatelessWidget {
  final ChatController chatController;
  const CustomImagePickBottomSheet(this.chatController, {super.key});

  @override
  Widget build(BuildContext context) {
    void take(VoidCallback pick) {
      pick();
      Navigator.pop(context);
    }

    return LavkooSheet(
      title: getTranslated('attachment', context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: _Way(
                  icon: Icons.photo_library_outlined,
                  name: getTranslated('from_gallery', context)!,
                  onTap: () =>
                      take(() => chatController.pickMultipleMedia(false))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Way(
                  icon: Icons.photo_camera_outlined,
                  name: getTranslated('open_camera', context)!,
                  onTap: () => take(() => chatController
                      .pickMultipleMedia(false, openCamera: true))),
            ),
          ]),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 10, 4, 22),
            child: MediaGuidanceWidget(of: 'chat_media'),
          ),
          _Way(
              icon: Icons.insert_drive_file_outlined,
              name: getTranslated('file', context)!,
              isWide: true,
              onTap: () => take(() => chatController.pickOtherFile(false))),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: MediaGuidanceWidget(of: 'chat_file'),
          ),
        ]),
      ),
    );
  }
}

class _Way extends StatelessWidget {
  const _Way(
      {required this.icon,
      required this.name,
      required this.onTap,
      this.isWide = false});

  final IconData icon;
  final String name;
  final VoidCallback onTap;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final drawn = Icon(icon, size: 30, color: look.garden.sandText);
    final words = Text(name,
        textAlign: TextAlign.center,
        style: tajawalHeavy.copyWith(fontSize: 16, color: look.palette.text));

    return LavkooPane(
      kind: PaneKind.inset,
      outline: RoundOutline(look.innerCorners),
      onTap: onTap,
      label: name,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      child: isWide
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [drawn, const SizedBox(width: 12), words])
          : Column(children: [drawn, const SizedBox(height: 10), words]),
    );
  }
}
