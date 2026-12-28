import 'dart:math' as math;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/product_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/before_after.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/scene_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_film.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

/// The section types that closed the web/app parity gap: tabs, stories, branches, before/after,
/// the ship-today countdown, live coupons, and merchant HTML.
///
/// Grouped in one file because each is small and none shares enough with the banner/product/
/// taxonomy families to live there. Every renderer keeps the engine's two promises: it renders
/// entirely from the payload (plus, for tabs and coupons, the source the payload names), and it
/// declines rather than draws an empty band.
class UtilitySectionRenderer extends SectionRenderer {
  const UtilitySectionRenderer();

  @override
  List<String> get types => const [
        'product_tabs',
        'stories',
        'branches',
        'before_after',
        'shipping_cutoff',
        'coupon_strip',
        'custom_html',
      ];

  @override
  bool canRender(ThemeSectionSchema section) => switch (section.type) {
        'product_tabs' => section.source.tabs.any((tab) => tab.isApi),
        'stories' || 'branches' || 'before_after' => section.blocks.isNotEmpty,
        'shipping_cutoff' => section.settings.string('cutoff') != null,
        // Which coupons there are may depend on who asks, see [_CouponStrip].
        'coupon_strip' => true,
        'custom_html' => section.settings.string('content') != null,
        _ => false,
      };

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) {
    final Widget body = switch (utilityLayoutFor(section.type, section.variant)) {
      UtilityLayout.tabs => _ProductTabs(section: section),
      UtilityLayout.stories => _StoriesRail(section: section),
      UtilityLayout.branchCards => _BranchList(section: section),
      UtilityLayout.branchList => _BranchList(section: section, plain: true),
      UtilityLayout.beforeAfter => _BeforeAfterGrid(section: section),
      UtilityLayout.cutoffStrip => _ShippingCutoff(section: section),
      UtilityLayout.cutoffCard => _ShippingCutoff(section: section, card: true),
      UtilityLayout.couponTickets => _CouponStrip(section: section),
      UtilityLayout.couponCards => _CouponStrip(section: section, stacked: true),
      UtilityLayout.couponLine => _CouponStrip(section: section, line: true),
      UtilityLayout.html => _MerchantHtml(section: section),
    };

    // A strip that has no coupons for whoever looks is not there, its heading with it.
    if (body is _CouponStrip) return body;

    return ThemeSectionShell(
      section: section,
      // These lay their things out themselves; the others come in as one.
      hasParts: const {'stories', 'branches', 'before_after'}
          .contains(section.type),
      // The words of the countdown are around its clock.
      hasHeading: section.type != 'shipping_cutoff',
      isCentred: section.type == 'before_after',
      child: body,
    );
  }
}

/// Every look this renderer can draw.
enum UtilityLayout {
  tabs,
  stories,
  branchCards,
  branchList,
  beforeAfter,
  cutoffStrip,
  cutoffCard,
  couponTickets,
  couponCards,
  couponLine,
  html,
}

/// The layout a utility section's display style asks for.
///
/// Same shape as the other renderers, for the same reason: these types offer styles the builder
/// writes into every published theme, and a style with no branch is a choice that does nothing on
/// the phone while the website honours it.
///
/// `stories` takes its two styles inside its own widget, which is why one entry covers both.
UtilityLayout utilityLayoutFor(String type, String? variant) {
  return switch (type) {
    'product_tabs' => UtilityLayout.tabs,
    'stories' => UtilityLayout.stories,
    'before_after' => UtilityLayout.beforeAfter,
    'branches' => variant == 'list' ? UtilityLayout.branchList : UtilityLayout.branchCards,
    'shipping_cutoff' =>
      variant == 'card' ? UtilityLayout.cutoffCard : UtilityLayout.cutoffStrip,
    'coupon_strip' => switch (variant) {
        'cards' => UtilityLayout.couponCards,
        'strip' => UtilityLayout.couponLine,
        _ => UtilityLayout.couponTickets,
      },
    _ => UtilityLayout.html,
  };
}

/// One product row, several sources, switched by chips — each tab fetched on first open only.
class _ProductTabs extends StatefulWidget {
  const _ProductTabs({required this.section});

