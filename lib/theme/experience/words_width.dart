import 'package:flutter/material.dart';

/// How wide [words] are on one line, written in [style] at the size the reader asked for.
double widthOfWords(BuildContext context, String words, TextStyle style,
    {TextScaler? scaler}) {
  final text = TextPainter(
    text: TextSpan(
        text: words, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: Directionality.of(context),
    textScaler: scaler ?? MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = text.width;
  text.dispose();
  return width;
}
