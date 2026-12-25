import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where something is looked for by its name: the glass on one side, what clears it and what starts it on the other.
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
    final palette = look.palette;
    final corners = BorderRadius.circular(look.shape.radiusButton.clamp(0, 28));
    OutlineInputBorder edge(Color color, [double width = 1]) =>
        OutlineInputBorder(
            borderRadius: corners,
            borderSide: BorderSide(color: color, width: width));

    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSearch,
      style: textMedium.copyWith(fontSize: 15, color: palette.text),
      decoration: InputDecoration(
        filled: true,
        fillColor: palette.surface,
        hintText: widget.hint,
        hintMaxLines: 1,
        hintStyle: textRegular.copyWith(fontSize: 15, color: palette.mutedText),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        border: edge(palette.border),
        enabledBorder: edge(palette.border),
        focusedBorder: edge(palette.primary, 1.6),
        suffixIconConstraints:
            const BoxConstraints(minHeight: 48, minWidth: 48),
        suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
          if (widget.controller.text.isNotEmpty)
            IconButton(
              tooltip: getTranslated('clear', context),
              icon:
                  Icon(Icons.close_rounded, size: 20, color: palette.mutedText),
              onPressed: () {
                widget.controller.clear();
                widget.onClear?.call();
              },
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: IconButton(
              tooltip: getTranslated('search', context),
              style: IconButton.styleFrom(
                  backgroundColor: palette.primary,
                  foregroundColor: palette.onPrimary,
                  minimumSize: const Size.square(40),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  shape: RoundedRectangleBorder(borderRadius: corners)),
              icon: const Icon(Icons.search_rounded, size: 21),
              onPressed: () => widget.onSearch(widget.controller.text),
            ),
          ),
        ]),
      ),
    );
  }
}
