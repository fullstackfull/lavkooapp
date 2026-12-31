import 'dart:math' as math;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/banner_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/first_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/product_signs.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_taps.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_draft_notice.dart';
import 'package:syriapharmacy/features/home/widgets/lavkoo_home_header.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_lead.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_reveal.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

/// The part of a home page that leads it: its picture lies behind the header of the page.
class HomeLead {
  const HomeLead._(this._place, this.look);

  /// How many sections are drawn on it, above it.
  final int _place;

  /// What the header stands over while it is open.
  final LavkooLook look;

  /// The strips of words that lie on the picture where they stand before it.
  static const _strips = {'announcement_bar', 'ticker'};

  /// The part that leads [theme]'s home in the look of [page], or null where none reaches up there.
  static HomeLead? of(LavkooLook page, DynamicThemeController theme) {
    final shown = _shownBy(theme);
    final place = shown.indexWhere((part) => !_strips.contains(part.type));
    if (place < 0) return null;

    final look = BannerSectionRenderer.leadingLook(page, shown[place]);
    return look == null ? null : HomeLead._(place, look);
  }

  static List<ThemeSectionSchema> _shownBy(DynamicThemeController theme) => [
        ...theme.headerSections,
        ...theme.sections,
      ]
          .where((section) =>
              !section.floats && section.type != ProductSigns.type)
          .toList(growable: false);
}

/// The published home content, embedded INSIDE the app's own home screen.
///
/// This deliberately does not scroll, own a Scaffold, or draw any chrome: the app bar, the search
/// field, the drawer and the bottom navigation belong to the app and are never builder-controlled.
/// The Theme Builder replaces only the CONTENT of the home page — the rails, banners and blocks
/// below the app's own header — which is what a merchant editing "the home page" means.
///
/// Triggers a sync on first build (resume syncs come from the controller's own lifecycle
/// observer), and renders header-page sections first so the announcement bar still lands on top
/// of the content.
///
/// As a [DynamicHomeSections.sliver] a section is built, and what it shows asked for, a little before it is scrolled to, and stays built.
class DynamicHomeSections extends StatefulWidget {
  const DynamicHomeSections({super.key}) : isSliver = false;
  const DynamicHomeSections.sliver({super.key}) : isSliver = true;

  final bool isSliver;

  @override
  State<DynamicHomeSections> createState() => _DynamicHomeSectionsState();
}

class _DynamicHomeSectionsState extends State<DynamicHomeSections> {
  /// How high an announcement of one line is.
  static const double _announcement = 54;

  /// How far the first products stand on the foot of the picture that leads the page.
  static const double _counter = 50;

  /// The experiment tag each anchored section carries, so its impression reports the variant.
  final Map<String, String> _experimentTags = {};

  GlobalKey? _registerAnchor(ThemeSectionSchema section) {
    final entity = section.countedAs;
    if (entity == null) return null;

    final tag = section.experimentTag;
    if (tag != null) {
      _experimentTags[entity] = tag;
    } else {
      _experimentTags.remove(entity);
    }

    return _anchors.putIfAbsent(entity, GlobalKey.new);
  }

  /// One key per section id, so the impression check can ask where each one actually is.
  final Map<String, GlobalKey> _anchors = {};