  final ThemeSectionSchema section;

  @override
  State<_ProductTabs> createState() => _ProductTabsState();
}

class _ProductTabsState extends State<_ProductTabs> {
  int _active = 0;

  String _keyFor(int index) => '${widget.section.uuid}#$index';

  @override
  Widget build(BuildContext context) {
    final tabs = widget.section.source.tabs;
    final labels = [
      // The tab block's merchant-typed name travels as `label` (its registry title key);
      // reading `title` here left every chip numbered while the web showed the real names.
      for (var i = 0; i < tabs.length; i++)
        widget.section.blocks.length > i
            ? (widget.section.blocks[i].settings.string('label') ??
                widget.section.blocks[i].settings.string('title') ??
                '${i + 1}')
            : '${i + 1}',
    ];

    return Consumer<DynamicThemeController>(
      builder: (context, controller, _) {
        final key = _keyFor(_active);
        final activeIsApi = _active < tabs.length && tabs[_active].isApi;
        final held = controller.keyedData(key);
        if (activeIsApi && (held == null || !held.isSuccess)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) controller.loadKeyedData(key, tabs[_active]);
          });
        }

        final response = controller.keyedData(key);
        final products = response == null
            ? const <Product>[]
            : productsFrom(response.response?.data)
                .take(widget.section.settings.integer('limit', 8).clamp(1, 40))
                .toList();

        final settings = widget.section.settings;
        final showCart = settings.flag('add_to_cart', true);
        final columns =
            settings.forScreen(context, 'columns')?.clamp(1, 4) ?? 2;
        final side = SectionEdge.of(context);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: math.max(40, MediaQuery.textScalerOf(context).scale(13) + 24),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                itemCount: labels.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                itemBuilder: (context, index) {
                  final selected = index == _active;
                  final style = ThemeStyle.of(context);

                  // Filled pill for the active tab, hairline ghost for the rest — reads as one
                  // segmented control instead of a row of chips with checkmarks.
                  return ChoiceChip(
                    label: Text(labels[index]),
                    labelStyle: (selected ? textBold : textMedium).copyWith(
                      color: selected
                          ? style.look.palette.onPrimary
                          : style.textPrimary,
                      fontSize: 13,
                    ),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: style.primary,
                    backgroundColor: Theme.of(context).cardColor,
                    side: BorderSide(
                      color: selected
                          ? Colors.transparent
                          : Theme.of(context).dividerColor.withValues(alpha: .6),
                    ),
                    shape: const StadiumBorder(),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _active = index),
                  );
                },
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            if (activeIsApi && (response == null || controller.isKeyLoading(key)))
              const ProductRailShimmer()
            else if (products.isEmpty)
              const SizedBox.shrink()
            else if (widget.section.variant == 'grid' ||
                widget.section.settings.string('style') == 'grid')
              // The builder's "grid" display, honored: the web draws a grid for it, and the app
              // silently rendering a rail made the same section disagree between clients.
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: side),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisExtent: productRowHeight(
                      context,
                      (MediaQuery.sizeOf(context).width -
                              side * 2 -
                              Dimensions.paddingSizeSmall * (columns - 1)) /
                          columns),
                  crossAxisSpacing: Dimensions.paddingSizeSmall,
                  mainAxisSpacing: Dimensions.paddingSizeSmall,
                ),
                itemCount: products.length,
                itemBuilder: (context, index) => ProductWidget(
                    productModel: products[index], showCartButton: showCart),
              )
            else
              ProductRail(products: products, showCart: showCart),
          ],
        );
      },
    );
  }
}

/// Tall story cards that lead somewhere — the block's own link, resolved as a typed action.
class _StoriesRail extends StatelessWidget {
  const _StoriesRail({required this.section});

  final ThemeSectionSchema section;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final bubbles = (section.variant ?? 'bubbles') == 'bubbles';
    final width = bubbles ? 96.0 : 150.0;
    final height = bubbles ? 96.0 : 210.0;

