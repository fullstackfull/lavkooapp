import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/theme/experience/theme_reveal.dart';

/// Switches between the light and the dark of a signature look, the new colours spreading from
/// where it was tapped. It is not there at all where the shop leaves no choice.
class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key, required this.builder});

  final Widget Function(bool isDark, VoidCallback toggle) builder;

  @override
  Widget build(BuildContext context) => Consumer<ThemeController>(
        builder: (context, theme, _) => theme.canToggle
            ? builder(theme.darkTheme,
                () => ThemeReveal.change(context, theme.toggleTheme))
            : const SizedBox.shrink(),
      );
}
