import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/floating_strips.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/page_bones.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// A page the merchant composed, on a screen of its own.
///
/// The builder could make an Offers page, the API could serve it, and the app could not open it:
/// it fetched `home` and `header` and nothing else, so every page a merchant made after those was
/// a page nobody could reach. This is the screen that reaches them — one screen for all of them,
/// because a composed page is a list of sections and the renderers already know how to draw those.
///
/// It owns the whole page because it IS a screen, unlike the home content which is embedded inside
/// the app's own home. Everything below its header is the merchant's.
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<DynamicThemeController>().loadPage(widget.slug);
    });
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
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                context.read<DynamicThemeController>().loadPage(widget.slug);
              }
            });
          }

          // For a shop that sends no title of the page itself: its address is not a name to show a
          // customer, so the page is called what it begins with.
          final first = payload?.sections
              .map((section) => section.firstWords)
              .nonNulls
              .firstOrNull;
          final title = payload?.title ?? widget.title ?? first ?? '';

          return Stack(fit: StackFit.expand, children: [
            LavkooPage(
              title: title,
              beginsWithItsName:
                  payload?.sections.firstOrNull?.beginsWith(title) ?? false,
              slivers: [_body(context, controller, payload)],
            ),
            if (payload != null) FloatingStrips(sections: payload.sections),
          ]);
        },
      );

  Widget _body(BuildContext context, DynamicThemeController controller,
      ThemePayload? payload) {
    if (payload == null) {
      // Failed is not "still arriving": say it did not load, and offer to ask again.
      return controller.pageFailed(widget.slug) &&
              !controller.isPageLoading(widget.slug)
          ? _nothing(
              context, LavkooScene.candleOut, 'this_page_could_not_be_loaded',
              action: CustomButton(
                  buttonText: getTranslated('try_again', context),
                  onTap: () => controller.retryPage(widget.slug)))
          : const SliverToBoxAdapter(child: PageBones());
    }
    if (payload.sections.isEmpty) {
      return _nothing(
          context, LavkooScene.shelf, 'this_page_has_no_content_yet');
    }

    final registry = context.read<SectionRendererRegistry>();
    return SliverToBoxAdapter(
      child: ThemeStyle(
        fallback: Theme.of(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final section in payload.sections)
              if (!section.floats)
                SectionBoundary(
                  key: ValueKey(section.uuid),
                  section: section,
                  registry: registry,
                ),
          ],
        ),
      ),
    );
  }

  Widget _nothing(BuildContext context, LavkooScene scene, String words,
          {Widget? action}) =>
      SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: LavkooEmpty(
              scene: scene,
              title: getTranslated(words, context) ?? '',
              action: action),
        ),
      );
}
