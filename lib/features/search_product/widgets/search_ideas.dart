import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What to look for, before anything is written: what the customer looked for before, what others look for, and the departments of the shop.
class SearchIdeas extends StatelessWidget {
  const SearchIdeas({super.key, required this.onLookFor});

  final ValueChanged<String> onLookFor;

  @override
  Widget build(BuildContext context) {
    final tags = [
      for (final tag
          in context.watch<SplashController>().configModel?.popularTags ??
              const [])
        if (tag.tag?.trim() case final String words when words.isNotEmpty) words
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Before(onLookFor: onLookFor),
      if (tags.isNotEmpty) ...[
        LavkooHeading(getTranslated('popular_tag', context)!),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 26),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final words in tags)
              LavkooChip(words, isOn: false, onTap: () => onLookFor(words)),
          ]),
        ),
      ],
      const DepartmentsToLookIn(),
    ]);
  }
}

/// What the customer looked for before, the last first. A long list opens when it is asked to.
class _Before extends StatefulWidget {
  const _Before({required this.onLookFor});

  final ValueChanged<String> onLookFor;

  @override
  State<_Before> createState() => _BeforeState();
}

class _BeforeState extends State<_Before> {
  static const int _atOnce = 5;

  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProductController>();
    final looked = search.historyList.reversed.toList();
    if (looked.isEmpty) return const SizedBox.shrink();
    final palette = LavkooLook.of(context).palette;
    final sand = LavkooLook.of(context).garden.sandText;
    final last = _isOpen ? looked : looked.take(_atOnce);

    Widget words(String key, VoidCallback onTap) => TextButton(
          onPressed: onTap,
          child: Text(getTranslated(key, context)!,
              style: textBold.copyWith(fontSize: 14, color: sand)),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LavkooHeading(
          getTranslated('search_history', context)!,
          padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 8, 0),
          trailing: words('clear_all', search.clearSearchAddress),
        ),
        for (final written in last)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: LavkooPress(
              outline: RoundOutline.all(18),
              onTap: () => widget.onLookFor(written),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 12),
                child: Row(children: [
                  Icon(Icons.history_rounded,
                      size: 21, color: palette.mutedText),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(written,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: directionOf(written),
                        textAlign: beginningOf(context),
                        style: textMedium.copyWith(
                            fontSize: 16, height: 1.4, color: palette.text)),
                  ),
                  IconButton(
                    tooltip: getTranslated('remove', context),
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: Icon(Icons.close_rounded,
                        size: 19, color: palette.mutedText),
                    onPressed: () => search.removeSearchAddress(written),
                  ),
                ]),
              ),
            ),
          ),
        if (looked.length > _atOnce)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: words(_isOpen ? 'see_less' : 'see_more',
                  () => setState(() => _isOpen = !_isOpen)),
            ),
          ),
      ]),
    );
  }
}

/// The departments of the shop, for whoever has no word for what they look for.
class DepartmentsToLookIn extends StatelessWidget {
  const DepartmentsToLookIn({super.key});

  @override
  Widget build(BuildContext context) {
    final departments = context.watch<CategoryController>().departments;
    if (departments.isEmpty) return const SizedBox.shrink();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooHeading(getTranslated('CATEGORY', context)!),
      LavkooArchRow(
        count: departments.length,
        padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
        arch: (index, width) {
          final department = departments[index];

          return LavkooArch(
            name: department.name ?? '',
            width: width,
            picture: department.displayImageUrl,
            onTap: () => RouterHelper.getBrandCategoryRoute(
                action: RouteAction.push,
                isBrand: false,
                id: department.id,
                name: department.name),
          );
        },
      ),
      const SizedBox(height: 22),
    ]);
  }
}
