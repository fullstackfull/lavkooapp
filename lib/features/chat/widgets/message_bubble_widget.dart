import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/features/chat/domain/models/message_model.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

class MessageBubbleWidget extends StatelessWidget {
  final Message message;
  final Message? previous;
  final Message? next;
  const MessageBubbleWidget(
      {super.key, required this.message, this.previous, this.next});

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ChatController>();
    final isMe = message.sentByCustomer!;
    final images =
        message.attachment?.where((a) => a.type == 'media').toList() ?? [];
    final files =
        message.attachment?.where((a) => a.type == 'file').toList() ?? [];
    final hasFace = _isUserAvatarActive(
        isMe,
        chatProvider.isSameUserWithPreviousMessage(previous, message),
        chatProvider);
    // The time is written over the first message after a while, and over any that was tapped.
    final isTimed = chatProvider.onMessageTimeShowID == message.id.toString();
    final followsOwn = chatProvider.isSameUserWithNextMessage(message, next) &&
        chatProvider.getChatTime(message.createdAt!, message.createdAt).isEmpty;
    final precedesOwn = !hasFace &&
        chatProvider.isSameUserWithPreviousMessage(previous, message) &&
        (next == null ||
            chatProvider
                .getChatTime(next!.createdAt!, message.createdAt)
                .isEmpty);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment:
              isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: SizedBox.square(
                  dimension: 30,
                  child: hasFace
                      ? ClipOval(
                          child: CustomImageWidget(
                              image: _getAvatarImage(
                                      userTypeIndex:
                                          chatProvider.userTypeIndex) ??
                                  '',
                              width: 30,
                              height: 30))
                      : null,
                ),
              ),
            Flexible(
              child: Column(
                  crossAxisAlignment:
                      isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    if (message.message?.isNotEmpty ?? false)
                      TalkBubble(message.message!,
                          isMe: isMe,
                          followsOwn: followsOwn,
                          precedesOwn: precedesOwn,
                          time: isTimed
                              ? chatProvider.getOnPressChatTime(message)
                              : null,
                          onTap: () => chatProvider.toggleOnClickMessage(
                              onMessageTimeShowID: message.id.toString())),
                    if (images.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: MediaGridWidget(images: images, isMe: isMe)),
                    for (final file in files)
                      Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: _FileItem(file: file)),
                  ]),
            ),
          ]),
    );
  }

  String? _getAvatarImage({required int userTypeIndex}) {
    return userTypeIndex != 0
        ? message.sentByAdmin == true
            ? (Provider.of<SplashController>(Get.context!, listen: false)
                    .configModel
                    ?.inHouseShop
                    ?.imageFullUrl
                    ?.path ??
                "")
            : message.sellerInfo != null
                ? message.sellerInfo?.shops![0].imageFullUrl?.path
                : ''
        : message.deliveryMan?.imageFullUrl?.path;
  }

  bool _isUserAvatarActive(bool isMe, bool isSameUserWithPreviousMessage,
          ChatController chatProvider) =>
      !isMe &&
      (!isSameUserWithPreviousMessage ||
          chatProvider.getChatTimeWithPrevious(message, previous).isNotEmpty);
}

class _FileItem extends StatelessWidget {
  final Attachment file;

  const _FileItem({required this.file});

  @override
  Widget build(BuildContext context) {
    final ChatController chatController =
        Provider.of<ChatController>(context, listen: false);

    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
          borderRadius: look.innerCorners,
          side: BorderSide(color: palette.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final status = await Permission.notification.request();
          if (kDebugMode) {
            print("Status is $status");
          }
          if (status.isGranted) {
            Directory? directory = Directory('/storage/emulated/0/Download');
            if (!await directory.exists()) {
              directory = Platform.isAndroid
                  ? await getExternalStorageDirectory() // FOR ANDROID
                  : await getApplicationSupportDirectory();
            }
            chatController.downloadFile(file.path!, directory!.path,
                "${directory.path}/${file.key}", "${file.key}");
          } else if (status.isDenied || status.isPermanentlyDenied) {
            await openAppSettings();
          }
        },
        child: Container(
          width: 240,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            Icon(Icons.insert_drive_file_outlined, color: palette.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(file.key.toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textBold.copyWith(
                            fontSize: 13.5, color: palette.text)),
                    Text("${file.size}",
                        style: textRegular.copyWith(
                            fontSize: 12.5, color: palette.mutedText)),
                  ]),
            ),
            Icon(Icons.file_download_outlined, color: palette.mutedText),
          ]),
        ),
      ),
    );
  }
}

