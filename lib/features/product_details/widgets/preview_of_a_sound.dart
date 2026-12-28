import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';

/// Plays a sound: where it is, how long it is, and one button.
class PreviewOfASound extends StatefulWidget {
  const PreviewOfASound({super.key, required this.url});

  final String url;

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
  Duration _whole = Duration.zero;
  Duration _place = Duration.zero;

  @override
  void dispose() {
    for (final one in _told) {
      one.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  static String _written(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final most = _whole.inMilliseconds.toDouble();
    Text time(Duration time) =>
        Text(_written(time), style: look.figure(15, color: look.palette.text));

    return LavkooPane(
      kind: PaneKind.inset,
      outline: RoundOutline(look.cardCorners),
      padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 18, 8),
      // A sound runs from the left in every language, as its time does.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [
          LavkooRoundGlass(
            icon: _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            label: getTranslated(
                    _isPlaying ? 'stop_the_sound' : 'play_the_sound',
                    context) ??
                '',
            isLit: true,
            onTap: () => _isPlaying
                ? _player.pause()
                : _player.play(UrlSource(widget.url)),
          ),
          Expanded(
            child: Slider(
              value: _place.inMilliseconds.toDouble().clamp(0, most),
              max: most,
              onChanged: most == 0
                  ? null
                  : (to) => _player.seek(Duration(milliseconds: to.round())),
            ),
          ),
          time(_place == Duration.zero ? _whole : _place),
        ]),
      ),
    );
  }
}
