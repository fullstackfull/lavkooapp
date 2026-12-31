import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_refresh.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/helper/connection.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/around_the_screen.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/screen_head.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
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
    this.field,
    this.bottom,
    this.floating,
    this.keepsKeyboardOver = false,
    this.screen,
    this.subject = const {},
    this.isEmpty = false,
    this.beginsWithItsName = false,
    this.isNamedByItsHead = false,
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

  /// Stands in the header in place of the name, which is then only read aloud: a field, on a page that
  /// is about what is written in it.
  final Widget? field;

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

  /// Whether what stands first on it writes [title] already. The header then says it only once that
  /// is gone.
  final bool beginsWithItsName;

  /// Whether a heading its merchant stood over it is its name, in whatever words, as on a page that is alone in being called [screen].
  final bool isNamedByItsHead;

  /// What the page keeps free at its very end, under everything on it.
  final double foot;

  /// The space on either side of what a page holds.
  static const double gutter = 16;

  /// How softly a page goes out above the phone's own bar.
  static const double _goesOut = 26;

  /// How high the header is that lies over what a page begins with, the phone's clock and all.
  static double headerOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + _Header._row;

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
    final look = LavkooLook.of(context);
    final head = parts.headOf(context);
    final noAnswer =
        SliverToBoxAdapter(child: LavkooNoAnswer(onRetry: onRefresh));
    final page = CustomScrollView(
      controller: controller,
      physics:
          const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _Header(
            look: look,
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
            field: field,
            heading: parts.heading,
            wayOfTheName: switch (head) {
              null => null,
              // It stands under the head, and not in it.
              final head when beginsWithItsName => head + _Header._row,
              final head => ScreenHead.wayOfTheName(head),
            },
            isWrittenBelow: head != null ||
                beginsWithItsName ||
                parts.begins(title) ||
                isNamedByItsHead && parts.hasHeading,
          ),
        ),
        if (head == null) noAnswer,
        parts.above(
            asTheHead: head == null
                ? null
                : (first) => HeadOfThePage(
                    name: isNamedByItsHead || beginsWithItsName ? null : title,
                    height: head,
                    note: subtitle,
                    behind: headerOf(context),
                    child: first)),
        if (head != null) noAnswer,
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
      backgroundColor: look.palette.background,
      resizeToAvoidBottomInset: !keepsKeyboardOver,
      floatingActionButton: floating,
      bottomNavigationBar: bottom,
      body: LavkooGround(
        child: Stack(fit: StackFit.expand, children: [
          StripsOverTheScreen(
            child: onRefresh == null
                ? page
                : LavkooRefresh(
                    onRefresh: onRefresh!,
                    from: MediaQuery.paddingOf(context).top + _Header._row,
                    child: page,
                  ),
          ),
          if (bottom == null && LavkooSafeGround.footOf(context) > 0)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _goesOut,
              child: LavkooGroundPatch(isAtTheFoot: true, softEdge: _goesOut),
            ),
        ]),
      ),
    );
  }
}

/// Over a page that the shop does not answer: what stands in the way, and a way to ask again.
class LavkooNoAnswer extends StatefulWidget {
  const LavkooNoAnswer({super.key, this.onRetry});

  final Future<void> Function()? onRetry;

  @override
  State<LavkooNoAnswer> createState() => _LavkooNoAnswerState();
}

class _LavkooNoAnswerState extends State<LavkooNoAnswer> {
  bool _isAsking = false;

  @override
  void initState() {
    super.initState();
    Connection.isBack.addListener(_connectionIsBack);
  }

  @override
  void dispose() {
    Connection.isBack.removeListener(_connectionIsBack);
    super.dispose();
  }

  /// A page that can read itself again does so by itself. One that would have to be opened anew keeps its button: what somebody has
  /// written into it would be gone.
  void _connectionIsBack() {
    if (mounted &&
        !_isAsking &&
        widget.onRetry != null &&
        ShopsAnswer.trouble.value != null &&
        (ModalRoute.isCurrentOf(context) ?? true)) {
      _again();
    }
  }