    final cards = section.blocks
        .where((block) => block.settings.string('image') != null)
        .toList(growable: false);
    if (cards.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: rowHeight(context, fixed: height + 20, letters: 20),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: Dimensions.paddingSizeSmall),
        itemBuilder: (context, index) {
          final block = cards[index];
          final action = block.settings.action;

          final card = SizedBox(
            width: width,
            child: Column(
              children: [
                Container(
                  height: height,
                  width: width,
                  decoration: BoxDecoration(
                    shape: bubbles ? BoxShape.circle : BoxShape.rectangle,
                    borderRadius:
                        bubbles ? null : BorderRadius.circular(style.radius),
                    border: Border.all(color: style.primary, width: 2),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                        // Clamped: a theme corner radius under 2 made this negative, which
                        // BorderRadius rejects with an assert.
                        bubbles ? width : math.max(0, style.radius - 2)),
                    child: ThemePicture(settings: block.settings),
                  ),
                ),
                if (block.settings.string('title') != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      block.settings.string('title')!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          );

          // A story with a film or a button is opened and looked at; one that is only a picture
          // with a link leads there at once.
          final opens = block.settings.string('button_text') != null ||
              ThemeFilm.addressOf(block.settings.string('video')) != null;
          final leads = _actions.isNavigable(action);

          return SectionPart(
            index: index,
            child: !opens && !leads
                ? card
                : InkWell(
                    onTap: opens
                        ? () => _StoryView.open(context, block.settings)
                        : () => _actions.go(context, action),
                    child: card,
                  ),
          );
        },
      ),
    );
  }
}

/// One story over the whole screen: its film or its picture, its words, and its button.
class _StoryView extends StatelessWidget {
  const _StoryView({required this.story});

  final ThemeSettings story;

  static const ThemeActionResolver _actions = ThemeActionResolver();
  static const Color _night = Color(0xFF04231A);

