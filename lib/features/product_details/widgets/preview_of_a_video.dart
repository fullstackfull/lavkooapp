import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/product_details/widgets/played_way.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:video_player/video_player.dart';

/// Shows a film in a window of its own shape, and over the whole screen where that is asked for.
class PreviewOfAVideo extends StatefulWidget {
  const PreviewOfAVideo(
      {super.key,
      required this.url,
      required this.name,
      required this.onFailure});

  final String url;

  /// Of the product it is about.
  final String name;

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

  void _overTheScreen() => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _OverTheScreen(film: _film, name: widget.name)));

  @override
  Widget build(BuildContext context) => Column(children: [
        Stack(children: [
          LavkooWindow(
            outline: RoundOutline(LavkooLook.of(context).cardCorners),
            isDimmed: false,
            child: _Film(_film),
          ),
          PositionedDirectional(
            end: 6,
            bottom: 6,
            child: LavkooRoundGlass(
                icon: Icons.fullscreen_rounded,
                label: getTranslated('over_the_whole_screen', context) ?? '',
                onTap: _overTheScreen),
          ),
        ]),
        const SizedBox(height: 8),
        _Played(_film),
      ]);
}

/// The film on the wall of a dark room. While it plays, its light falls on the floor before it; what it is about stands above, and how far it
/// has come below, within reach of the thumb.
class _OverTheScreen extends StatelessWidget {
  const _OverTheScreen({required this.film, required this.name});

  final VideoPlayerController film;
  final String name;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: LavkooToTheEdge(
        color: night.palette.background,
        child: Scaffold(
          backgroundColor: night.palette.background,
          body: LavkooNight(
            child: SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Row(children: [
                    Expanded(
                      child: Text(name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textDirection: directionOf(name),
                          textAlign: beginningOf(context),
                          style: tajawalHeavy.copyWith(
                              fontSize: 17,
                              height: 1.35,
                              color: night.palette.text)),
                    ),
                    const SizedBox(width: 12),
                    LavkooRoundGlass(
                        icon: Icons.fullscreen_exit_rounded,
                        label:
                            getTranslated('film_back_to_its_place', context) ??
                                '',
                        onTap: () => Navigator.of(context).pop()),
                  ]),
                ),
                Expanded(
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(child: _Film(film)),
                      _LightOfTheFilm(film),
                    ]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _Played(film),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _LightOfTheFilm extends StatelessWidget {
  const _LightOfTheFilm(this.film);

  final VideoPlayerController film;

  static const double _reach = 96;
  static const double _bright = .45;
  static const double _dim = .1;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: film,
        builder: (context, state, _) => LavkooFollow(
          to: state.isPlaying ? _bright : _dim,
          time: LavkooMotion.of(context).duration,
          builder: (context, light, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LightOnTheFloor(height: _reach, strength: light),
          ),
        ),
      );
}

class _Played extends StatelessWidget {
  const _Played(this.film);

  final VideoPlayerController film;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: film,
        builder: (context, state, _) => PlayedWay(
            place: state.position, whole: state.duration, onSeek: film.seekTo),
      );
}

/// The film itself. A touch anywhere on it plays or stops it, and its button is only seen while it stands still.
class _Film extends StatelessWidget {
  const _Film(this.film);

  final VideoPlayerController film;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: film,
        builder: (context, state, _) {
          final look = LavkooLook.of(context);
          final deed = getTranslated(
                  state.isPlaying ? 'stop_the_film' : 'play_the_film',
                  context) ??
              '';
          final turn = !state.isInitialized
              ? null
              : state.isPlaying
                  ? film.pause
                  : film.play;

          return AspectRatio(
            aspectRatio: state.isInitialized ? state.aspectRatio : 16 / 9,
            child: ColoredBox(
              color: look.night.palette.background,
              child: Semantics(
                button: true,
                label: deed,
                enabled: turn != null,
                onTap: turn,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: turn,
                  child: Stack(alignment: Alignment.center, children: [
                    if (state.isInitialized) VideoPlayer(film),
                    if (!state.isInitialized)
                      LavkooRings(width: 48, color: look.night.garden.sand)
                    else
                      IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: state.isPlaying ? 0 : 1,
                          duration: LavkooMotion.of(context).duration * .6,
                          child: LavkooRoundPlate(
                            size: 64,
                            isLit: true,
                            child: Icon(Icons.play_arrow_rounded,
                                size: 32, color: look.garden.lampInk),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
          );
        },
      );
}