class MediaGridWidget extends StatefulWidget {
  final List<Attachment> images;
  final bool isMe;

  const MediaGridWidget({super.key, required this.images, required this.isMe});

  @override
  State<MediaGridWidget> createState() => _MediaGridWidgetState();
}

class _MediaGridWidgetState extends State<MediaGridWidget> {
  List<String>? _videoThumbnails;
  final Map<String, String?> _thumbnailCache = {};

  @override
  void initState() {
    super.initState();
    _generateThumbnails();
  }

  @override
  void didUpdateWidget(covariant MediaGridWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.images != widget.images) {
      _generateThumbnails();
    }
  }

  Future<void> _generateThumbnails() async {
    final ChatController chatController =
        Provider.of<ChatController>(context, listen: false);
    final List<String> thumbnails = [];

    for (Attachment image in widget.images) {
      if (chatController.isVideoExtension(image.path ?? '')) {
        if (_thumbnailCache.containsKey(image.path)) {
          thumbnails.add(_thumbnailCache[image.path] ?? '');
        } else {
          final thumbnail =
              await chatController.generateThumbnail(image.path ?? '');
          _thumbnailCache[image.path ?? ''] = thumbnail;
          thumbnails.add(thumbnail ?? '');
        }
      } else {
        thumbnails.add('');
      }
    }

    setState(() {
      _videoThumbnails = thumbnails;
    });
  }

  /// How many are drawn; the last of them counts those that are not.
  static const int _shown = 4;

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) return const SizedBox.shrink();
    final look = LavkooLook.of(context);
    final chatController = context.read<ChatController>();
    final width = MediaQuery.sizeOf(context).width * .56;
    final side = widget.images.length == 1 ? width : (width - 6) / 2;

    return SizedBox(
      width: width,
      child: Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: widget.isMe ? WrapAlignment.end : WrapAlignment.start,
          children: [
            for (final (index, image) in widget.images.take(_shown).indexed)
              InkWell(
                onTap: () => RouterHelper.getMediaViewerScreenRoute(
                    clickedIndex: index,
                    serverMedia: widget.images,
                    action: RouteAction.push),
                child: ClipRRect(
                  borderRadius: look.innerCorners,
                  child: SizedBox.square(
                    dimension: side,
                    child: Stack(fit: StackFit.expand, children: [
                      if (chatController.isVideoExtension(image.path ?? '') &&
                          (_videoThumbnails?.isNotEmpty ?? false))
                        Image.file(File(_videoThumbnails?[index] ?? ''),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const CustomImageWidget(image: ''))
                      else
                        CustomImageWidget(image: image.path ?? ''),
                      if (chatController.isVideoExtension(image.path ?? ''))
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                                color: look.palette.surface,
                                shape: BoxShape.circle),
                            child: Icon(Icons.play_arrow_rounded,
                                size: 30, color: look.palette.primary),
                          ),
                        ),
                      if (index == _shown - 1 && widget.images.length > _shown)
                        ColoredBox(
                          color: Colors.black.withValues(alpha: .6),
                          child: Center(
                            child: Text('+${widget.images.length - _shown + 1}',
                                textDirection: TextDirection.ltr,
                                style: tajawalHeavy.copyWith(
                                    fontSize: 22, color: Colors.white)),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
          ]),
    );
  }
}
