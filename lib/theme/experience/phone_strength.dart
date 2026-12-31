import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How much a phone can be asked for, the least first.
enum Strength {
  /// No blur, nothing that moves on its own, pictures at about their size on paper.
  weak(pixels: 1.5, ahead: .4),

  /// No blur, and pictures no finer than an eye tells.
  middle(pixels: 2, ahead: .7),

  /// Everything as it was drawn.
  strong(pixels: double.infinity, ahead: 1);

  const Strength({required this.pixels, required this.ahead});

  /// The most pixels a picture is decoded to for one of the page's.
  final double pixels;

  /// How many screens below the one that is read are made ready.
  final double ahead;

  static Strength lowest(Strength one, Strength other) =>
      values[math.min(one.index, other.index)];
}

/// The one answer to what this phone keeps up with: its memory, the frames it was seen to draw, and how fast its connection answers.
/// Blur, movement, sliders and the size of pictures ask here and nowhere else.
///
/// What was learnt is kept for the next start, so that a weak phone is not tried anew each time, and is forgotten after a while, for a phone
/// may have been hot or busy.
class PhoneStrength extends ChangeNotifier {
  PhoneStrength({SharedPreferences? settings, DateTime Function()? now})
      : _now = now ?? DateTime.now {
    if (settings != null) remember(settings);
  }

  static final PhoneStrength instance = PhoneStrength();

  static const String key = 'lavkoo_phone_strength';
  static const Duration _isBelieved = Duration(days: 14);

  /// In megabytes, a little under what is written on the box: a phone keeps some for itself.
  static const int _littleMemory = 2300;
  static const int _someMemory = 3300;

  static const Duration _aSlowAnswer = Duration(milliseconds: 2500);
  static const int _answersWeighed = 4;

  final DateTime Function() _now;
  SharedPreferences? _settings;
  Strength _memory = Strength.strong;
  Strength _frames = Strength.strong;
  final List<Duration> _answers = <Duration>[];

  /// Of the phone itself.
  Strength get level => Strength.lowest(_memory, _frames);

  /// For what has to come over the connection first.
  Strength get forPictures =>
      _isSlowToAnswer ? Strength.lowest(level, Strength.middle) : level;

  bool get _isSlowToAnswer =>
      _answers.length == _answersWeighed &&
      _answers.every((Duration one) => one > _aSlowAnswer);

  /// Takes up what an earlier start learnt.
  void remember(SharedPreferences settings) {
    _settings = settings;
    final List<String> kept = (settings.getString(key) ?? '').split('|');
    if (kept.length != 3) return;

    final int? day = int.tryParse(kept[2]);
    final Strength? memory = Strength.values.asNameMap()[kept[0]];
    final Strength? frames = Strength.values.asNameMap()[kept[1]];
    if (day == null || memory == null || frames == null) return;

    _memory = memory;
    if (_now().difference(DateTime.fromMillisecondsSinceEpoch(day)) <
        _isBelieved) {
      _frames = frames;
    }
    notifyListeners();
  }

  /// Its memory in megabytes, or null where the phone does not say.
  void hasMemory(int? megabytes) {
    if (megabytes == null || megabytes <= 0) return;

    final Strength found = megabytes <= _littleMemory
        ? Strength.weak
        : megabytes <= _someMemory
            ? Strength.middle
            : Strength.strong;
    if (found == _memory) return;
    _memory = found;
    _learnt();
  }

  /// It was seen not to keep up; [greatly] where it missed every other frame.
  void isTooSlow({bool greatly = false}) {
    final Strength found =
        Strength.lowest(_frames, greatly ? Strength.weak : Strength.middle);
    if (found == _frames) return;
    _frames = found;
    _learnt();
  }

  /// How long the shop let the phone wait for something that is only read.
  void wasAnsweredIn(Duration time) {
    final Strength before = forPictures;
    _answers.add(time);
    if (_answers.length > _answersWeighed) _answers.removeAt(0);
    if (forPictures != before) notifyListeners();
  }

  void _learnt() {
    _settings?.setString(key,
        '${_memory.name}|${_frames.name}|${_now().millisecondsSinceEpoch}');
    notifyListeners();
  }
}