  /// A page that cannot read itself again is opened anew in its own place.
  Future<void> _again() async {
    if (widget.onRetry case final retry?) {
      setState(() => _isAsking = true);
      await retry();
      if (mounted) setState(() => _isAsking = false);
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
                    style:
                        textMedium.copyWith(fontSize: 14, color: palette.text)),
              ),
              SizedBox(
                height: 48,
                child: _isAsking
                    ? const AspectRatio(
                        aspectRatio: 1,
                        child: Center(child: LavkooRings(width: 26)))
                    : TextButton(
                        onPressed: _again,
                        child: Text(getTranslated('RETRY', context)!,
                            style: textBold.copyWith(
                                fontSize: 14, color: palette.primary)),
                      ),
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
    required this.field,
    required this.heading,
    required this.isWrittenBelow,
    required this.wayOfTheName,
  });

  final LavkooLook look;
  final String title;
  final String? subtitle;

  /// Whether the page itself begins with its name. The header then says it only once that is gone.
  final bool isWrittenBelow;

  /// How far the page goes until that is, where it is known.
  final double? wayOfTheName;
  final double top;
  final TextScaler text;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? field;
  final ScreenHeading heading;

  static const double _row = 60;

  /// Over how much of the way what a page begins with goes out under the header, and over how much the name comes up there.
  static const double _throughAPicture = 60;
  static const double _comesUp = 30;

  static const double _large = 28;
  static const double _small = 17;

  /// A centred header keeps its name in the middle of the bar, as such a header does everywhere else in the look.
  bool get _isCentred =>
      heading == ScreenHeading.center ||
      look.components.header == LookHeader.centered;

  bool get _isGathered => isWrittenBelow || field != null;

  double get _name => _isGathered
      ? 0
      : _isCentred
          ? (subtitle == null ? 0 : text.scale(13) * 1.5 + 8)
          : text.scale(_large) * 1.35 +
              (subtitle == null ? 8 : text.scale(13) * 1.5 + 10);

  /// Where the name stands under the edge of the screen: below the buttons, or higher where there
  /// are none.
  double get _above =>
      _isCentred || leading != null || actions.isNotEmpty ? _row : 26;

  @override
  double get minExtent => top + _row;

  @override
  double get maxExtent => math.max(minExtent, top + _above + _name);

  /// A field after dark is clear glass: over the picture a page begins in it has a ground of its own.
  Color? get _groundOfTheField => look.isDark && wayOfTheName != null
      ? look.palette.background.withValues(alpha: .74)
      : null;

  /// Lets [name] come up once the page has gone so far that what it begins with has taken its own name out of sight.
  Widget _comingUp(BuildContext context, double shrink, Widget name) {
    if (!isWrittenBelow) return name;

    Widget after(double gone, double way) => Opacity(
        opacity: ((gone - way + _comesUp) / _comesUp).clamp(0, 1), child: name);
    final position = Scrollable.maybeOf(context)?.position;

    // The header is told how far the page has gone only up to its own height.
    return wayOfTheName == null || position == null
        ? after(shrink, minExtent)
        : ListenableBuilder(
            listenable: position,
            builder: (context, _) => after(position.pixels, wayOfTheName!));
  }

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) {
    final most = maxExtent - minExtent;
    final gathered =
        _isGathered ? 1.0 : (shrink / math.max(1, most)).clamp(0.0, 1.0);
    final isUnder = overlaps || shrink > most;
    final strength = _isGathered
        ? (shrink / (isWrittenBelow ? _throughAPicture : 24)).clamp(0.0, 1.0)
        : isUnder
            ? 1.0
            : gathered;
    final isPlain = heading == ScreenHeading.plain;
    final isCapsule = !isPlain && look.components.header == LookHeader.capsule;
    final inset = isCapsule ? 8.0 * strength : 0.0;
    final ends = 16.0 + actions.length * 48;
    final starts = leading == null ? 20.0 : 68.0;
    final size = _isCentred ? _small : lerpDouble(_large, _small, gathered)!;

    return Stack(clipBehavior: Clip.none, children: [
      // The page's own ground behind the clock and around a floating header, where the page would run through.
      if (isCapsule || isPlain)
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: top + _row + 5,
          child: LavkooGroundPatch(strength: strength),
        ),
      Positioned(
        left: inset,
        right: inset,
        top: isCapsule ? top + 2 : 0,
        height: isCapsule ? _row - 4 : top + _row,
        child: isPlain
            ? const SizedBox.shrink()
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
          if (field case final field?)
            Expanded(
              child: Semantics(
                container: true,
                label: title,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                        shape: const StadiumBorder(), color: _groundOfTheField),
                    child: SizedBox(height: 48, child: field),
                  ),
                ),
              ),
            )
          else
            const Spacer(),
          ...actions,
        ]),
      ),
      if (field == null)
        PositionedDirectional(
          start: _isCentred
              ? math.max(starts, ends)
              : lerpDouble(20, starts, gathered),
          end: _isCentred
              ? math.max(starts, ends)
              : lerpDouble(20, ends, gathered),
          top: _isCentred
              ? top
              : lerpDouble(
                  top + _above, top, Curves.easeOut.transform(gathered)),
          height: _isCentred
              ? _row
              : lerpDouble(text.scale(_large) * 1.35, _row, gathered),
          // Its line may be higher than its place: a mark over a letter would be cut off there.
          child: OverflowBox(
            alignment: _isCentred
                ? Alignment.center
                : AlignmentDirectional.centerStart,
            minWidth: 0,
            minHeight: 0,
            maxHeight: double.infinity,
            child: _comingUp(
              context,
              shrink,
              Semantics(
                header: true,
                child: LavkooWholeWords(Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tajawalBlack.copyWith(
                      fontSize: size, height: 1.25, color: look.palette.text),
                )),
              ),
            ),
          ),
        ),
      if (subtitle case final subtitle? when gathered < 1 && !isWrittenBelow)
        PositionedDirectional(
          start: 20,
          end: 20,
          top: top +
              _above +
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
      old.field != field ||
      old.heading != heading ||
      old.isWrittenBelow != isWrittenBelow ||
      old.wayOfTheName != wayOfTheName;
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

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: LavkooPress(
        onTap: onTap,
        outline: RoundOutline.all(24),
        label: count > 0 ? '$label, $count' : label,
        gives: .92,
        child: SizedBox.square(
          dimension: 48,
          child: Stack(alignment: Alignment.center, children: [
            LavkooRoundPlate(
              size: 42,
              isLit: isOn,
              child: Icon(icon,
                  size: look.shape.iconSize.clamp(16, 22),
                  color: LavkooRoundGlass.plateInk(look, isLit: isOn)),
            ),
            if (count > 0)
              PositionedDirectional(
                  top: 1, end: 1, child: LavkooCountMark(count)),
          ]),
        ),
      ),
    );
  }
}