  static void open(BuildContext context, ThemeSettings story) {
    // Read where the section stands: the page above it does not have its look.
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      useSafeArea: false,
      barrierColor: _night,
      builder: (_) => Theme(data: theme, child: _StoryView(story: story)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final video = story.string('video');
    final title = story.string('title');
    final hasFilm = ThemeFilm.addressOf(video) != null;
    final leads = _actions.isNavigable(story.action);
    final still = ThemePicture(settings: story);

    return Material(
      color: _night,
      child: Stack(fit: StackFit.expand, children: [
        // A film is asked for by whoever opened it, and begins at once.
        hasFilm
            ? ThemeFilm(video: video!, still: still, fit: BoxFit.contain)
            : still,
        SafeArea(
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Material(
                color: _night.withValues(alpha: .7),
                borderRadius: BorderRadius.circular(26),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: getTranslated('close', context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  if (title != null)
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 18),
                        child: Text(title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
        if (leads)
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Padding(
                // The film's own button stands at the other end.
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 76, 12),
                child: LavkooButton(
                  look: LavkooLook.of(context),
                  label: story.string('button_text') ??
                      getTranslated('shop_now', context) ??
                      '',
                  onTap: () {
                    Navigator.of(context).pop();
                    _actions.go(context, story.action);
                  },
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// The shop's places of its own, as stops along one road.
class _BranchList extends StatelessWidget {
  const _BranchList({required this.section, this.plain = false});

  final ThemeSectionSchema section;

  /// The builder's "list" style: the same road on the bare page. A shop with two branches wants
  /// them to look considered; a shop with nine wants to read them.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final branches = [
      for (final block in section.blocks)
        if (block.settings.string('title') != null) block.settings,
    ];
    if (branches.isEmpty) return const SizedBox.shrink();

    final columns = plain
        ? 1
        : section.settings.forScreen(context, 'columns')?.clamp(1, 3) ?? 1;
    const air = EdgeInsets.fromLTRB(16, 16, 10, 16);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: columns > 1
          ? SectionColumns(columns: columns, gap: 12, isLevel: true, children: [
              for (final branch in branches)
                LavkooPane(
                    padding: air, child: _Branch(settings: branch, isAlone: true)),
            ])
          : _onTheirRoad(branches, air),
    );
  }

  Widget _onTheirRoad(List<ThemeSettings> branches, EdgeInsets air) {
    final road = Column(children: [
      for (final (index, branch) in branches.indexed)
        SectionPart(
          index: index,
          child: _Branch(
              settings: branch, hasNext: index < branches.length - 1),
        ),
    ]);
    return plain ? road : LavkooPane(padding: air, child: road);
  }
}

/// One of them: its lamp on the road, what it is called and when it is open, and at the end what can
/// be done from here, to call it and to go there.
class _Branch extends StatelessWidget {
  const _Branch(
      {required this.settings, this.hasNext = false, this.isAlone = false});

  final ThemeSettings settings;
  final bool hasNext;

  /// In a pane of its own beside others, which has no width to spare: what can be done stands under
  /// the words then.
  final bool isAlone;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final name = settings.string('title')!;
    final phone = settings.string('phone');
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.5, color: look.palette.mutedText);

    Widget line(String text, TextStyle written, [TextDirection? direction]) =>
        Text(text,
            textDirection: direction ?? directionOf(text),
            textAlign: beginningOf(context),
            style: written);

    final buttons = [
      if (phone != null)
        _button(look, Icons.call_rounded,
            '${getTranslated('call', context)} $name',
            () => _go(context, ThemeAction(type: 'url', url: 'tel:$phone'))),
      if (_actions.isNavigable(settings.action))
        _button(look, Icons.near_me_rounded,
            '${getTranslated('map', context)} $name',
            () => _go(context, settings.action)),
    ];
    final words = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      line(name,
          textBold.copyWith(
              fontSize: 16.5, height: 1.5, color: look.palette.text)),
      if (settings.string('address') case final address?) line(address, quiet),
      if (settings.string('hours') case final hours?)
        line(hours, quiet.copyWith(color: look.garden.sandText)),
      if (phone != null) line(phone, quiet, TextDirection.ltr),
      if (isAlone && buttons.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Wrap(spacing: 8, runSpacing: 8, children: buttons),
        ),
    ]);

    if (isAlone) return words;

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 18,
          child: Column(children: [
            const SizedBox(height: 9),
            _lamp(look),
            if (hasNext) const Expanded(child: LavkooWay()),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 1, bottom: hasNext ? 24 : 2),
            child: words,
          ),
        ),
        for (final button in buttons)
          Align(
            alignment: AlignmentDirectional.topCenter,
            child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: button),
          ),
      ]),
    );
  }

  static void _go(BuildContext context, ThemeAction action) =>
      _actions.go(context, action);

  Widget _lamp(LavkooLook look) => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: look.garden.lamp,
          boxShadow: [BoxShadow(color: look.garden.lampGlow, blurRadius: 12)],
        ),
      );

  Widget _button(LavkooLook look, IconData icon, String label,
          VoidCallback onTap) =>
      LavkooPress(
        onTap: onTap,
        outline: RoundOutline.all(22),
        label: label,
        child: LavkooRoundPlate(
            child: Icon(icon, size: 19, color: look.garden.sandText)),
      );
}

/// Pairs of photographs of before and after, each in one window.
class _BeforeAfterGrid extends StatelessWidget {
  const _BeforeAfterGrid({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final settings = section.settings;
    final edge = SectionEdge.of(context);
    final columns = settings.forScreen(context, 'columns')?.clamp(1, 2) ?? 1;
    final pairs = [
      for (final block in section.blocks)
        if (block.settings.string('image') != null &&
            block.settings.string('after') != null)
          block.settings,
    ];
    if (pairs.isEmpty) return const SizedBox.shrink();

    Widget words(String text, double size, FontWeight weight, Color color) =>
        Text(text,
            textDirection: directionOf(text),
            textAlign: beginningOf(context),
            style: textRegular.copyWith(
                fontSize: size, height: 1.5, fontWeight: weight, color: color));

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: SectionColumns(columns: columns, gap: 18, children: [
        for (final pair in pairs)
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            BeforeAfter(
              before: pair.string('image')!,
              after: pair.string('after')!,
              corners: edge == 0 && columns == 1
                  ? BorderRadius.zero
                  : look.stageCorners,
              height: settings
                  .forScreen(context, 'height')
                  ?.clamp(80, 900)
                  .toDouble(),
            ),
            if (pair.string('title') case final title?)
              Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: words(
                      title, 16, FontWeight.w800, look.palette.text)),
            if (pair.string('caption') case final caption?)
              words(caption, 14, FontWeight.w400, look.palette.mutedText),
          ]),
      ]),
    );
  }
}

