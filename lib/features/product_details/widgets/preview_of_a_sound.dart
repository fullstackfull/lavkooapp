import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// Plays a sound: its product in a round window, a ring of light round it that closes as it is heard, and one button in the middle.
class PreviewOfASound extends StatefulWidget {
  const PreviewOfASound({
    super.key,
    required this.url,
    required this.photo,
    required this.onFailure,
  });

  final String url;
  final String photo;

  /// Is told when the phone does not play it.
  final VoidCallback onFailure;

  @override
  State<PreviewOfASound> createState() => _PreviewOfASoundState();
}

class _PreviewOfASoundState extends State<PreviewOfASound> {
  final AudioPlayer _player = AudioPlayer();
  late final List<StreamSubscription<Object?>> _told = [
    _player.onDurationChanged.listen((whole) => setState(() => _whole = whole)),
    _player.onPositionChanged.listen((place) => setState(() => _place = place)),
    _player.onPlayerStateChanged.listen(
        (state) => setState(() => _isPlaying = state == PlayerState.playing)),
  ];

  bool _isPlaying = false;
  bool _isAwaited = false;
  Duration _whole = Duration.zero;
  Duration _place = Duration.zero;

  static const double _size = 208;
  static const double _ring = 14;

  double get _heard => _whole == Duration.zero
      ? 0
      : (_place.inMilliseconds / _whole.inMilliseconds).clamp(0, 1);

  @override
  void initState() {
    super.initState();
    _told;
  }

  @override
  void dispose() {
    for (final one in _told) {
      one.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    setState(() => _isAwaited = true);
    try {
      await _player.play(UrlSource(widget.url));
    } on Exception {
      widget.onFailure();
    }
    if (mounted) setState(() => _isAwaited = false);
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        _cover(context),
        const SizedBox(height: 16),
        _way(context),
      ]);

  Widget _cover(BuildContext context) => SizedBox.square(
        dimension: _size,
        child: CustomPaint(
          painter: _Heard(_heard, look: LavkooLook.of(context)),
          child: Stack(alignment: Alignment.center, children: [
            Padding(
              padding: const EdgeInsets.all(_ring),
              child: LavkooWindow(
                outline: RoundOutline.all(_size / 2 - _ring),
                child: CustomImageWidget(image: widget.photo),
              ),
            ),
            LavkooRoundGlass(
              icon: _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              label: getTranslated(
                      _isPlaying ? 'stop_the_sound' : 'play_the_sound',
                      context) ??
                  '',
              size: 64,
              isLit: true,
              onTap: _isAwaited
                  ? null
                  : _isPlaying
                      ? _player.pause
                      : _play,
              child: _isAwaited
                  ? LavkooRings(
                      width: 30, color: LavkooLook.of(context).garden.lampInk)
                  : null,
            ),
          ]),
        ),
      );

  Widget _way(BuildContext context) {
    final look = LavkooLook.of(context);
    Text time(Duration time) =>
        Text(_written(time), style: look.figure(15, color: look.palette.text));

    // A sound runs from the left in every language, as its time does.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(children: [
        time(_place),
        Expanded(
          child: Slider(
            value: _heard,
            onChanged: _whole == Duration.zero
                ? null
                : (share) => _player.seek(_whole * share),
          ),
        ),
        time(_whole),
      ]),
    );
  }

  static String _written(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';
}

/// The ring round the window: a line all the way, and the light on it as far as was heard.
class _Heard extends CustomPainter {
  const _Heard(this.share, {required this.look});

  final double share;
  final LavkooLook look;

  static const double _thick = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final way = (Offset.zero & size).deflate(_thick / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _thick;

    canvas
      ..drawOval(way, line..color = look.garden.strongLine)
      ..drawArc(way, -math.pi / 2, math.pi * 2 * share, false,
          line..color = look.garden.sand);
  }

  @override
  bool shouldRepaint(_Heard old) => old.share != share || old.look != look;
}
