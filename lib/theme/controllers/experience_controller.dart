import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/experience_contract.dart';

/// Holds the look the shop published, and how much the shopper wants it to move.
///
/// The look is kept on the phone apart from the page it came with, so the first frame of the next
/// launch is already drawn in it, before anything is asked of the network. Only the server saying
/// so takes it off: a request that fails says nothing. Every storefront has a look of its own.
class ExperienceController extends ChangeNotifier {
  ExperienceController({this.sharedPreferences, this.themeController}) {
    _published = _kept();
    final chosen = sharedPreferences?.getString(_motionKey);
    _motionLevel = levels.contains(chosen) ? chosen : null;
    themeController?.followShop(_published?.appearance);
  }

  final SharedPreferences? sharedPreferences;
  final ThemeController? themeController;

  static String get _lookKey => StorefrontScope.current == null
      ? 'lavkoo_look'
      : 'lavkoo_look_${StorefrontScope.current}';
  static const String _motionKey = 'lavkoo_motion_level';

  static final List<String> levels =
      ExperienceContract.motionLevels.keys.toList(growable: false);

  Experience? _published;
  String? _motionLevel;

  /// The look to draw, moving as the shopper chose. Null under a classic theme.
  Experience? get experience => _published?.movingAs(_motionLevel);

  /// The shopper's own level of movement, or null while they leave it to the theme.
  String? get motionLevel => _motionLevel;

  /// Wears what a page of the server says its look is; null is a classic theme. A draft is worn and
  /// never kept: it belongs to the merchant looking at it, not to the next launch.
  void take(Experience? look, {bool isDraft = false}) {
    if (!isDraft) _keep(look);
    _wear(look);
  }

  /// Wears what was last seen of the storefront the customer has come to, or nothing: the look of the
  /// one they left is not its own, however long its answer takes.
  void wearTheStorefronts() => _wear(_kept());

  void _wear(Experience? look) {
    if (look == _published) return;

    _published = look;
    themeController?.followShop(look?.appearance);
    notifyListeners();
  }

  void chooseMotion(String? level) {
    if (level == _motionLevel) return;

    _motionLevel = level;
    level == null
        ? sharedPreferences?.remove(_motionKey)
        : sharedPreferences?.setString(_motionKey, level);
    notifyListeners();
  }

  Experience? _kept() {
    final written = sharedPreferences?.getString(_lookKey);
    if (written == null) return null;
    try {
      return Experience.fromJson(json.decode(written));
    } on FormatException {
      return null;
    }
  }

  void _keep(Experience? look) {
    if (look == _kept()) return;

    look == null
        ? sharedPreferences?.remove(_lookKey)
        : sharedPreferences?.setString(_lookKey, json.encode(look.toJson()));
  }
}