/// "Order within … to have it shipped today" — a live countdown to the merchant's cut-off hour.
///
/// The clock here decides a DISPLAY, never visibility: past the cut-off it runs to tomorrow's and
/// says so, rather than lying with a negative timer, and section scheduling stays server-side.
class _ShippingCutoff extends StatefulWidget {
  const _ShippingCutoff({required this.section, this.card = false});

  final ThemeSectionSchema section;
  final bool card;

  @override
  State<_ShippingCutoff> createState() => _ShippingCutoffState();
}

class _ShippingCutoffState extends State<_ShippingCutoff> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// How long until the hour the merchant wrote, and whether that is still today.
  (Duration, bool)? _untilTheHour() {
    final raw = widget.section.settings.string('cutoff');
    if (raw == null) return null;

    final parts = raw.split(':');
    final hour = int.tryParse(parts.first);
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    if (hour == null || hour < 0 || hour > 23) return null;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, hour, minute);
    return today.isAfter(now)
        ? (today.difference(now), true)
        : (today.add(const Duration(days: 1)).difference(now), false);
  }

  @override
  Widget build(BuildContext context) {
    final until = _untilTheHour();
    if (until == null) return const SizedBox.shrink();
    final (left, isToday) = until;
    final card = widget.card;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: card
          ? LavkooPane(
              child: SizedBox(
                width: double.infinity,
                child: Column(children: [
                  const LavkooStill(LavkooScene.van, size: 112),
                  const SizedBox(height: 4),
                  ..._words(context, isToday, TextAlign.center),
                  const SizedBox(height: 12),
                  _clock(context, left, LavkooLook.of(context).palette.text),
                ]),
              ),
            )
          : SceneStage(
              scene: LavkooScene.van,
              words: (context) => _words(context, isToday, TextAlign.start),
              below: (context) => [
                const SizedBox(height: 14),
                _clock(context, left,
                    LavkooLook.of(context).garden.sandBright),
              ],
            ),
    );
  }

  /// The merchant's own words stand as they were written; the app's say the day that is true.
  List<Widget> _words(BuildContext context, bool isToday, TextAlign align) {
    final look = LavkooLook.of(context);
    final settings = widget.section.settings;
    final label = settings.string('title') ??
        getTranslated('order_within', context) ??
        '';
    final below = settings.string('subtitle') ??
        getTranslated(
            isToday ? 'to_have_it_shipped_today' : 'to_have_it_shipped_tomorrow',
            context) ??
        '';

    return [
      Text(label,
          textAlign: align,
          textDirection: directionOf(label),
          style: textBold.copyWith(
              fontSize: 21,
              height: 1.35,
              fontWeight: FontWeight.w800,
              color: look.palette.text)),
      const SizedBox(height: 4),
      Text(below,
          textAlign: align,
          textDirection: directionOf(below),
          style: textRegular.copyWith(
              fontSize: 14.5, height: 1.5, color: look.garden.secondInk)),
    ];
  }

  Widget _clock(BuildContext context, Duration left, Color ink) => ThemeClock(
      left: left,
      ink: ink,
      quiet: LavkooLook.of(context).garden.secondInk,
      hasDays: false);
}

/// Live coupons as tap-to-copy tickets. The list endpoint requires a customer; guests simply do
/// not get the strip — the same rule the web applies.
class _CouponStrip extends StatelessWidget {
  const _CouponStrip({required this.section, this.stacked = false, this.line = false});

  final ThemeSectionSchema section;

  /// The builder's "cards" style: plain cards with a whole line round them.
  final bool stacked;

  /// The builder's "strip" style: one row, swiped sideways.
  final bool line;

