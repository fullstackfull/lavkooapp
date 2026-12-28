import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:video_player/video_player.dart';

/// Shows a film in a window of its own shape, and over the whole screen where that is asked for.
class PreviewOfAVideo extends StatefulWidget {
  const PreviewOfAVideo(
      {super.key, required this.url, required this.onFailure});

  final String url;

  /// Is told when the phone does not open it.
  final VoidCallback onFailure;

  @override
  State<PreviewOfAVideo> createState() => _PreviewOfAVideoState();
}

class _PreviewOfAVideoState extends State<PreviewOfAVideo> {
  late final VideoPlayerController _film = VideoPlayerController.networkUrl(
    Uri.parse(widget.url),
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  )..setLooping(true);

  @override
  void initState() {
    super.initState();
    _begin();
  }

  Future<void> _begin() async {
    try {
      await _film.initialize();
    } on Exception {
      widget.onFailure();
    }
  }

  @override
  void dispose() {
    _film.dispose();
    super.dispose();
  }

  void _overTheScreen() => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _OverTheScreen(film: _film)));

  @override
  Widget build(BuildContext context) => LavkooWindow(
        outline: RoundOutline(LavkooLook.of(context).cardCorners),
        isDimmed: false,
        child: _Film(
          film: _film,
          icon: Icons.fullscreen_rounded,
          onTurn: _overTheScreen,
        ),
      );
}

class _OverTheScreen extends StatelessWidget {
  const _OverTheScreen({required this.film});

  final VideoPlayerController film;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(
            child: _Film(
              film: film,
              icon: Icons.fullscreen_exit_rounded,
              onTurn: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      );
}

class _Film extends StatelessWidget {
  const _Film({required this.film, required this.icon, required this.onTurn});

  final VideoPlayerController film;
  final IconData icon;
  final VoidCallback onTurn;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: film,
        builder: (context, state, _) {
          final garden = LavkooLook.of(context).garden;

          return AspectRatio(
            aspectRatio: state.isInitialized ? state.aspectRatio : 16 / 9,
            child: ColoredBox(
              color: Colors.black,
              child: Stack(alignment: Alignment.center, children: [
                if (state.isInitialized) VideoPlayer(film),
                LavkooRoundGlass(
                  icon: state.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  label: getTranslated(
                          state.isPlaying ? 'stop_the_film' : 'play_the_film',
                          context) ??
                      '',
                  size: 48,
                  onTap: !state.isInitialized
                      ? null
                      : state.isPlaying
                          ? film.pause
                          : film.play,
                ),
                PositionedDirectional(
                  end: 6,
                  bottom: 10,
                  child: LavkooRoundGlass(
                      icon: icon,
                      label:
                          getTranslated('over_the_whole_screen', context) ?? '',
                      onTap: onTurn),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: VideoProgressIndicator(
                    film,
                    allowScrubbing: true,
                    padding: const EdgeInsets.only(top: 10),
                    colors: VideoProgressColors(
                      playedColor: garden.sandBright,
                      bufferedColor: Colors.white54,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                ),
              ]),
            ),
          );
        },
      );
}
