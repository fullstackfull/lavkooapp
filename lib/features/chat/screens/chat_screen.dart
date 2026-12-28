import 'dart:io';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/chat/domain/models/message_body.dart';
import 'package:syriapharmacy/features/chat/domain/models/message_model.dart';
import 'package:syriapharmacy/features/chat/widgets/custom_image_pick_bottom_sheet.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/image_size_checker.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/paginated_list_view_widget.dart';
import 'package:syriapharmacy/features/chat/widgets/message_bubble_widget.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' as foundation;

class ChatScreen extends StatefulWidget {
  final int? id;
  final String? name;
  final bool isDelivery;
  final String? image;
  final String? phone;
  final bool isShopOnVacation;
  final bool isShopTemporaryClosed;
  final int? userType;
  const ChatScreen({
    super.key,
    this.id,
    required this.name,
    this.isDelivery = false,
    this.image,
    this.phone,
    this.userType,
    this.isShopOnVacation = false,
    this.isShopTemporaryClosed = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  ScrollController scrollController = ScrollController();
  bool emojiPicker = false;
  bool isClosed = false;

  void clickedOnClose() {
    setState(() {
      isClosed = true;
    });
  }

  @override
  void initState() {
    loadDaa();
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> loadDaa() async {
    await Provider.of<ChatController>(context, listen: false)
        .getMessageList(context, widget.id, 1, userType: widget.userType);
  }

  bool _isMediaExist(ChatController chatController) {
    return (chatController.pickedMediaStored?.isNotEmpty ?? false) ||
        (chatController.pickedFiles?.isNotEmpty ?? false);
  }

  bool _isMsgValid(ChatController chatController) {
    bool isImageMsgValid =
        (chatController.pickedMediaStored?.isNotEmpty ?? false) &&
            !chatController.pickedFIleCrossMaxLength;
    bool isFileMsgValid = (chatController.pickedFiles?.isNotEmpty ?? false) &&
        !chatController.pickedFIleCrossMaxLength;
    bool isTextMsgValid =
        _controller.text.isNotEmpty && !chatController.pickedFIleCrossMaxLength;
    return (isImageMsgValid || isFileMsgValid || isTextMsgValid) &&
        !chatController.pickedFIleCrossMaxLimit &&
        !chatController.isLoading;
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final chat = context.watch<ChatController>();
    final messages = chat.messageModel?.message;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(children: [
        _head(look),
        if (widget.isShopOnVacation &&
            !isClosed &&
            !widget.isShopTemporaryClosed)
          _notice(getTranslated("shop_close_message", context) ?? '',
              Icons.beach_access_rounded),
        if (!isClosed && widget.isShopTemporaryClosed)
          _notice(getTranslated("shop_available_message", context) ?? '',
              Icons.access_time_rounded),
        Expanded(
          child: messages == null
              ? const SingleChildScrollView(
                  physics: NeverScrollableScrollPhysics(),
                  child:
                      LavkooSkeleton(count: 6, height: 60, hasPicture: false))
              : messages.isEmpty
                  ? const NoInternetOrDataScreenWidget(isNoInternet: false)
                  : SingleChildScrollView(
                      controller: scrollController,
                      reverse: true,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: PaginatedListView(
                        reverse: true,
                        scrollController: scrollController,
                        onPaginate: (int? offset) => chat.getMessageList(
                            context, widget.id, offset ?? 1,
                            reload: false),
                        totalSize: chat.messageModel?.totalSize,
                        offset: chat.messageModel?.offset,
                        limit: chat.messageModel?.limit,
                        itemView: ListView.builder(
                          itemCount: messages.length,
                          padding: EdgeInsets.zero,
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          reverse: true,
                          itemBuilder: (context, index) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_willShowDate(index, chat.messageModel)
                                    case final day?)
                                  _Day(day),
                                MessageBubbleWidget(
                                    message: messages[index],
                                    previous:
                                        index == 0 ? null : messages[index - 1],
                                    next: index == messages.length - 1
                                        ? null
                                        : messages[index + 1]),
                              ]),
                        ),
                      ),
                    ),
        ),
        if (chat.isSending)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('${getTranslated('sending', context)}…',
                  style: textMedium.copyWith(
                      fontSize: 13, color: palette.mutedText)),
            ),
          ),
        TalkComposer(
          controller: _controller,
          hint: getTranslated('send_a_message', context) ?? '',
          isBusy: chat.isSending || chat.isLoading,
          isShut: widget.isShopTemporaryClosed,
          hasMore: _isMediaExist(chat),
          isFaceOn: emojiPicker,
          onFace: () => setState(() {
            emojiPicker = !emojiPicker;
            FocusManager.instance.primaryFocus?.unfocus();
          }),
          onFocus: () => setState(() => emojiPicker = false),
          onAttach: () => showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              isScrollControlled: true,
              builder: (_) => CustomImagePickBottomSheet(chat)),
          onSend: () => _sendMessage(chat),
          above: [
            if (chat.pickedMediaStored?.isNotEmpty ?? false) _pictures(chat),
            if ((chat.pickedFiles?.isNotEmpty ?? false) && !chat.isLoading)
              _files(chat),
            if (chat.pickedFIleCrossMaxLimit ||
                chat.pickedFIleCrossMaxLength ||
                chat.singleFIleCrossMaxLimit)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                      [
                        if (chat.pickedFIleCrossMaxLength)
                          '${getTranslated('can_not_select_more_than', context)} ${AppConstants.maxLimitOfTotalFileSent.floor()} ${getTranslated('files', context)}',
                        if (chat.pickedFIleCrossMaxLimit)
                          '${getTranslated('total_images_size_can_not_be_more_than', context)} ${AppConstants.maxLimitOfFileSentINConversation.floor()} MB',
                        if (chat.singleFIleCrossMaxLimit)
                          '${getTranslated('single_file_size_can_not_be_more_than', context)} ${AppConstants.maxSizeOfASingleFile.floor()} MB',
                      ].join('\n'),
                      style: textMedium.copyWith(
                          fontSize: 13, height: 1.5, color: palette.error)),
                ),
              ),
          ],
          below: emojiPicker ? _faces(look) : null,
        ),
      ]),
    );
  }

  Widget _head(LavkooLook look) {
    final palette = look.palette;

    return DecoratedBox(
      decoration: BoxDecoration(
          color: palette.surface,
          border: Border(bottom: BorderSide(color: palette.border))),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          child: Row(children: [
            LavkooRoundButton(
                icon: Icons.arrow_back_ios_new_rounded,
                label: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => LavkooPage.leave(context)),
            const SizedBox(width: 6),
            if (widget.isDelivery)
              ClipOval(
                  child: CustomImageWidget(
                      image: widget.image ?? '', width: 44, height: 44))
            else
              ShopFace(size: 46, picture: widget.image ?? ''),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(widget.name ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textBold.copyWith(
                              fontSize: 16.5, color: palette.text)),
                    ),
                    Text(
                        getTranslated(
                            widget.isDelivery ? 'delivery-man' : 'vendor',
                            context)!,
                        style: textRegular.copyWith(
                            fontSize: 13,
                            height: 1.5,
                            color: palette.mutedText)),
                  ]),
            ),
            if (widget.isDelivery)
              LavkooRoundButton(
                  icon: Icons.call_outlined,
                  label: getTranslated('call', context)!,
                  onTap: () => _launchUrl("tel:${widget.phone}")),
          ]),
        ),
      ),
    );
  }

  Widget _notice(String words, IconData icon) {
    final palette = LavkooLook.of(context).palette;

    return LavkooPanel(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 4, 6),
      child: Row(children: [
        Icon(icon, size: 20, color: palette.warning),
        const SizedBox(width: 10),
        Expanded(
          child: Text(words,
              style: textMedium.copyWith(
                  fontSize: 13.5, height: 1.5, color: palette.text)),
        ),
        IconButton(
            tooltip: getTranslated('close', context),
            onPressed: clickedOnClose,
            icon:
                Icon(Icons.close_rounded, size: 20, color: palette.mutedText)),
      ]),
    );
  }

  Widget _faces(LavkooLook look) {
    final palette = look.palette;

    return SizedBox(
      height: 250,
      child: EmojiPicker(
        onBackspacePressed: () {},
        textEditingController: _controller,
        config: Config(
          height: 256,
          checkPlatformCompatibility: true,
          emojiViewConfig: EmojiViewConfig(
              backgroundColor: palette.surface,
              emojiSizeMax: 28 *
                  (foundation.defaultTargetPlatform == TargetPlatform.iOS
                      ? 1.2
                      : 1.0)),
          skinToneConfig: const SkinToneConfig(),
          categoryViewConfig: CategoryViewConfig(
              backgroundColor: palette.surface,
              indicatorColor: palette.primary,
              iconColorSelected: palette.primary,
              iconColor: palette.mutedText),
          bottomActionBarConfig: BottomActionBarConfig(
              backgroundColor: palette.surface,
              buttonColor: palette.primary,
              buttonIconColor: palette.onPrimary),
          searchViewConfig: SearchViewConfig(
              backgroundColor: palette.surface, buttonIconColor: palette.text),
        ),
      ),
    );
  }

  Widget _pictures(ChatController chatController) => SizedBox(
        height: 104,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          itemCount: chatController.pickedMediaStored!.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final media = chatController.pickedMediaStored![index];
            final file = File(media.thumbnailPath ?? '');

            return TalkPicture(
              width: media.isVideo ?? false ? 116 : 76,
              onRemove: () =>
                  chatController.pickMultipleMedia(true, index: index),
              child: Stack(fit: StackFit.expand, children: [
                if (media.isSvg ?? false)
                  SvgPicture.file(file, fit: BoxFit.cover)
                else
                  Image.file(file, fit: BoxFit.cover),
                if (media.isVideo ?? false)
                  Center(
                    child: IconButton.filled(
                        onPressed: () => RouterHelper.getMediaViewerScreenRoute(
                            clickedIndex: index,
                            localMedia:
                                chatController.getXFileFromMediaFileModel(
                                    chatController.pickedMediaStored ?? [])),
                        icon: const Icon(Icons.play_arrow_rounded)),
                  ),
              ]),
            );
          },
        ),
      );

  Widget _files(ChatController chatController) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        itemCount: chatController.pickedFiles?.length ?? 0,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final file = chatController.pickedFiles![index];

          return Container(
            width: 210,
            padding: const EdgeInsetsDirectional.only(start: 12),
            decoration: BoxDecoration(
                color: palette.surfaceAlt, borderRadius: look.innerCorners),
            child: Row(children: [
              Icon(Icons.insert_drive_file_outlined, color: palette.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textBold.copyWith(
                              fontSize: 13.5, color: palette.text)),
                      Text(
                          ImageValidationHelper
                              .getFileSizeFromPlatformFileToString(file),
                          style: textRegular.copyWith(
                              fontSize: 12.5, color: palette.mutedText)),
                    ]),
              ),
              IconButton(
                  tooltip: getTranslated('delete', context),
                  onPressed: () =>
                      chatController.pickOtherFile(true, index: index),
                  icon: Icon(Icons.close_rounded,
                      size: 18, color: palette.error)),
            ]),
          );
        },
      ),
    );
  }

  void _sendMessage(ChatController chatController) {
    if (!_isMsgValid(chatController)) {
      chatController.pickedFIleCrossMaxLength
          ? showCustomSnackBarWidget(
              getTranslated('can_not_select_more_than_5_files', context),
              context,
              snackBarType: SnackBarType.warning)
          : showCustomSnackBarWidget(
              getTranslated('write_somethings', context), context,
              snackBarType: SnackBarType.warning);
    } else {
      MessageBody messageBody =
          MessageBody(id: widget.id, message: _controller.text);
      chatController
          .sendMessage(messageBody, userType: widget.userType)
          .then((value) {
        _controller.clear();
      });
    }
  }

  String? _willShowDate(int index, MessageModel? messageModel) {
    if (messageModel?.message == null) return null;
    final Message currentMessage = messageModel!.message![index];
    final nextMessage = index < ((messageModel.message?.length ?? 0) - 1)
        ? messageModel.message![index + 1]
        : null;
    DateTime? currentMessageDate = currentMessage.createdAt == null
        ? null
        : DateTime.tryParse(currentMessage.createdAt!);
    DateTime? nextMessageDate = nextMessage?.createdAt == null
        ? null
        : DateTime.tryParse(nextMessage!.createdAt!);
    bool isFirst = index == ((messageModel.message?.length ?? 0) - 1);
    if (isFirst || (nextMessageDate?.day != currentMessageDate?.day)) {
      return DateConverter.dateStringMonthYear(currentMessageDate);
    }
    return null;
  }
}

/// The day under which what follows was said.
class _Day extends StatelessWidget {
  const _Day(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text(label,
            textAlign: TextAlign.center,
            style: textMedium.copyWith(
                fontSize: 13, color: LavkooLook.of(context).palette.mutedText)),
      );
}

Future<void> _launchUrl(String url) async {
  if (!await launchUrl(Uri.parse(url))) {
    throw 'Could not launch $url';
  }
}
