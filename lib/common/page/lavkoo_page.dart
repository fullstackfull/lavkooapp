import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/around_the_screen.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A page of the app: its name written large at the top of what is read, gathering into the header of the look as the page scrolls, and what
/// the page is for within reach of the thumb in [bottom].
class LavkooPage extends StatelessWidget {
  const LavkooPage({
    super.key,
    required this.title,
    required this.slivers,
    this.subtitle,
    this.actions = const [],
    this.controller,
    this.onRefresh,
    this.onBack,
    this.hasBack = true,
    this.leading,
    this.bottom,
    this.floating,
    this.keepsKeyboardOver = false,
    this.screen,
    this.subject = const {},
    this.isEmpty = false,
    this.foot = 0,
  });

  final String title;

  /// A line under the name that says where the reader is: how many, whose, since when.
  final String? subtitle;
  final List<Widget> actions;
  final List<Widget> slivers;
  final ScrollController? controller;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onBack;
  final bool hasBack;
  final Widget? leading;

  /// The bar that holds what the page is for, see [LavkooActionBar].
  final Widget? bottom;
  final Widget? floating;

  /// Whether the page keeps its height when the keyboard opens, for a page without a field near its end.
  final bool keepsKeyboardOver;

  /// The name its merchant arranges sections around the page by, see [AroundTheScreen].
  final String? screen;

  /// The brand or the department the page shows, see [AroundTheScreen].
  final Map<String, String> subject;

  /// Whether it has nothing of the customer's to show.
  final bool isEmpty;

  /// What the page keeps free at its very end, under everything on it.
  final double foot;

  /// The space on either side of what a page holds.
  static const double gutter = 16;

  /// A page the app was opened on, from a notification or a link, has nothing behind it: back from it is the front page.
  static void leave(BuildContext context) => Navigator.canPop(context)
      ? Navigator.pop(context)
      : RouterHelper.getDashboardRoute(
          action: RouteAction.pushReplacement, page: 'home');

  /// [leave], after the page itself was asked: one that keeps an unsaved form may answer the arrow in its own way.
  static Future<void> _goBack(BuildContext context) async {
    if (!await Navigator.maybePop(context) && context.mounted) leave(context);
  }

  @override
  Widget build(BuildContext context) => AroundTheScreen(
      slug: screen, subject: subject, isEmpty: isEmpty, builder: _drawn);

  Widget _drawn(BuildContext context, ScreenParts parts) {
    final page = CustomScrollView(
      controller: controller,
      physics:
          const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _Header(
            look: LavkooLook.of(context),
            title: title,
            subtitle: subtitle,
            top: MediaQuery.paddingOf(context).top,
            text: MediaQuery.textScalerOf(context),
            leading: leading ??
                (hasBack
                    ? LavkooRoundButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        label:
                            MaterialLocalizations.of(context).backButtonTooltip,
                        onTap: onBack ?? () => _goBack(context),
                      )
                    : null),
            actions: actions,
            heading: parts.heading,
          ),
        ),
        SliverToBoxAdapter(child: LavkooNoAnswer(onRetry: onRefresh)),
        parts.above(),
        ...slivers.map(parts.fitted),
        parts.below(),
        parts.foot,
        SliverToBoxAdapter(
          child: SizedBox(
              height: 24 +
                  foot +
                  (bottom == null ? MediaQuery.paddingOf(context).bottom : 0)),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: LavkooLook.of(context).palette.background,
      resizeToAvoidBottomInset: !keepsKeyboardOver,
      floatingActionButton: floating,
      bottomNavigationBar: bottom,
      body: StripsOverTheScreen(
        child: onRefresh == null
            ? page
            : RefreshIndicator(
                onRefresh: onRefresh!,
                edgeOffset: MediaQuery.paddingOf(context).top + 60,
                color: LavkooLook.of(context).palette.onPrimary,
                backgroundColor: LavkooLook.of(context).palette.primary,
                child: page,
              ),
      ),
    );
  }
}

/// Over a page that the shop does not answer: what stands in the way, and a way to ask again.
class LavkooNoAnswer extends StatelessWidget {
  const LavkooNoAnswer({super.key, this.onRetry});

  final Future<void> Function()? onRetry;

  /// A page that cannot read itself again is opened anew in its own place.
  void _again(BuildContext context) {
    if (onRetry case final retry?) {
      retry();
      return;
    }
    final here = GoRouterState.of(context);
    GoRouter.of(context)
        .pushReplacement(here.uri.toString(), extra: here.extra);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: ShopsAnswer.trouble,
        builder: (context, trouble, _) {
          if (trouble == null || GoRouter.maybeOf(context) == null) {
            return const SizedBox.shrink();
          }
          final palette = LavkooLook.of(context).palette;

          return LavkooPanel(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 6),
            child: Row(children: [
              Icon(Icons.cloud_off_rounded, size: 20, color: palette.error),
              const SizedBox(width: 12),
              Expanded(
                child: Text(getTranslated(trouble, context)!,
                    style: textMedium.copyWith(
                        fontSize: 14, color: palette.text)),
              ),
              TextButton(
                onPressed: () => _again(context),
                child: Text(getTranslated('RETRY', context)!,
                    style: textBold.copyWith(
                        fontSize: 14, color: palette.primary)),
              ),
            ]),
          );
        },
      );
}

class _Header extends SliverPersistentHeaderDelegate {
  const _Header({
    required this.look,
    required this.title,
    required this.subtitle,
    required this.top,
    required this.text,
    required this.leading,
    required this.actions,
    required this.heading,
  });