  ScrollPosition? _position;
  Timer? _settle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DynamicThemeController>().sync();
      _watchScrolling();
      // What is on screen before anybody scrolls is also seen — and for a short page it is
      // everything that will ever be seen.
      _reportVisible();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The idiomatic place to find an ancestor, and the one that runs again if the screen is
    // rebuilt under a different scroll view.
    _watchScrolling();
  }

  @override
  void dispose() {
    _settle?.cancel();
    _position?.removeListener(_onScroll);
    super.dispose();
  }

  /// Listen to the screen's own scroll view, from inside it.
  ///
  /// One listener for the whole page rather than one per section: a scroll notification fires on
  /// every frame of a fling, and fifteen listeners each measuring themselves would be a real cost
  /// on a phone for a number nobody reads in real time.
  void _watchScrolling() {
    try {
      final position = Scrollable.maybeOf(context)?.position;
      if (position == null || identical(position, _position)) return;

      _position?.removeListener(_onScroll);
      _position = position..addListener(_onScroll);
    } catch (_) {
      // A screen that does not scroll reports what was visible on the first frame and no more.
    }
  }

  void _onScroll() {
    // Measured when the scroll settles, not on every frame of it: what a shopper flew past at
    // speed is not what they saw, and the geometry costs a walk over the sections.
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 220), _reportVisible);
  }

  /// Report every section whose box currently overlaps the screen.
  void _reportVisible() {
    if (!mounted) return;

    try {
      final screen = MediaQuery.sizeOf(context).height;

      _anchors.forEach((entity, key) {
        final box = key.currentContext?.findRenderObject();
        if (box is! RenderBox || !box.hasSize || box.size.height <= 0) return;

        final top = box.localToGlobal(Offset.zero).dy;
        final bottom = top + box.size.height;
        final onScreen = bottom.clamp(0.0, screen) - top.clamp(0.0, screen);

        // A quarter of the section — or half the viewport, whichever is SMALLER: a hero taller
        // than four screens can never show a quarter of itself at once, and the old rule made
        // such a section invisible to measurement no matter how long anyone looked at it.
        final needed = math.min(box.size.height * 0.25, screen * 0.5);
        if (onScreen >= needed) {
          AnalyticsReporter.sectionSeen(entity, experiment: _experimentTags[entity]);
        }
      });
    } catch (_) {
      // Measuring a page never breaks it.
    }
  }

  /// A section comes into place as the scroll brings it on screen, the way the theme lets things
  /// come in. One that asks for a way of its own brings its own parts in.
  static Widget _comingIn(ThemeSectionSchema section, {required Widget child}) {
    final key = ValueKey(section.uuid);
    return arrivalOf(section.settings) == null
        ? LavkooReveal(key: key, child: child)
        : KeyedSubtree(key: key, child: child);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DynamicThemeController>(
      builder: (context, controller, _) {
        if (!controller.hasPublishedTheme) {
          return widget.isSliver
              ? const SliverToBoxAdapter()
              : const SizedBox.shrink();
        }

        final registry = context.read<SectionRendererRegistry>();
        final shown = HomeLead._shownBy(controller);
        final lead = HomeLead.of(LavkooLook.of(context), controller);
        final first = lead?._place ?? 0;
        Widget part(ThemeSectionSchema section) => _comingIn(
              section,
              child: SectionBoundary(
                // The anchor the impression check measures. Kept out here rather than inside the
                // boundary so one map holds every section's position and one pass reads them.
                anchor: _registerAnchor(section),
                section: section,
                registry: registry,
              ),
            );
        // Nothing is added to the page unless the server answered a draft, which it does only for
        // a request that carried a signed preview token (J-V1): for every shopper, on every build,
        // this list is the one it has always been.
        final before = [
          if (controller.isShowingADraft)
            const ThemeDraftNotice(
                margin: EdgeInsets.all(Dimensions.paddingSizeSmall)),
          ...shown.take(first).map(part),
        ];
        Widget led(double foot) => LavkooLead(
              behind: LavkooHomeHeader.heightOf(context),
              covered: LavkooHomeHeader.heightOf(context) +
                  _announcement * before.length,
              look: lead!.look,
              foot: foot,
              before: before.isEmpty
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: before,
                    ),
              child: part(shown[first]),
            );
        final follow = shown.skip(lead == null ? 0 : first + 1).toList();
        final sold = lead == null ? null : FirstProducts.of(follow);

        final top = [
          if (lead == null)
            ...before
          else if (sold == null)
            led(0)
          else
            FirstProducts(section: sold, overlap: _counter, lead: led),
        ];

        return ThemeStyle(
          fallback: Theme.of(context),
          child: widget.isSliver
              ? SliverList.builder(
                  itemCount: top.length + follow.length,
                  itemBuilder: (context, place) => _StaysBuilt(
                    key: place < top.length
                        ? ValueKey(-1 - place)
                        : ValueKey('of ${follow[place - top.length].uuid}'),
                    child: place < top.length
                        ? top[place]
                        : part(follow[place - top.length]),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [...top, ...follow.map(part)],
                ),
        );
      },
    );
  }
}

