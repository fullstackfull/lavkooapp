import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:video_player/video_player.dart';

/// A film without sound over the still picture that stands in for it.
///
/// It is fetched only once it is on screen and has to play, and rests whenever it is not in sight.
/// The still stays where the film cannot be played, and until a customer who asked their phone for
/// less movement plays it themselves.
class ThemeFilm extends StatefulWidget {
  const ThemeFilm({
    super.key,
    required this.video,
    required this.still,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.autoplay = true,
    this.loop = true,
    this.veil = const BoxDecoration(),
  });

  final String video;
  final Widget still;
  final BoxFit fit;
  final Alignment alignment;
  final bool autoplay;
  final bool loop;

  /// What lies over the film and its still, under the button.
  final Decoration veil;

  /// The film at [address], or null where it is not one the phone can fetch.
  static Uri? addressOf(String? address) {
    final uri = Uri.tryParse(address?.trim() ?? '');
    return uri != null &&
            (uri.scheme == 'https' || uri.scheme == 'http') &&
            uri.host.isNotEmpty
        ? uri
        : null;
  }

  @override
  State<ThemeFilm> createState() => _ThemeFilmState();
}

class _ThemeFilmState extends State<ThemeFilm> {
  VideoPlayerController? _film;
  ScrollPosition? _page;
  bool _isReady = false;
  bool _hasFailed = false;

  /// What the customer last asked for with the button, before which their merchant's wish stands.
  bool? _isAsked;
  bool _isInSight = false;

  bool get _shouldPlay => _isAsked ?? _mayStartItself;

  bool get _mayStartItself =>
      widget.autoplay && !LavkooMotion.isReducedByDevice(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final page = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (page != _page) {
      _page?.removeListener(_look);
      _page = page?..addListener(_look);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  @override
  void didUpdateWidget(ThemeFilm old) {
    super.didUpdateWidget(old);
    if (old.video != widget.video) {
      _film?.dispose();
      _film = null;
      _isReady = _hasFailed = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
  }

  void _look() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    _isInSight = top < MediaQuery.sizeOf(context).height &&
        top + box.size.height > 0 &&
        TickerMode.valuesOf(context).enabled;
    _follow();
  }

  /// Lets the film do what is wanted of it now.
  Future<void> _follow() async {
    if (!mounted || _hasFailed) return;
    final film = _film;
    if (!_shouldPlay || !_isInSight) {
      if (film?.value.isPlaying ?? false) await film!.pause();
      return;
    }
    if (film == null) return _fetch();
    if (_isReady && !film.value.isPlaying) await film.play();
  }

  Future<void> _fetch() async {
    final address = ThemeFilm.addressOf(widget.video);
    if (address == null) {
      _hasFailed = true;
      return;
    }
    final film = VideoPlayerController.networkUrl(
      address,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _film = film;
    try {
      await film.initialize();
      await film.setVolume(0);
      await film.setLooping(widget.loop);
    } catch (_) {
      if (mounted && film == _film) setState(() => _hasFailed = true);
      return;
    }
    if (!mounted || film != _film) return;
    film.addListener(_ended);
    setState(() => _isReady = true);
    await _follow();
  }

  /// A film that does not begin again gives the button back once it is over.
  void _ended() {
    final film = _film?.value;
    if (film == null || widget.loop || !film.isCompleted || _isAsked == false) {
      return;
    }
    setState(() => _isAsked = false);
  }

  void _turn() {
    setState(() => _isAsked = !_shouldPlay);
    _isInSight = true;
    if (_isAsked! && (_film?.value.isCompleted ?? false)) {
      _film!.seekTo(Duration.zero);
    }
    _follow();
  }

  @override
  void dispose() {
    _page?.removeListener(_look);
    _film?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final film = _film;
    final isPlayable = !_hasFailed && ThemeFilm.addressOf(widget.video) != null;
    final label = getTranslated(
            _shouldPlay ? 'stop_the_film' : 'play_the_film', context) ??
        '';

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.still,
        if (film != null && _isReady && !_hasFailed)
          ExcludeSemantics(
            child: ClipRect(
              child: FittedBox(
                fit: widget.fit,
                alignment: widget.alignment,
                child: SizedBox(
                  width: film.value.size.width,
                  height: film.value.size.height,
                  child: VideoPlayer(film),
                ),
              ),
            ),
          ),
        IgnorePointer(child: DecoratedBox(decoration: widget.veil)),
        if (isPlayable)
          PositionedDirectional(
            end: 12,
            bottom: 12,
            child: Material(
              color: const Color(0x8C04231A),
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                onPressed: _turn,
                tooltip: label,
                constraints:
                    const BoxConstraints.tightFor(width: 48, height: 48),
                icon: Icon(
                    _shouldPlay
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}
