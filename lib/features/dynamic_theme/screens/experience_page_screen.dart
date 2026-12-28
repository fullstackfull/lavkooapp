import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/banner_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/words_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/floating_strips.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/page_bones.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/page_chapters.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/page_cover.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// A page the merchant composed, on a screen of its own.
///
/// The builder could make an Offers page, the API could serve it, and the app could not open it:
/// it fetched `home` and `header` and nothing else, so every page a merchant made after those was
/// a page nobody could reach. This is the screen that reaches them — one screen for all of them,
/// because a composed page is a list of sections and the renderers already know how to draw those.
///
/// It opens like a magazine: what stands first is its cover, up to the edge of the glass, and the
/// names of its parts lie under the header, each a way to its part. Everything below is the merchant's.
class ExperiencePageScreen extends StatefulWidget {
  const ExperiencePageScreen({super.key, required this.slug, this.title});

  /// The page's address, which is what both clients ask for.
  final String slug;

  /// What the page is called until it says so itself.
  final String? title;

  @override
  State<ExperiencePageScreen> createState() => _ExperiencePageScreenState();
}

class _ExperiencePageScreenState extends State<ExperiencePageScreen> {
  final ScrollController _page = ScrollController();
  late final PageReading _reading = PageReading(_page);

  @override
  void initState() {
    super.initState();
    _askForIt();
  }

  @override
  void dispose() {
    _reading.dispose();
    _page.dispose();
    super.dispose();
  }

  void _askForIt() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<DynamicThemeController>().loadPage(widget.slug);
      });

  /// The page has become longer or shorter, which is when one of its parts came or went.
  bool _onMeasured(ScrollMetricsNotification notification) {
    if (notification.depth == 0) _reading.count();
    return false;
  }

  @override
  Widget build(BuildContext context) => Consumer<DynamicThemeController>(
        builder: (context, controller, _) {
          final payload = controller.page(widget.slug);

          // A language switch (or any purge) can empty the held page while this screen is open;
          // with nothing in flight and no recorded failure, ask again — loadPage dedupes, so an
          // extra call is free.
          if (payload == null &&
              !controller.isPageLoading(widget.slug) &&
              !controller.pageFailed(widget.slug)) {
            _askForIt();
          }

          final parts = [
            ...?payload?.sections.where((section) => !section.floats),
          ];
          // For a shop that sends no title of the page itself: its address is not a name to show a
          // customer, so the page is called what it begins with.
          final first =
              parts.map((section) => section.firstWords).nonNulls.firstOrNull;
          final title = payload?.title ?? widget.title ?? first ?? '';

          return Stack(fit: StackFit.expand, children: [
            NotificationListener<ScrollMetricsNotification>(
              onNotification: _onMeasured,
              child: LavkooPage(
                title: title,
                controller: _page,
                beginsWithItsName: payload == null || parts.isNotEmpty,
                onRefresh: () => payload == null
                    ? controller.retryPage(widget.slug)
                    : controller.refreshPage(widget.slug),
                slivers: payload == null
                    ? [_onItsWay(context, controller)]
                    : parts.isEmpty
                        ? [_nothing(context)]
                        : _composed(context, title, parts),
              ),
            ),
            if (payload != null) FloatingStrips(sections: payload.sections),
          ]);
        },
      );

  List<Widget> _composed(
      BuildContext context, String title, List<ThemeSectionSchema> parts) {
    final look = LavkooLook.of(context);
    final registry = context.read<SectionRendererRegistry>();
    Widget part(ThemeSectionSchema section) => SectionBoundary(
          key: ValueKey(section.uuid),
          anchor: _reading.placeOf(section.uuid),
          section: section,
          registry: registry,
        );
    Widget styled(Widget child) => SliverToBoxAdapter(
        child: ThemeStyle(fallback: Theme.of(context), child: child));

    final cover =
        BannerSectionRenderer.leadingLook(look, parts.first, isACover: true) ??
            WordsSectionRenderer.leadingLook(look, parts.first);
    final isNamed = cover != null || parts.first.beginsWith(title);
    final follow = cover == null ? parts : parts.skip(1);

    return [
      if (cover != null)
        styled(PageCover(look: cover, child: part(parts.first)))
      else if (!isNamed && title.isNotEmpty)
        styled(PageCover(look: look.night, child: NamedPlace(name: title))),
      PageChapters(reading: _reading),
      styled(Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final section in follow) part(section)],
      )),
    ];
  }

  /// Failed is not "still arriving": say it did not load, and offer to ask again.
  Widget _onItsWay(BuildContext context, DynamicThemeController controller) =>
      controller.pageFailed(widget.slug) &&
              !controller.isPageLoading(widget.slug)
          ? _inTheMiddle(LavkooAskAgain(
              title: getTranslated('this_page_could_not_be_loaded', context),
              onAsk: () => controller.retryPage(widget.slug)))
          : const SliverToBoxAdapter(child: PageBones());

  Widget _nothing(BuildContext context) => _inTheMiddle(LavkooEmpty(
      scene: LavkooScene.shelf,
      title: getTranslated('this_page_has_no_content_yet', context) ?? ''));

  Widget _inTheMiddle(Widget child) =>
      SliverFillRemaining(hasScrollBody: false, child: Center(child: child));
}
