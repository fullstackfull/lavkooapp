import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';

import 'package:syriapharmacy/localization/language_constrants.dart';

class PriceRangeInputField extends StatelessWidget {
  final String title;
  final TextEditingController textEditingController;
  final String hintText;
  final Function(String data)? onInputChanged;
  const PriceRangeInputField(
      {required this.title,
      required this.textEditingController,
      required this.hintText,
      this.onInputChanged,
      super.key});

  @override
  Widget build(BuildContext context) {
    return CustomTextFieldWidget(
      labelText: getTranslated(title, context),
      hintText: hintText,
      isShowBorder: true,
      controller: textEditingController,
      inputType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onInputChanged,
    );
  }
}
