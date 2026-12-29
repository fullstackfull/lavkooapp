import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The drawing of the shop behind a name the builder offers, or null for one it does not.
IconData? iconNamed(String? name) =>
    switch ((name ?? '').trim().toLowerCase()) {
      'support' || 'headset' || 'headphones' => Icons.headphones_outlined,
      'secure' || 'lock' || 'shield' => Icons.lock_outline_rounded,
      'shipping' || 'truck' || 'delivery' => Icons.local_shipping_outlined,
      'authentic' => Icons.verified_user_outlined,
      'returns' => Icons.replay_rounded,
      'gift' => Icons.card_giftcard_rounded,
      'star' => Icons.star_outline_rounded,
      'heart' => Icons.favorite_border_rounded,
      _ => null,
    };

/// A small picture or a drawing in a round field, and what is said beside it.
class IconAndWords extends StatelessWidget {
  const IconAndWords({
    super.key,
    required this.settings,
    this.titleColor,
    this.subtitleColor,
    this.signColor,
    this.signGround,
    this.hasSubtitle = true,
    this.isNarrow = false,
  });

  final ThemeSettings settings;

  /// The colours on a ground that is not the page's.
  final Color? titleColor;
  final Color? subtitleColor;
  final Color? signColor;
  final Color? signGround;
  final bool hasSubtitle;

  /// Whether the words stand under the field, where there is no room for them beside it.
  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final letters = Theme.of(context).textTheme;
    final title = settings.string('title') ?? settings.string('value');
    final subtitle = settings.string('subtitle') ?? settings.string('label');
    final image = settings.string('image');
    final icon = iconNamed(settings.string('icon'));

    final sign = image != null
        ? ClipOval(
            child: CustomImageWidget(image: image, height: 26, width: 26))
        : icon == null
            ? null
            : Icon(icon, size: 22, color: signColor ?? style.primary);
    final field = sign == null
        ? null
        : Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: signGround ?? style.primary.withValues(alpha: .09),
            ),
            child: sign,
          );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Text(
            title,
            textDirection: directionOf(title),
            textAlign: beginningOf(context),
            style: letters.bodyMedium?.copyWith(
                fontSize: 15.5,
                height: 1.45,
                fontWeight: FontWeight.w700,
                color: titleColor ??
                    letters.bodyMedium?.color ??
                    style.textPrimary),
          ),
        if (hasSubtitle && subtitle != null)
          Text(
            subtitle,
            textDirection: directionOf(subtitle),
            textAlign: beginningOf(context),
            style: letters.bodySmall?.copyWith(
                fontSize: 13.5,
                height: 1.5,
                color: subtitleColor ?? style.mutedText),
          ),
      ],
    );

    if (isNarrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (field != null) ...[field, const SizedBox(height: 6)],
          words,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (field != null) ...[field, const SizedBox(width: 12)],
        Expanded(child: words),
      ],
    );
  }
}
