import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/banner_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/floating_strips.dart';

/// The row of a page that stands for what a screen of the app does itself.
const String _theScreen = 'page_core';

/// Says that this app stands sections around its own screens. The row itself is drawn by the
/// screen, see [AroundTheScreen].
class ScreenItselfRenderer extends SectionRenderer {
  const ScreenItselfRenderer();

  @override
  List<String> get types => const [_theScreen];

  @override
  bool canRender(ThemeSectionSchema section) => false;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) => null;
}

/// How the name of a screen is written at its head.
enum ScreenHeading { theme, center, plain }

/// The places of a screen where its merchant may have put something. Each of them takes no room
/// where nothing was.
class ScreenParts {
  const ScreenParts._(this._state);

  final _AroundTheScreenState? _state;

  /// Whether anything stands over what the screen itself does.
  bool get hasAbove => _state?._isAboveShown ?? false;

  /// The sections over what the screen itself does, [clear] of whatever lies over its head, the first of them [asTheHead] where it is that.
  Widget above({double clear = 0, Widget Function(Widget first)? asTheHead}) =>
      SliverToBoxAdapter(
        child: switch (_state) {
          final state? when state._isAboveShown => _Sections(
              sections: state._above, clear: clear, asTheHead: asTheHead),
          _ => null,
        },
      );

  /// How high the picture is that the page begins with, see [ScreenHead], or null where it begins with none.
  double? headOf(BuildContext context) => switch (_first) {
        final first? => BannerSectionRenderer.headOfAPage(context, first),
        _ => null,
      };

  /// The sections under it. A list that goes on as it is read comes to its end before them, unless
  /// the screen [goesOn] beneath them.
  Widget below({bool goesOn = false}) {
    final state = _state;
    if (state == null || state._below.isEmpty || !goesOn && state._isMore) {
      return const SliverToBoxAdapter();
    }

    return SliverList.builder(
      itemCount: state._below.length,
      itemBuilder: (context, at) => _Sections(sections: [state._below[at]]),
    );
  }

  bool get _hasBelow => _state?._below.isNotEmpty ?? false;

  /// A page with nothing to show says so over its whole height. Where sections stand under it, it
  /// takes what it needs, so that they are not a screen away.
  Widget fitted(Widget sliver) => switch (sliver) {
        SliverFillRemaining(hasScrollBody: false, :final child)
            when _hasBelow =>
          SliverToBoxAdapter(
            child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 200),
                child: child),
          ),
        _ => sliver,
      };

  /// What the strips over the foot of the screen would otherwise hide of its end.
  Widget get foot => SliverToBoxAdapter(
        child: _state == null
            ? null
            : ValueListenableBuilder<double>(
                valueListenable: _state._strips,
                builder: (context, height, _) =>
                    SizedBox(height: height == 0 ? 0 : height + 12)),
      );

  /// Whether what stands first over the screen writes this [name] of it already.
  bool begins(String name) => _first?.beginsWith(name) ?? false;

  /// Whether what stands first over the screen says what it is, in whatever words.
  bool get hasHeading => _first?.isAHeading ?? false;

  /// Whether a section of this [type] stands anywhere around the screen, so that the screen need not say the same again.
  bool holds(String type) => switch (_state) {
        final state? =>
          state._above.followedBy(state._below).any((one) => one.type == type),
        _ => false,
      };

  ThemeSectionSchema? get _first => switch (_state) {
        final state? when state._isAboveShown => state._above.first,
        _ => null,
      };

  ScreenHeading get heading =>
      ScreenHeading.values
          .where((kind) =>
              kind.name == _state?._itself?.settings.string('page_heading'))
          .firstOrNull ??
      ScreenHeading.theme;
}

/// Stands what a merchant arranged for a screen of the app around what the screen itself does.
///
/// The screen is there at once and stays as it is: it does not wait for the sections, keeps its
/// state when they come, and is alone where the shop sends none or cannot be reached.
class AroundTheScreen extends StatefulWidget {
  const AroundTheScreen(
      {super.key,
      required this.slug,
      this.subject = const {},
      this.isEmpty = false,
      required this.builder});