  @override
  Widget build(BuildContext context) {
    // The shop sends the coupons anybody may use with the page itself.
    if (section.settings.raw['coupons'] case final List<dynamic> sent) {
      return _drawn(context, sent);
    }

    final source = _sourceFor(context);
    if (source == null) return const SizedBox.shrink();

    return Consumer<DynamicThemeController>(
      builder: (context, controller, _) {
        final held = controller.keyedData(section.uuid);
        if (held == null || !held.isSuccess) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            controller.loadKeyedData(section.uuid, source);
          });
        }

        final response = controller.keyedData(section.uuid);
        // An error here is almost always 401 — a guest. Nothing to show, nothing to say.
        if (response == null || !response.isSuccess) return const SizedBox.shrink();

        return _drawn(context, response.response?.data);
      },
    );
  }

  /// Where the coupons are asked for: where the shop says, else the customer's own list, which a
  /// guest has none of.
  SectionSource? _sourceFor(BuildContext context) {
    if (section.source.isApi) return section.source;
    final isKnown = context.watch<AuthController?>()?.isLoggedIn() ?? false;

    return isKnown
        ? const SectionSource(
            kind: 'api',
            endpoint: '/api/v1/coupon/list',
            params: {'limit': 20, 'offset': 1})
        : null;
  }

  Widget _drawn(BuildContext context, dynamic data) {
    final coupons = _couponsFrom(data)
        .take(section.settings.integer('limit', 4).clamp(1, 20))
        .toList();
    if (coupons.isEmpty) return const SizedBox.shrink();

    final tickets = [
      for (final coupon in coupons)
        _Ticket(
          coupon: coupon,
          isWhole: stacked,
          onCopied: () => _sayCopied(context, coupon),
        ),
    ];

    return ThemeSectionShell(
      section: section,
      hasParts: true,
      child: Builder(builder: (context) {
        final side =
            EdgeInsets.symmetric(horizontal: SectionEdge.of(context));
        return line
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: side,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, ticket) in tickets.indexed) ...[
                        if (index > 0) const SizedBox(width: 12),
                        SectionPart(
                          index: index,
                          child: SizedBox(
                            width: (MediaQuery.sizeOf(context).width * .6)
                                .clamp(230, 300),
                            child: ticket,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            : Padding(
                padding: side,
                child: SectionColumns(
                  columns: _columns(context),
                  gap: 16,
                  isLevel: true,
                  children: tickets,
                ),
              );
      }),
    );
  }

  /// As many beside each other as were asked for, or two on a phone. Under large letters a ticket
  /// has the whole row.
  int _columns(BuildContext context) {
    final settings = section.settings;
    final asked = settings.forScreen(context, 'columns')?.clamp(1, 4) ??
        (MediaQuery.sizeOf(context).width < 768
            ? 2
            : settings.integer('columns', 4).clamp(1, 4));

    return MediaQuery.textScalerOf(context).scale(1) > 1.4 ? 1 : asked;
  }

  /// Copying IS the interaction — a coupon a shopper has to retype is a coupon they abandon.
  void _sayCopied(BuildContext context, _Coupon coupon) =>
      showCustomSnackBarWidget(
        '${getTranslated('coupon_code_copied', context) ?? 'Copied'}: ${coupon.code}',
        context,
      );

  List<_Coupon> _couponsFrom(dynamic data) {
    try {
      final raw = switch (data) {
        List<dynamic> items => items,
        {'coupons': final List<dynamic> items} => items,
        {'data': final List<dynamic> items} => items,
        _ => const <dynamic>[],
      };

      return raw
          .whereType<Map>()
          .map((json) {
            final code = '${json['code'] ?? ''}'.trim();
            final discount = '${json['discount'] ?? ''}'.trim();
            final type = '${json['discount_type'] ?? ''}'.trim();
            final title = '${json['title'] ?? ''}'.trim();
            return _Coupon(
              code: code,
              title: title.isEmpty || title == 'null' ? null : title,
              isFreeDelivery: json['coupon_type'] == 'free_delivery',
              isAPart: const {'percent', 'percentage'}.contains(type),
              discount: double.tryParse(discount) ?? 0,
              least: double.tryParse('${json['min_purchase'] ?? ''}') ?? 0,
              until: DateTime.tryParse('${json['expire_date'] ?? ''}'),
            );
          })
          .where((coupon) => coupon.code.isNotEmpty && coupon.code != 'null')
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}

class _Coupon {
  const _Coupon({
    required this.code,
    required this.title,
    required this.isFreeDelivery,
    required this.isAPart,
    required this.discount,
    required this.least,
    required this.until,
  });

  final String code;
  final String? title;
  final bool isFreeDelivery;

  /// Whether [discount] is a part of the price, in per cent, and not an amount of money.
  final bool isAPart;
  final double discount;

  /// What must be bought for before it counts, or nothing.
  final double least;
  final DateTime? until;

  String worth(BuildContext context) => isFreeDelivery
      ? getTranslated('free_delivery', context) ?? ''
      : isAPart
          ? '${discount.truncate()}%'
          : PriceConverter.convertPrice(context, discount);
}

/// One coupon: what it is worth in the light of its head, when it counts, and under the line it is
/// torn along its code, which a tap copies.
class _Ticket extends StatelessWidget {
  const _Ticket(
      {required this.coupon, required this.isWhole, required this.onCopied});

  final _Coupon coupon;

  /// Whether it is a plain card, with nothing to tear.
  final bool isWhole;
  final VoidCallback onCopied;

  static const double _air = 9;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final foot = MediaQuery.textScalerOf(context).scale(48) + _air * 2;
    final code = Padding(
        padding: const EdgeInsets.all(_air),
        child: LavkooCode(coupon.code, onCopied: onCopied));

    return isWhole
        ? DecoratedBox(
            decoration: PaneDecoration.of(look, kind: PaneKind.solid),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _said(context, look),
                SizedBox(height: foot, child: code),
              ],
            ),
          )
        : LavkooTicket.standing(
            foot: code, footHeight: foot, child: _said(context, look));
  }

  Widget _said(BuildContext context, LavkooLook look) {
    final worth = coupon.worth(context);
    final until = coupon.until;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(46),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: LavkooMoney.isAmount(worth)
                  ? LavkooMoney(worth, size: 36, color: look.garden.sandText)
                  : Text(worth,
                      style: textBold.copyWith(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: look.garden.sandText)),
            ),
          ),
          const SizedBox(height: 6),
          if (coupon.title case final title?) ...[
            Text(title,
                textDirection: directionOf(title),
                textAlign: beginningOf(context),
                style: textBold.copyWith(
                    fontSize: 14.5, height: 1.4, color: look.palette.text)),
            const SizedBox(height: 6),
          ],
          if (coupon.least > 0)
            _condition(look, getTranslated('minimum_purchase', context) ?? '',
                PriceConverter.convertPrice(context, coupon.least)),
          if (until != null)
            _condition(
                look,
                getTranslated('valid_till', context) ?? '',
                '${until.day} '
                '${DateFormat('MMM', Localizations.localeOf(context).languageCode).format(until)} '
                '${until.year}'),
        ],
      ),
    );
  }

  /// What is asked, and under it where the line is too short how much: a figure is never broken off
  /// its currency.
  Widget _condition(LavkooLook look, String asked, String howMuch) {
    final letters = textRegular.copyWith(fontSize: 13, height: 1.5);
    return Wrap(spacing: 5, children: [
      Text(asked, style: letters.copyWith(color: look.palette.mutedText)),
      Text(howMuch,
          style: letters.copyWith(
              color: look.palette.text, fontWeight: FontWeight.w700)),
    ]);
  }
}

/// The merchant's own markup, drawn by the script-free native HTML builder the app already ships
/// for product descriptions — no WebView, no JavaScript, stricter than the web that executes the
/// same markup raw.
class _MerchantHtml extends StatelessWidget {
  const _MerchantHtml({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      child: HtmlWidget(
        section.settings.string('content')!,
        textStyle: Theme.of(context).textTheme.bodyMedium,
        // A markup mistake in an admin field must cost this section, never the page.
        onErrorBuilder: (context, element, error) => const SizedBox.shrink(),
      ),
    );
  }
}


