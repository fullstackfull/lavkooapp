import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/only_https.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the shop promises for everything it sells, as it wrote it: signs in one row, a hairline
/// between them.
class PromiseWidget extends StatelessWidget {
  const PromiseWidget({super.key});

  static const double _least = 86;

  @override
  Widget build(BuildContext context) {
    final config = context.watch<SplashController>().configModel;
    final promises = [
      for (final one in config?.companyReliability ?? const [])
        if (one.status == 1) one,
    ];
    if (config?.activeTheme != 'default' || promises.isEmpty) {
      return const SizedBox.shrink();
    }
    final line = LavkooLook.of(context).garden.line;

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: LayoutBuilder(
        builder: (context, room) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (index, one) in promises.indexed) ...[
                if (index > 0) VerticalDivider(width: 1, color: line),
                SizedBox(
                  width: ((room.maxWidth - 24) / promises.length - 1)
                      .clamp(_least, double.infinity),
                  child: _Promise(one),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _Promise extends StatelessWidget {
  const _Promise(this.promise);

  final CompanyReliability promise;

  static const double _sign = 28;

  static const Map<String, IconData> _signs = {
    'delivery_info': Icons.local_shipping_outlined,
    'safe_payment': Icons.lock_outline_rounded,
    'return_policy': Icons.replay_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final sign = promise.imageFullUrl?.path ?? '';
    final blank = Icon(_signs[promise.item] ?? Icons.verified_outlined,
        size: _sign, color: look.garden.sandText);
    final written = promise.title ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(children: [
        sign.isEmpty
            ? blank
            : CachedNetworkImage(
                imageUrl: onlyHttps(sign),
                width: _sign,
                height: _sign,
                fit: BoxFit.contain,
                color: look.garden.sandText,
                errorWidget: (_, __, ___) => blank,
                placeholder: (_, __) =>
                    const SizedBox.square(dimension: _sign)),
        const SizedBox(height: 10),
        LavkooWholeWords(Text(
            // The panel hands out its own unwritten ones as the name of a setting.
            getTranslated(written, context) ?? written.replaceAll('_', ' '),
            textAlign: TextAlign.center,
            style: textMedium.copyWith(
                fontSize: 13, height: 1.45, color: look.palette.text))),
      ]),
    );
  }
}
