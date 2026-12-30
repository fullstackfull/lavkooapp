import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/helper/only_https.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:video_player/video_player.dart';

/// A film of a talk. It plays while its page is open and is given back with it.
class TalkFilm extends StatefulWidget {
  const TalkFilm({super.key, required this.path, required this.isOnline});

  final String path;
  final bool isOnline;

  @override
  State<TalkFilm> createState() => _TalkFilmState();
}

class _TalkFilmState extends State<TalkFilm> {
  late final VideoPlayerController _film = widget.isOnline
      ? VideoPlayerController.networkUrl(Uri.parse(onlyHttps(widget.path)))
      : VideoPlayerController.file(File(widget.path));
  ChewieController? _screen;
  bool _cannotBePlayed = false;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  Future<void> _begin() async {
    try {
      await _film.initialize();
    } on Object {
      if (mounted) setState(() => _cannotBePlayed = true);
      return;
    }
    if (!mounted) return;
    setState(() => _screen = ChewieController(
        videoPlayerController: _film,
        autoPlay: true,
        looping: true,
        allowFullScreen: false,
        aspectRatio: _film.value.aspectRatio));
    await _screen?.play();
  }

  @override
  void dispose() {
    _screen?.dispose();
    _film.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cannotBePlayed) {
      return Center(
        child: LavkooEmpty(
            scene: LavkooScene.candleOut,
            title: getTranslated('could_not_be_read', context)!,
            note: getTranslated(
                'this_video_is_not_supported_please_download_and_pay',
                context)),
      );
    }
    final screen = _screen;
    return Center(
        child: screen == null
            ? const LavkooRings(width: 72)
            : Chewie(controller: screen));
  }
}
