import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Words of which only the first [height] are seen until the reader asks for the rest.
///
/// Where all of them are seen already there is nothing to ask for, and no button.
class FoldedWords extends StatefulWidget {
  const FoldedWords(
      {super.key,
      required this.height,
      required this.side,
      required this.child});

  final double height;
  final CrossAxisAlignment side;
  final Widget child;

  @override
  State<FoldedWords> createState() => _FoldedWordsState();
}

class _FoldedWordsState extends State<FoldedWords> {
  bool _isLonger = false;
  bool _isOpen = false;

  bool _measure(ScrollMetrics metrics) {
    final isLonger = metrics.maxScrollExtent > 4;
    if (!_isOpen && isLonger != _isLonger) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _isLonger = isLonger);
      });
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final primary = ThemeStyle.of(context).primary;
    final isFolded = _isLonger && !_isOpen;
    final words = NotificationListener<ScrollMetricsNotification>(
      onNotification: (told) => _measure(told.metrics),
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: _isOpen ? double.infinity : widget.height),
        child: SingleChildScrollView(
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          child: widget.child,
        ),
      ),
    );

    return Column(crossAxisAlignment: widget.side, children: [
      ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (box) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, .6, 1],
          colors: [
            Colors.black,
            Colors.black,
            isFolded ? Colors.transparent : Colors.black,
          ],
        ).createShader(box),
        child: words,
      ),
      if (_isLonger)
        Semantics(
          expanded: _isOpen,
          child: TextButton(
            onPressed: () => setState(() => _isOpen = !_isOpen),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: EdgeInsets.zero,
              foregroundColor: primary,
            ),
            child: Text(
              getTranslated(_isOpen ? 'view_less' : 'read_more', context) ?? '',
              style: TextStyle(
                color: primary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                decorationColor: primary,
              ),
            ),
          ),
        ),
    ]);
  }
}
