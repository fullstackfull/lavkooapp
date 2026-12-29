import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/chat/domain/models/message_model.dart';
import 'package:syriapharmacy/features/chat/widgets/download_from_talk.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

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

/// A size as the shop writes it, "14.00B", the way one reads it: "14 B".
String sizeInWords(String written) {
  final parts = RegExp(r'^([\d.]+)\s*(\D+)$').firstMatch(written);
  final size = double.tryParse(parts?[1] ?? '');
  if (size == null) return written;

  return '${size % 1 == 0 ? size.round() : size}\u00A0${parts![2]}';
}

/// A file of the talk, which a touch keeps on the telephone while the shop still has it.
class _FileItem extends StatelessWidget {
  final Attachment file;

  const _FileItem({required this.file});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final name = '${file.key}';
    final address = file.path;
    final size = file.size;

    return LavkooPane(
      kind: PaneKind.solid,
      outline: RoundOutline(look.innerCorners),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: address == null
          ? null
          : () => downloadFromTalk(context, url: address, name: name),
      label: address == null
          ? null
          : '${getTranslated('download', context)} $name',
      child: SizedBox(
        width: 220,
        child: Row(children: [
          Icon(Icons.insert_drive_file_outlined, color: look.garden.sandText),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      textAlign: beginningOf(context),
                      style: textBold.copyWith(
                          fontSize: 14.5, color: palette.text)),
                  if (address == null || size != null)
                    Text(
                        address == null
                            ? getTranslated('file_is_gone', context)!
                            : keptApart(sizeInWords(size!)),
                        style: textRegular.copyWith(
                            fontSize: 13, color: palette.mutedText)),
                ]),
          ),
          if (address != null)
            Icon(Icons.file_download_outlined, color: palette.text),
        ]),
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

    if (mounted) setState(() => _videoThumbnails = thumbnails);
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
              LavkooPress(
                outline: RoundOutline(look.innerCorners),
                label: getTranslated('open', context),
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
                          child: LavkooRoundPlate(
                            size: 48,
                            isLit: true,
                            child: Icon(Icons.play_arrow_rounded,
                                size: 28, color: look.garden.lampInk),
                          ),
                        ),
                      if (index == _shown - 1 && widget.images.length > _shown)
                        ColoredBox(
                          color: look.night.palette.background
                              .withValues(alpha: .66),
                          child: Center(
                            child: Text('+${widget.images.length - _shown + 1}',
                                textDirection: TextDirection.ltr,
                                style: tajawalHeavy.copyWith(
                                    fontSize: 22,
                                    color: look.night.palette.text)),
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