  /// The name the shop knows the screen by, or null for one nothing is arranged around.
  final String? slug;

  /// The brand, the department or the product it shows, by the names the shop asks for them under.
  /// Told to the shop only where it says that this decides what stands there.
  final Map<String, String> subject;

  /// Whether the screen has nothing of the customer's to show, which some sections wait for.
  final bool isEmpty;

  final Widget Function(BuildContext context, ScreenParts parts) builder;

  /// How many products stand in a row here, or null where that is left to the app. No more of them
  /// than can still be read.
  static int? columnsOf(BuildContext context) {
    final asked =
        context.dependOnInheritedWidgetOfExactType<_Screen>()?.columns;
    return asked?.clamp(
        2, math.max(2, MediaQuery.sizeOf(context).width ~/ _narrowest));
  }

  static const double _narrowest = 170;

  /// What a list that goes on tells whether there is more of it, itself first; null where nobody
  /// has to know.
  static void Function(Object list, {required bool isMore})? listsOf(
          BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Screen>()?.state._tellMore;

  @override
  State<AroundTheScreen> createState() => _AroundTheScreenState();
}

class _AroundTheScreenState extends State<AroundTheScreen> {
  /// All that stands beside paying: nothing there leads away from it. The server holds to the same
  /// here and below.
  static const Set<String> _whilePaying = {
    'usp_strip',
    'section_heading',
    'rich_text',
    'faq',
    'shipping_cutoff',
    'divider',
    'spacer',
  };
  static const Map<String, Set<String>> _nothingBut = {
    'shop-checkout': _whilePaying,
    'shop-cart': {
      ..._whilePaying,
      'announcement_bar',
      'coupon_strip',
      'product_slider',
      'recently_viewed',
      'bundle',
      'category_grid',
      'interest_tiles',
      'banner_strip',
    },
  };

  /// A merchant's own markup never stands beside what is the customer's alone.
  static const Set<String> _personal = {
    'shop-account',
    'shop-wishlist',
    'shop-orders',
    'shop-wallet',
    'shop-loyalty',
  };

  bool _mayStand(String type) =>
      type == _theScreen ||
      (_nothingBut[widget.slug]?.contains(type) ??
          !(type == 'custom_html' && _personal.contains(widget.slug)));

  /// Told once more after the strips are gone, which may be after this is: so nobody disposes of it.
  final ValueNotifier<double> _strips = ValueNotifier(0);
  final Set<Object> _goingOn = {};

  DynamicThemeController? _controller;
  ThemePayload? _page;
  ThemeSectionSchema? _itself;
  List<ThemeSectionSchema> _above = const [];
  List<ThemeSectionSchema> _below = const [];
  List<ThemeSectionSchema> _floating = const [];

  /// Whoever has read on is not pushed away from where they are: what comes late over their heads
  /// waits until they are back at the top.
  bool _isAboveShown = false;
  double _read = 0;

