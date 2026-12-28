import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Stands where a page would show what it asked the shop for and got no answer to.
///
/// Where the shop cannot be reached at all, the page says so itself, over everything on it. Where it answered with a refusal, that is said
/// here, with a way to ask once more, which tells that it is asking.
class LavkooAskAgain extends StatefulWidget {
  const LavkooAskAgain({super.key, required this.onAsk, this.title});

  final Future<void> Function() onAsk;

  /// What did not come. Where nothing is said, that the shop could not answer.
  final String? title;

  @override
  State<LavkooAskAgain> createState() => _LavkooAskAgainState();
}

class _LavkooAskAgainState extends State<LavkooAskAgain> {
  static const double _size = 176;

  bool _isAsking = false;

  Future<void> _ask() async {
    setState(() => _isAsking = true);
    await widget.onAsk();
    if (mounted) setState(() => _isAsking = false);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: ShopsAnswer.trouble,
        builder: (context, trouble, _) => trouble == null
            ? LavkooEmpty(
                scene: LavkooScene.candleOut,
                size: _size,
                title: widget.title ??
                    getTranslated('internal_server_error', context)!,
                action: CustomButton(
                    buttonText: getTranslated('RETRY', context),
                    isLoading: _isAsking,
                    onTap: _ask),
              )
            : const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: LavkooStill(LavkooScene.candleOut,
                      size: _size, hasHalo: true),
                ),
              ),
      );
}
