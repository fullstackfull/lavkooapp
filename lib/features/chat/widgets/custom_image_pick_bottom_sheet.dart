import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

class CustomImagePickBottomSheet extends StatelessWidget {
  final ChatController chatController;
  const CustomImagePickBottomSheet(this.chatController, {super.key});

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('attachment', context),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LavkooRow(
              icon: Icons.photo_library_outlined,
              title: getTranslated('from_gallery', context)!,
              onTap: () {
                chatController.pickMultipleMedia(false);
                Navigator.pop(context);
              }),
          LavkooRow(
              icon: Icons.photo_camera_outlined,
              title: getTranslated('open_camera', context)!,
              onTap: () {
                chatController.pickMultipleMedia(false, openCamera: true);
                Navigator.pop(context);
              }),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: MediaGuidanceWidget(of: 'chat_media'),
          ),
          LavkooRow(
              icon: Icons.insert_drive_file_outlined,
              title: getTranslated('file', context)!,
              onTap: () {
                chatController.pickOtherFile(false);
                Navigator.pop(context);
              }),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: MediaGuidanceWidget(of: 'chat_file'),
          ),
        ]),
      );
}