  final LavkooLook look;
  final String title;
  final String? subtitle;
  final double top;
  final TextScaler text;
  final Widget? leading;
  final List<Widget> actions;
  final ScreenHeading heading;

  static const double _row = 60;
  static const double _large = 28;
  static const double _small = 17;

  /// A centred header keeps its name in the middle of the bar, as such a header does everywhere else in the look.
  bool get _isCentred =>
      heading == ScreenHeading.center ||
      look.components.header == LookHeader.centered;

  double get _name => _isCentred
      ? (subtitle == null ? 0 : text.scale(13) * 1.5 + 8)
      : text.scale(_large) * 1.35 +
          (subtitle == null ? 8 : text.scale(13) * 1.5 + 10);

  @override
  double get minExtent => top + _row;

  @override
  double get maxExtent => minExtent + _name;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) {
    final gathered = (shrink / math.max(1, _name)).clamp(0.0, 1.0);
    final isUnder = overlaps || shrink > _name;
    final strength = isUnder ? 1.0 : gathered;
    final isPlain = heading == ScreenHeading.plain;
    final isCapsule = !isPlain && look.components.header == LookHeader.capsule;
    final inset = isCapsule ? 8.0 * strength : 0.0;
    final ends = 16.0 + actions.length * 48;
    final starts = leading == null ? 20.0 : 68.0;
    final size = _isCentred ? _small : lerpDouble(_large, _small, gathered)!;

    return Stack(clipBehavior: Clip.none, children: [
      // A page's own colour behind the clock, where a floating header leaves a gap that the page would run through.
      if (isCapsule)
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: top + 4,
          child: ColoredBox(
              color: look.palette.background.withValues(alpha: strength * .92)),
        ),
      Positioned(
        left: inset,
        right: inset,
        top: isCapsule ? top + 2 : 0,
        height: isCapsule ? _row - 4 : top + _row,
        child: isPlain
            ? ColoredBox(
                color:
                    look.palette.background.withValues(alpha: strength * .96))
            : LavkooGlass(
                look: look,
                place: GlassPlace.header,
                strength: strength,
                corners: isCapsule ? null : BorderRadius.zero,
                child: const SizedBox.expand(),
              ),
      ),
      PositionedDirectional(
        start: 10,
        end: 10,
        top: top,
        height: _row,
        child: Row(children: [
          if (leading case final leading?) leading,
          const Spacer(),
          ...actions,
        ]),
      ),
      PositionedDirectional(
        start: _isCentred
            ? math.max(starts, ends)
            : lerpDouble(20, starts, gathered),
        end: _isCentred
            ? math.max(starts, ends)
            : lerpDouble(20, ends, gathered),
        top: _isCentred
            ? top
            : lerpDouble(top + _row, top, Curves.easeOut.transform(gathered)),
        height: _isCentred
            ? _row
            : lerpDouble(text.scale(_large) * 1.35, _row, gathered),
        child: Align(
          alignment:
              _isCentred ? Alignment.center : AlignmentDirectional.centerStart,
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tajawalBlack.copyWith(
                  fontSize: size, height: 1.25, color: look.palette.text),
            ),
          ),
        ),
      ),
      if (subtitle case final subtitle? when gathered < 1)
        PositionedDirectional(
          start: 20,
          end: 20,
          top: top +
              _row +
              (_isCentred ? 0 : text.scale(_large) * 1.35) -
              shrink,
          child: Opacity(
            opacity: 1 - (gathered * 2).clamp(0, 1),
            child: Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: _isCentred ? TextAlign.center : TextAlign.start,
              style: textRegular.copyWith(
                  fontSize: 13, color: look.palette.mutedText),
            ),
          ),
        ),
    ]);
  }

  @override
  bool shouldRebuild(_Header old) =>
      old.look != look ||
      old.title != title ||
      old.subtitle != subtitle ||
      old.top != top ||
      old.text != text ||
      old.leading != leading ||
      old.actions != actions ||
      old.heading != heading;
}

/// A round button of a header: 48 for the finger, 40 for the eye.
class LavkooRoundButton extends StatelessWidget {
  const LavkooRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.count = 0,
    this.isOn = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// How many of something wait behind the button; none shows no mark.
  final int count;
  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Semantics(
      button: true,
      label: count > 0 ? '$label, $count' : label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: SizedBox.square(
            dimension: 48,
            child: Stack(alignment: Alignment.center, children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isOn ? palette.primary : palette.surface,
                  shape: BoxShape.circle,
                  border: look.hairline,
                ),
                child: Icon(icon,
                    size: look.shape.iconSize.clamp(16, 22),
                    color: isOn ? palette.onPrimary : palette.text),
              ),
              if (count > 0)
                PositionedDirectional(
                  top: 2,
                  end: 2,
                  child: Container(
                    constraints:
                        const BoxConstraints(minWidth: 18, minHeight: 18),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(9)),
                    child: Text('$count',
                        textScaler: TextScaler.noScaling,
                        style: textBold.copyWith(
                            fontSize: 10, color: palette.onAccent)),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The bar at the foot of a page that holds what the page is for, over whatever scrolls beneath it.
class LavkooActionBar extends StatelessWidget {
  const LavkooActionBar({super.key, required this.child, this.summary});

  final Widget child;

  /// What the action is about, over it: a total, a choice that was made.
  final Widget? summary;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    const corners = BorderRadius.vertical(top: Radius.circular(24));

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: LavkooGlass(
        look: look,
        place: GlassPlace.buyBar,
        corners: look.shape.radiusCard == 0 ? BorderRadius.zero : corners,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (summary case final summary?) ...[
                summary,
                const SizedBox(height: 12),
              ],
              child,
            ]),
          ),
        ),
      ),
    );
  }
}