/// The bar at the foot of a page that holds what the page is for. Where the bar of the look floats
/// it floats as well, and what scrolls towards it goes out in the ground before it.
class LavkooActionBar extends StatelessWidget {
  const LavkooActionBar({super.key, required this.child, this.summary});

  final Widget child;

  /// What the action is about, over it: a total, a choice that was made.
  final Widget? summary;

  /// How far above the bar the page begins to go out.
  static const double _goesOut = 22;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final floats = look.components.navFloats;
    final corner = Radius.circular(look.shape.radiusCard == 0 ? 0 : 24);

    Widget clearOfTheEdge(Widget child, {required EdgeInsets by}) =>
        SafeArea(top: false, minimum: by, child: child);
    Widget glass(Widget child) => LavkooGlass(
          look: look,
          place: GlassPlace.buyBar,
          corners: floats
              ? BorderRadius.all(corner)
              : BorderRadius.vertical(top: corner),
          child: child,
        );
    final held = Column(mainAxisSize: MainAxisSize.min, children: [
      if (summary case final summary?) ...[
        summary,
        const SizedBox(height: 12),
      ],
      child,
    ]);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: floats
          ? Stack(
              fit: StackFit.passthrough,
              clipBehavior: Clip.none,
              children: [
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: -_goesOut,
                    bottom: 0,
                    child: LavkooGroundPatch(
                        isAtTheFoot: true, softEdge: _goesOut),
                  ),
                  clearOfTheEdge(
                      glass(Padding(
                          padding: const EdgeInsets.all(12), child: held)),
                      by: const EdgeInsets.fromLTRB(14, 0, 14, 10)),
                ])
          : glass(clearOfTheEdge(
              Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: held),
              by: const EdgeInsets.only(bottom: 12))),
    );
  }
}