/// A part of a long page that was built once is not built again: what stands in it, such as the picture a slider is at, is still there when
/// the reader comes back up.
class _StaysBuilt extends StatefulWidget {
  const _StaysBuilt({super.key, required this.child});

  final Widget child;

  @override
  State<_StaysBuilt> createState() => _StaysBuiltState();
}

class _StaysBuiltState extends State<_StaysBuilt>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// One section, isolated from the rest of the page.
///
/// Shared with the composed-page screen: a section behaves the same wherever a merchant put it,
/// and a second copy of the error boundary would be a second place for one to be missing.
class SectionBoundary extends StatelessWidget {
  const SectionBoundary({
    super.key,
    required this.section,
    required this.registry,
    this.anchor,
  });

  /// Whether [context] is drawn inside a section of the theme, and not on a screen of the app's own.
  static bool isAround(BuildContext context) =>
      context.findAncestorWidgetOfExactType<SectionBoundary>() != null;

  final ThemeSectionSchema section;
  final SectionRendererRegistry registry;

  /// Where this section is on screen, for the page's impression check. Null for a section with no
  /// server id — there would be nothing to report it against.
  final GlobalKey? anchor;

  @override
  Widget build(BuildContext context) {
    // Construction errors are caught by the registry's own try/catch. Errors thrown DEEPER —
    // inside a descendant's build, after this method has returned — can only be softened by the
    // app-level ErrorWidget.builder installed at startup (release builds put a small pane
    // with a way to try again there; debug builds keep Flutter's red screen so developers see the error).
    // A builder swapped here and restored in a finally never covered them: descendants build
    // later in the frame, after the restore.
    final rendered = SectionTaps(
      section: section,
      child: SectionStage(
        section: section,
        builder: (context, section) =>
            registry.render(context, section) ?? const SizedBox.shrink(),
      ),
    );

    // The anchor wraps rather than replaces: a KeyedSubtree adds no box and no layout, so a
    // section measures exactly what it drew.
    return anchor == null ? rendered : KeyedSubtree(key: anchor, child: rendered);
  }
}

/// What the engine is currently doing, for a debug build or an internal diagnostics screen.
///
/// Deliberately not shown to shoppers: "3 sections were withheld from this build" is a sentence
/// for whoever is deciding when to ship the next release, not for someone buying medicine.
class ThemeEngineDiagnostics extends StatelessWidget {
  const ThemeEngineDiagnostics({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DynamicThemeController>();
    final registry = context.read<SectionRendererRegistry>();
    final payload = controller.payload;

    final rows = <String, String>{
      'revision': '${payload.revision}',
      'schema': '${payload.schemaVersion} (client ${ThemeEngine.schemaVersion})',
      'engine': '${payload.engineVersion} (client ${ThemeEngine.engineVersion})',
      'checksum': payload.checksum ?? '—',
      'published': payload.publishedAt ?? '—',
      'sections': '${payload.sections.length}',
      'renderers': '${registry.registeredTypes.length}',
      if (payload.withheld.isNotEmpty)
        'withheld_by_server': payload.withheld.entries
            .map((entry) => '${entry.key} (${entry.value})')
            .join(', '),
      if (registry.unhandledTypes.isNotEmpty)
        'no_local_renderer': registry.unhandledTypes.join(', '),
      if (controller.lastError != null) 'last_error': controller.lastError!,
    };

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final row in rows.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 150,
                  child: Text(
                    row.key,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(child: Text(row.value)),
              ],
            ),
          ),
      ],
    );
  }
}
