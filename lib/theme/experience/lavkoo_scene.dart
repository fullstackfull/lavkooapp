import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// LAVKOO's own objects, photographed in LAVKOO's own light. Each is used for one thing only, so
/// that a customer comes to know it.
enum LavkooScene {
  /// The basket holds nothing.
  bagEmpty('bag_empty'),
  bagFull('bag_full'),

  /// Notifications.
  bell('bell'),
  bottleEmpty('bottle_empty'),
  bottleLow('bottle_low'),
  bottleFull('bottle_full'),

  /// No connection, or the shop does not answer.
  candleOut('candle_out'),

  /// The wallet and the ways to pay.
  card('card'),

  /// Messages.
  chat('chat'),

  /// Delivered.
  door('door'),
  gift('gift'),

  /// Favourites.
  heart('heart'),

  /// Waiting for an answer.
  hourglass('hourglass'),

  /// No figures yet.
  lipstickChart('lipstick_chart'),

  /// Not for this reader.
  lock('lock'),
  megaphone('megaphone'),

  /// Sent back.
  parcel('parcel'),

  /// Being prepared.
  parcelOpen('parcel_open'),

  /// Addresses.
  pin('pin'),

  /// Confirmed.
  receipt('receipt'),
  rings('rings'),

  /// Cancelled, or not joined.
  ringsApart('rings_apart'),

  /// Nothing was found.
  searchNone('search_none'),

  /// No products here.
  shelf('shelf'),

  /// Reviews.
  star('star'),

  /// Coupons.
  ticket('ticket'),

  /// On the way.
  van('van');

  const LavkooScene(this._file);

  final String _file;

  String get asset => 'assets/scenes/$_file.webp';
}

/// The same objects moving: films laid out frame beside frame in one picture.
enum LavkooFilm {
  /// Two rings close: something succeeded.
  ringsLink('rings_link', frames: 17, width: 351, height: 212, time: 1000),

  /// The parcel is packed.
  parcelPack('parcel_pack', frames: 20, width: 256, height: 240, time: 1300),

  /// The door opens: delivered.
  doorOpen('door_open', frames: 18, width: 227, height: 240, time: 900),

  /// The glass turns while something is waited for.
  sandTurn('sand_turn',
      frames: 18, width: 239, height: 240, time: 1800, turns: 4),

  /// The van on its way.
  vanDrive('van_drive',
      frames: 12, width: 333, height: 200, time: 600, turns: 5),

  /// How full a bottle is, from empty to full: a level and no movement of its own.
  bottleLevel('bottle_level', frames: 13, width: 112, height: 280, time: 0);

  const LavkooFilm(
    this._file, {
    required this.frames,
    required this.width,
    required this.height,
    required this.time,
    this.turns = 1,
  });

  final String _file;
  final int frames;
  final int width;
  final int height;

  /// Of one turn, in milliseconds.
  final int time;

  /// How often it plays before it rests. Nothing here moves for ever.
  final int turns;

  String get asset => 'assets/scenes/$_file-strip.webp';
  double get aspect => width / height;
}

/// One of the objects, standing still, with the light it needs to be seen after dark.
class LavkooStill extends StatelessWidget {
  const LavkooStill(this.scene,
      {super.key, this.size = 160, this.hasHalo = false});

  final LavkooScene scene;
  final double size;

  /// Whether a field of light lies behind it, where it stands on the bare ground of a page.
  final bool hasHalo;

  /// Every still is this wide.
  static const int _pixels = 480;

  @override
  Widget build(BuildContext context) {
    final object = Image.asset(
      scene.asset,
      width: size,
      height: size,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
          .round()
          .clamp(1, _pixels),
      excludeFromSemantics: true,
    );
    return hasHalo ? LavkooHalo(size: size, child: object) : object;
  }
}

/// A field of light behind a thing, as wide as the thing is and half again.
class LavkooHalo extends StatelessWidget {
  const LavkooHalo({super.key, required this.size, required this.child});

  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final light = look.isDark
        ? look.garden.sand.withValues(alpha: .20)
        : Colors.white.withValues(alpha: .85);
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -size * .28,
          right: -size * .28,
          top: -size * .22,
          bottom: -size * .22,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [light, light.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// A film of [LavkooFilm]: it plays as it comes onto the screen and rests on its last frame, or
/// stands at [level] where it is told how far it has come.
class LavkooFilmStrip extends StatefulWidget {
  const LavkooFilmStrip(
    this.film, {
    super.key,
    this.height = 160,
    this.level,
    this.onEnd,
  });

  final LavkooFilm film;
  final double height;

  /// From nothing to all of it, for a film that is a measure.
  final double? level;
  final VoidCallback? onEnd;

  @override
  State<LavkooFilmStrip> createState() => _LavkooFilmStripState();
}

class _LavkooFilmStripState extends State<LavkooFilmStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _played = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.film.time * widget.film.turns),
  );
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener(_begin);
  ImageInfo? _strip;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = AssetImage(widget.film.asset)
        .resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  void _begin(ImageInfo strip, bool _) {
    _strip?.dispose();
    setState(() => _strip = strip);
    if (widget.level != null || _played.value > 0) return;
    if (LavkooMotion.of(context).distance == 0) {
      _played.value = 1;
      widget.onEnd?.call();
    } else {
      _played.forward().whenComplete(() => widget.onEnd?.call());
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _strip?.dispose();
    _played.dispose();
    super.dispose();
  }

  int get _frame {
    final film = widget.film;
    if (widget.level case final level?) {
      return (level.clamp(0, 1) * (film.frames - 1)).round();
    }
    final turned = _played.value * film.turns;
    return _played.isCompleted
        ? film.frames - 1
        : ((turned % 1) * film.frames).floor();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          width: widget.height * widget.film.aspect,
          height: widget.height,
          child: _strip == null
              ? null
              : AnimatedBuilder(
                  animation: _played,
                  builder: (context, _) => CustomPaint(
                      painter: _FramePainter(_strip!, widget.film, _frame)),
                ),
        ),
      );
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.strip, this.film, this.frame);

  final ImageInfo strip;
  final LavkooFilm film;
  final int frame;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawImageRect(
        strip.image,
        Rect.fromLTWH(frame * film.width.toDouble(), 0, film.width.toDouble(),
            film.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.frame != frame || old.strip != strip;
}
