import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:syriapharmacy/theme/experience/phone_strength.dart';

/// Decides which panes of glass may really blur what is behind them.
///
/// Blur is the one effect here that can cost a frame. So only as many panes as the theme allows are
/// blurred at once, the ones that have been on screen longest first, and none at all on a phone
/// that shows it cannot keep up. A pane that is refused looks the same and is only less clear.
class GlassBudget extends ChangeNotifier {
  GlassBudget({PhoneStrength? phone}) : _phone = phone ?? PhoneStrength() {
    _phone.addListener(_announce);
  }

  static final GlassBudget instance =
      GlassBudget(phone: PhoneStrength.instance);

  final PhoneStrength _phone;

  /// The answer the device would give, forced in a test.
  @visibleForTesting
  static bool? debugDeviceIsWeak;

  static const int _window = 60;

  /// Nine frames in ten should be drawn within this.
  static const Duration _budgetOfAFrame = Duration(milliseconds: 16);

  /// Later than this, and every other frame is missed.
  static const Duration _farTooLong = Duration(milliseconds: 33);

  final List<Object> _visible = [];
  final List<Duration> _frames = [];
  bool _isWatching = false;
  int _slowWindows = 0;
  bool _isAnnouncing = false;

  void show(Object pane) {
    if (_visible.contains(pane)) return;
    _visible.add(pane);
    _watchFrames();
    _announce();
  }

  void hide(Object pane) {
    if (_visible.remove(pane)) _announce();
  }

  bool isLive(Object pane, {required int most}) {
    final place = _visible.indexOf(pane);
    return place >= 0 && place < most && !isDeviceWeak;
  }

  bool get isDeviceWeak =>
      debugDeviceIsWeak ??
      (_phone.level != Strength.strong ||
          (!kIsWeb && Platform.numberOfProcessors < 4));

  /// Weighs one run of frames. One slow run may be a page opening; two are the phone's answer.
  @visibleForTesting
  void judge(List<Duration> frames) {
    final sorted = [...frames]..sort();
    final slow = sorted[(sorted.length * .9).floor()];
    _slowWindows = slow > _budgetOfAFrame ? _slowWindows + 1 : 0;
    if (_slowWindows < 2) return;

    _phone.isTooSlow(greatly: slow > _farTooLong);
    if (_isWatching) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
    _announce();
  }

  void _watchFrames() {
    if (_isWatching) return;
    _isWatching = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void _onTimings(List<FrameTiming> timings) {
    if (_visible.isEmpty) return;
    _frames.addAll(timings.map((frame) => frame.rasterDuration));
    if (_frames.length < _window) return;
    judge(_frames);
    _frames.clear();
  }

  /// Panes come and go while a frame is being built, and nobody may be told before it is done.
  void _announce() {
    if (_isAnnouncing) return;
    _isAnnouncing = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _isAnnouncing = false;
      notifyListeners();
    });
  }
}
