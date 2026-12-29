import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_plate.dart';
import 'package:syriapharmacy/features/auth/widgets/code_picker_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A field of a form: a quiet plate that says its own name. The name goes up over what is written, the line round it is lit while it is
/// written in, and what is wrong with it is said right under it.
class CustomTextFieldWidget extends StatefulWidget {
  const CustomTextFieldWidget({
    super.key,
    this.controller,
    this.focusNode,
    this.nextFocus,
    this.labelText,
    this.hintText,
    this.required = false,
    this.inputType = TextInputType.text,
    this.inputAction = TextInputAction.next,
    this.capitalization = TextCapitalization.none,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onTap,
    this.maxLines = 1,
    this.textAlign = TextAlign.start,
    this.isEnabled = true,
    this.readOnly = false,
    this.isPassword = false,
    this.isAmount = false,
    this.showCodePicker = false,
    this.countryDialCode,
    this.onCountryChanged,
    this.icon,
    this.suffix,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final FocusNode? nextFocus;
  final String? labelText;

  /// An example of what is written here, or what to write where the field has no name.
  final String? hintText;
  final bool required;
  final TextInputType inputType;
  final TextInputAction inputAction;
  final TextCapitalization capitalization;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final int maxLines;
  final TextAlign textAlign;
  final bool isEnabled;
  final bool readOnly;
  final bool isPassword;
  final bool isAmount;

  /// Before a telephone number, the code of its country.
  final bool showCodePicker;
  final String? countryDialCode;
  final ValueChanged<CountryCode>? onCountryChanged;
  final IconData? icon;
  final Widget? suffix;

  @override
  State<CustomTextFieldWidget> createState() => _CustomTextFieldWidgetState();
}

class _CustomTextFieldWidgetState extends State<CustomTextFieldWidget> {
  bool _isHidden = true;

  bool get _isWrittenFromTheLeft =>
      widget.inputType == TextInputType.phone ||
      widget.inputType == TextInputType.emailAddress ||
      widget.inputType == TextInputType.url;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      validator: widget.validator,
      maxLines: widget.maxLines,
      readOnly: widget.readOnly,
      enabled: widget.isEnabled,
      onTap: widget.onTap,
      onChanged: widget.onChanged,
      onFieldSubmitted: (_) => widget.nextFocus?.requestFocus(),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      obscureText: widget.isPassword && _isHidden,
      textInputAction: widget.inputAction,
      textCapitalization: widget.capitalization,
      keyboardType: widget.inputType,
      autofillHints: _autofillHints,
      inputFormatters: _formatters,
      // A number with its country's plus, and an address of mail, are written from the left in every language.
      textDirection: _isWrittenFromTheLeft ? TextDirection.ltr : null,
      textAlign: _isWrittenFromTheLeft &&
              widget.textAlign == TextAlign.start &&
              Directionality.of(context) == TextDirection.rtl
          ? TextAlign.right
          : widget.textAlign,
      cursorColor: palette.primary,
      style: textMedium.copyWith(
          fontSize: 16,
          height: 1.4,
          color: widget.isEnabled ? palette.text : palette.mutedText),
      decoration: fieldPlate(
        look,
        label: widget.labelText,
        isRequired: widget.required,
        hint: widget.hintText,
        before: _before(look),
        after: widget.isPassword ? _eye(palette.mutedText) : widget.suffix,
      ).copyWith(alignLabelWithHint: widget.maxLines > 1),
    );
  }

  Widget? _before(LavkooLook look) {
    if (widget.showCodePicker) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        CodePickerWidget(
            initialSelection: widget.countryDialCode,
            onChanged: widget.onCountryChanged),
        Container(width: 1, height: 26, color: look.garden.strongLine),
        const SizedBox(width: 12),
      ]);
    }
    return widget.icon == null
        ? null
        : Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, end: 10),
            child: Icon(widget.icon, size: 21, color: look.garden.sandText),
          );
  }

  Widget _eye(Color ink) => IconButton(
        tooltip: getTranslated(
            _isHidden ? 'show_the_password' : 'hide_the_password', context),
        icon: Icon(
            _isHidden
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 21,
            color: ink),
        onPressed: () => setState(() => _isHidden = !_isHidden),
      );

  List<String>? get _autofillHints => switch (widget.inputType) {
        TextInputType.name => const [AutofillHints.name],
        TextInputType.emailAddress => const [AutofillHints.email],
        TextInputType.phone => const [AutofillHints.telephoneNumber],
        TextInputType.streetAddress => const [AutofillHints.fullStreetAddress],
        TextInputType.url => const [AutofillHints.url],
        TextInputType.visiblePassword => const [AutofillHints.password],
        _ => null,
      };

  List<TextInputFormatter>? get _formatters {
    if (widget.inputType == TextInputType.phone) {
      return [FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))];
    }
    return widget.isAmount
        ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
        : widget.inputFormatters;
  }
}
