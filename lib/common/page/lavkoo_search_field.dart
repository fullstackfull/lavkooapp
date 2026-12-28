import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where something is looked for by its name: a well let into the ground, with what clears it and
/// the lamp that starts it at its end.
class LavkooSearchField extends StatefulWidget {
  const LavkooSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSearch,
    this.onChanged,
    this.onClear,
    this.focusNode,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;

  /// Told what was written, also when nothing was.
  final ValueChanged<String> onSearch;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final FocusNode? focusNode;
  final bool autofocus;

  /// How every field of the shop that something is looked for with is drawn.
  static InputDecoration drawnOn(LavkooLook look,
      {required String hint, Widget? before, Widget? after}) {
    final garden = look.garden;
    OutlineInputBorder edge(Color color, [double width = 1]) =>
        OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(99)),
            borderSide: BorderSide(color: color, width: width));

    return InputDecoration(
      filled: true,
      fillColor: look.isDark ? garden.fill : look.palette.surface,
      hintText: hint,
      hintMaxLines: 1,
      hintStyle:
          textRegular.copyWith(fontSize: 15, color: look.palette.mutedText),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      border: edge(garden.strongLine),
      enabledBorder: edge(garden.strongLine),
      focusedBorder: edge(garden.sand, 1.6),
      prefixIcon: before,
      suffixIconConstraints: const BoxConstraints(minHeight: 48, minWidth: 48),
      suffixIcon: after,
    );
  }

  @override
  State<LavkooSearchField> createState() => _LavkooSearchFieldState();
}

class _LavkooSearchFieldState extends State<LavkooSearchField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_redraw);
  }

  @override
  void didUpdateWidget(LavkooSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller == widget.controller) return;
    old.controller.removeListener(_redraw);
    widget.controller.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSearch,
      style: textMedium.copyWith(fontSize: 15, color: look.palette.text),
      scrollPadding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
      decoration: LavkooSearchField.drawnOn(
        look,
        hint: widget.hint,
        after: Row(mainAxisSize: MainAxisSize.min, children: [
          if (widget.controller.text.isNotEmpty)
            IconButton(
              tooltip: getTranslated('clear', context),
              icon: Icon(Icons.close_rounded,
                  size: 20, color: look.palette.mutedText),
              onPressed: () {
                widget.controller.clear();
                widget.onClear?.call();
              },
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 2),
            child: IconButton(
              tooltip: getTranslated('search', context),
              padding: EdgeInsets.zero,
              icon: LavkooRoundPlate(
                size: 42,
                isLit: true,
                child: Icon(Icons.search_rounded,
                    size: 21, color: look.garden.lampInk),
              ),
              onPressed: () => widget.onSearch(widget.controller.text),
            ),
          ),
        ]),
      ),
    );
  }
}
