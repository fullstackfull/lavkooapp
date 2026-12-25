import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController with ChangeNotifier {
  final SharedPreferences? sharedPreferences;
  ThemeController({required this.sharedPreferences}) {
    _loadCurrentTheme();
  }

  bool _darkTheme = false;
  bool get darkTheme => _darkTheme;

  /// What the shop's look says about light and dark. Null under a classic theme, which says nothing.
  ExperienceAppearance? _shop;

  bool get canToggle => _shop?.allowToggle ?? true;

  /// Follows the shop where the shopper has not chosen, and where the shop leaves no choice. What the
  /// shopper chose is kept either way.
  void followShop(ExperienceAppearance? appearance) {
    _shop = appearance;
    followDevice();
  }

  /// Reads the phone's own light or dark again, for a shop whose look follows it.
  void followDevice() {
    final wasDark = _darkTheme;
    _darkTheme = _resolve();
    if (_darkTheme != wasDark) notifyListeners();
  }

  bool _resolve() {
    final chosen = sharedPreferences?.getBool(AppConstants.theme);
    if (_shop == null || (canToggle && chosen != null)) return chosen ?? false;

    return switch (_shop!.colorMode) {
      LookColorMode.light => false,
      LookColorMode.dark => true,
      LookColorMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };
  }

  void toggleTheme() {
    _darkTheme = !_darkTheme;
    sharedPreferences!.setBool(AppConstants.theme, _darkTheme);
    notifyListeners();
  }

  /// Persists the theme WITHOUT notifying listeners (avoids rebuilding ThemeProvider).
  void toggleThemeSilent() {
    _darkTheme = !_darkTheme;
    sharedPreferences!.setBool(AppConstants.theme, _darkTheme);
  }

  void _loadCurrentTheme() async {
    _darkTheme = sharedPreferences!.getBool(AppConstants.theme) ?? false;
    notifyListeners();
  }

  Color? selectedPrimaryColor;
  Color? selectedSecondaryColor;

  void setThemeColor({Color? primaryColor, Color? secondaryColor}) {
    selectedPrimaryColor = primaryColor;
    selectedSecondaryColor = secondaryColor;

    notifyListeners();
  }
}
