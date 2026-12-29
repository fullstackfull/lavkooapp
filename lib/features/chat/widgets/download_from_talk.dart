import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';

/// Keeps a file of a talk on the telephone, under the name it was sent with.
Future<void> downloadFromTalk(BuildContext context,
    {required String url, String? name}) async {
  final talk = context.read<ChatController>();
  final fileName = name ?? Uri.parse(url).pathSegments.last;

  final permission = await Permission.notification.request();
  if (!permission.isGranted) {
    await openAppSettings();
    return;
  }
  Directory? folder = Directory('/storage/emulated/0/Download');
  if (!await folder.exists()) {
    folder = Platform.isAndroid
        ? await getExternalStorageDirectory()
        : await getApplicationSupportDirectory();
  }
  talk.downloadFile(url, folder!.path, '${folder.path}/$fileName', fileName);
}
