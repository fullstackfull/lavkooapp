import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/chat/domain/models/message_model.dart';
import 'package:syriapharmacy/features/chat/widgets/download_from_talk.dart';
import 'package:syriapharmacy/features/chat/widgets/talk_film.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The pictures and films of a talk in the dark, one at a time, with the others on a shelf under it.
class MediaViewerScreen extends StatefulWidget {
  final int clickedIndex;
  final List<Attachment>? serverMedia;
  final List<XFile>? localMedia;
  const MediaViewerScreen(
      {super.key,
      this.serverMedia,
      this.localMedia,
      required this.clickedIndex});

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  late final PageController _pages =
      PageController(initialPage: widget.clickedIndex);
  late int _at = widget.clickedIndex;

  bool get _isOnline => widget.serverMedia?.isNotEmpty ?? false;

  late final List<String> _media = _isOnline
      ? [for (final media in widget.serverMedia!) media.path ?? '']
      : [for (final media in widget.localMedia ?? const <XFile>[]) media.path];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _show(int index) {
    final motion = LavkooMotion.of(context);
    if (motion.distance > 0) {
      _pages.animateToPage(index,
          duration: motion.duration, curve: motion.curve);
    } else {
      _pages.jumpToPage(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final talk = context.read<ChatController>();
    final night = LavkooLook.of(context).night;

    return LavkooNight(
      child: LavkooToTheEdge(
        color: night.palette.background,
        child: Scaffold(
          backgroundColor: night.palette.background,
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(children: [
                  LavkooRoundButton(
                      icon: Icons.close_rounded,
                      label:
                          MaterialLocalizations.of(context).closeButtonTooltip,
                      onTap: () => Navigator.pop(context)),
                  Expanded(
                    child: _media.length < 2
                        ? const SizedBox.shrink()
                        : Text(
                            getTranslated('picture_of_pictures', context)!
                                .replaceAll('{number}', '${_at + 1}')
                                .replaceAll('{count}', '${_media.length}'),
                            textAlign: TextAlign.center,
                            style: textBold.copyWith(
                                fontSize: 15, color: night.palette.text)),
                  ),
                  if (_isOnline)
                    LavkooRoundGlass(
                        icon: Icons.file_download_outlined,
                        isLit: true,
                        label: getTranslated('download', context)!,
                        onTap: () =>
                            downloadFromTalk(context, url: _media[_at]))
                  else
                    const SizedBox(width: 48),
                ]),
              ),
              Expanded(
                child: PhotoViewGallery.builder(
                  pageController: _pages,
                  itemCount: _media.length,
                  backgroundDecoration: const BoxDecoration(),
                  onPageChanged: (index) => setState(() => _at = index),
                  builder: (context, index) {
                    final isFilm = talk.isVideoExtension(_media[index]);

                    return PhotoViewGalleryPageOptions.customChild(
                      disableGestures: isFilm,
                      minScale: PhotoViewComputedScale.contained,
                      maxScale: PhotoViewComputedScale.contained * 4,
                      child: isFilm
                          ? TalkFilm(
                              key: ValueKey(_media[index]),
                              path: _media[index],
                              isOnline: _isOnline)
                          : _picture(_media[index], BoxFit.contain),
                    );
                  },
                ),
              ),
              if (_media.length > 1) _shelf(talk, night),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _picture(String path, BoxFit fit) => _isOnline
      ? CustomImageWidget(image: path, fit: fit)
      : Image.file(File(path), fit: fit);

  /// All of them side by side; the one in the light is the one that is shown.
  Widget _shelf(ChatController talk, LavkooLook night) => SizedBox(
        height: 96,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          itemCount: _media.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (context, index) => LavkooPress(
            onTap: () => _show(index),
            outline: const NicheOutline(),
            isSelected: index == _at,
            label: getTranslated('picture_of_pictures', context)!
                .replaceAll('{number}', '${index + 1}')
                .replaceAll('{count}', '${_media.length}'),
            child: LavkooNiche(
              width: 58,
              height: 72,
              isChosen: index == _at,
              child: talk.isVideoExtension(_media[index])
                  ? Icon(Icons.play_arrow_rounded,
                      size: 28, color: night.garden.sandBright)
                  : _picture(_media[index], BoxFit.cover),
            ),
          ),
        ),
      );
}