  bool get _isMore => _goingOn.isNotEmpty;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller =
        Provider.of<DynamicThemeController?>(context, listen: false);
    if (controller == _controller) return;
    _controller?.removeListener(_lookAgain);
    _controller = controller?..addListener(_lookAgain);
    // A screen opened from outside may be the first of the app, before its home asked for anything.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.slug != null) _controller?.syncOnce();
    });
    _look();
  }

  @override
  void didUpdateWidget(AroundTheScreen old) {
    super.didUpdateWidget(old);
    if (old.slug != widget.slug || !mapEquals(old.subject, widget.subject)) {
      _look();
    }
    if (old.isEmpty != widget.isEmpty) _take(_page);
  }

  @override
  void dispose() {
    _controller?.removeListener(_lookAgain);
    super.dispose();
  }

  void _lookAgain() {
    if (_look()) setState(() {});
  }

  /// Whether what stands around the screen is no longer what it was.
  bool _look() {
    final controller = _controller;
    final slug = widget.slug;
    if (controller == null || slug == null) return false;

    final isArranged = controller.payload.screens.contains(slug);
    final address = controller.payload.screensBySubject.contains(slug)
        ? [
            slug,
            for (final MapEntry(:key, :value) in widget.subject.entries)
              '$key=${Uri.encodeQueryComponent(value)}',
          ].join('&')
        : slug;
    final page = isArranged ? controller.page(address) : null;
    if (isArranged &&
        page == null &&
        !controller.isPageLoading(address) &&
        !controller.pageFailed(address)) {
      _ask(controller, address);
    }
    if (identical(page, _page)) return false;
    _take(page);
    return true;
  }

  void _ask(DynamicThemeController controller, String address) {
    // After the frame: asking tells whoever listens, which a build may not do.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.loadPage(address);
    });
  }

  void _take(ThemePayload? page) {
    final sections = [
      for (final section in page?.sections ?? const <ThemeSectionSchema>[])
        if (_mayStand(section.type) &&
            (widget.isEmpty ||
                !section.settings.flag('only_in_an_empty_basket', false)))
          section,
    ];
    final place = sections.indexWhere((section) => section.type == _theScreen);
    List<ThemeSectionSchema> inThePage(Iterable<ThemeSectionSchema> some) =>
        some.where((section) => !section.floats).toList(growable: false);

    _page = page;
    _itself = place < 0 ? null : sections[place];
    _above = place < 0 ? const [] : inThePage(sections.take(place));
    _below = inThePage(sections.skip(place + 1));
    _floating = sections.where((section) => section.floats).toList();
    _isAboveShown = _above.isNotEmpty && _read <= 0;
  }

  bool _follow(ScrollNotification moved) {
    if (moved.depth != 0 || moved.metrics.axis != Axis.vertical) return false;
    _read = moved.metrics.pixels;
    if (_read <= 0 && !_isAboveShown && _above.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _isAboveShown = _above.isNotEmpty);
      });
    }
    return false;
  }

  void _tellMore(Object who, {required bool isMore}) {
    final was = _isMore;
    isMore ? _goingOn.add(who) : _goingOn.remove(who);
    if (was == _isMore || _below.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slug == null) {
      return widget.builder(context, const ScreenParts._(null));
    }

    final columns = _itself?.settings.integer('columns', 0) ?? 0;

    return _Screen(
      state: this,
      columns: columns == 0 ? null : columns,
      child: NotificationListener<ScrollNotification>(
        onNotification: _follow,
        child: Builder(
            builder: (context) => widget.builder(context, ScreenParts._(this))),
      ),
    );
  }
}

/// Lies over the foot of what scrolls on a screen, above whatever bar it has there.
class StripsOverTheScreen extends StatelessWidget {
  const StripsOverTheScreen({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screen = context.dependOnInheritedWidgetOfExactType<_Screen>();
    if (screen == null) return child;

    return Stack(fit: StackFit.expand, children: [
      child,
      if (screen.floating.isNotEmpty)
        FloatingStrips(sections: screen.floating, height: screen.state._strips),
    ]);
  }
}

class _Screen extends InheritedWidget {
  _Screen({required this.state, required this.columns, required super.child})
      : floating = state._floating;

  final _AroundTheScreenState state;
  final int? columns;
  final List<ThemeSectionSchema> floating;

  @override
  bool updateShouldNotify(_Screen old) =>
      old.columns != columns || old.floating != floating;
}

class _Sections extends StatelessWidget {
  const _Sections({required this.sections, this.clear = 0, this.asTheHead});

  final List<ThemeSectionSchema> sections;
  final double clear;
  final Widget Function(Widget first)? asTheHead;

  @override
  Widget build(BuildContext context) {
    final registry = context.read<SectionRendererRegistry>();
    Widget part(ThemeSectionSchema section) => SectionBoundary(
        key: ValueKey(section.uuid), section: section, registry: registry);
    final follow = asTheHead == null ? sections : sections.skip(1);

    return Padding(
      padding: EdgeInsets.only(top: clear),
      child: ThemeStyle(
        fallback: Theme.of(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (asTheHead case final asTheHead?)
              asTheHead(part(sections.first)),
            for (final section in follow) part(section),
          ],
        ),
      ),
    );
  }
}
