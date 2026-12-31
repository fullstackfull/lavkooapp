import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/narrowing/found_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/common/narrowing/what_the_shop_offers.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/page/search_examples.dart';
import 'package:syriapharmacy/features/identities/widgets/people_called.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/models/suggested_product.dart';
import 'package:syriapharmacy/features/search_product/widgets/search_ideas.dart';
import 'package:syriapharmacy/features/search_product/widgets/suggested_products.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// Looks for a product by its name. The page is the field: under it stand ideas while it is empty, products that answer to what is being
/// written, and everything that was found once it is asked for.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.words});

  /// What is looked for as soon as the page opens.
  final String? words;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

enum _Step { ideas, writing, found }

class _SearchScreenState extends State<SearchScreen> {
  final _written = TextEditingController();
  final _focus = FocusNode();
  final _scrolling = ScrollController();
  late final NarrowedProducts _found;
  Animation<double>? _coming;

  /// The words of the results that are shown, null while none are.
  String? _shown;

  String get _words => _written.text.trim();

  _Step get _step => _words.isEmpty
      ? _Step.ideas
      : _words == _shown
          ? _Step.found
          : _Step.writing;

  @override
  void initState() {
    super.initState();
    final search = context.read<SearchProductController>()..initHistoryList();
    _found = NarrowedProducts(
      (words, narrowing, offset) => search.productsFor(
          query: words, narrowing: narrowing, offset: offset),
      storefrontChangeNotifier: context.read<StorefrontChangeNotifier?>(),
    )..addListener(_redraw);
    if (widget.words?.trim() case final words? when words.isNotEmpty) {
      _written.text = words;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _lookFor(words);
      });
    }
    _written.addListener(_redraw);
  }

  /// Whoever comes to write finds the keyboard open, once the page stands still.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_coming != null || (widget.words?.trim().isNotEmpty ?? false)) return;
    _coming = ModalRoute.of(context)?.animation
      ?..addStatusListener(_beginToWrite);
    _beginToWrite(_coming?.status ?? AnimationStatus.completed);
  }

  void _beginToWrite(AnimationStatus status) {
    if (status.isCompleted && _words.isEmpty) _focus.requestFocus();
  }

  @override
  void dispose() {
    _coming?.removeStatusListener(_beginToWrite);
    _written.dispose();
    _focus.dispose();
    _scrolling.dispose();
    _found.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  /// Other words are another question: what the ones before were narrowed by does not go with them.
  void _lookFor(String written) {
    final words = written.trim();
    if (words.isEmpty) {
      _focus.requestFocus();
      return;
    }
    _focus.unfocus();
    context.read<SearchProductController>().saveSearchAddress(words);
    _shown = words;
    _written.value = TextEditingValue(
        text: words, selection: TextSelection.collapsed(offset: words.length));
    if (_scrolling.hasClients) _scrolling.jumpTo(0);
    _found.askFor(words: words, narrowing: const Narrowing());
  }

  void _open(SuggestedProduct product, {String? photoTag}) {
    _focus.unfocus();
    context.read<SearchProductController>().saveSearchAddress(product.name);
    RouterHelper.getProductDetailsRoute(
        action: RouteAction.push,
        productId: product.id,
        slug: product.slug,
        heroTag: photoTag);
  }

  /// Back leaves what was found first, and the page after it. Whoever was sent here with words goes back to where they came from.
  bool get _isAtItsBeginning =>
      _step == _Step.ideas || _shown == widget.words?.trim();

  void _back() {
    if (_isAtItsBeginning) {
      LavkooPage.leave(context);
      return;
    }
    _shown = null;
    _written.clear();
    _found.forget();
    if (_scrolling.hasClients) _scrolling.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _isAtItsBeginning,
        onPopInvokedWithResult: (hasGone, _) {
          if (!hasGone) _back();
        },
        child: LavkooPage(
          screen: 'shop-search',
          title: getTranslated('search_product', context)!,
          controller: _scrolling,
          onBack: _back,
          isEmpty:
              _step == _Step.found && _found.hasCome && _found.products.isEmpty,
          onRefresh: _step == _Step.found ? _found.askFor : null,
          field: SearchExamples(
            usual: getTranslated('search_product', context)!,
            builder: (context, words) => LavkooSearchField(
              controller: _written,
              focusNode: _focus,
              hint: words,
              onSearch: _lookFor,
              onClear: _focus.requestFocus,
            ),
          ),
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 10)),
            if (_step != _Step.ideas)
              SliverToBoxAdapter(
                  child: PeopleCalled(
                      _step == _Step.found ? _found.words : _words)),
            switch (_step) {
              _Step.ideas =>
                SliverToBoxAdapter(child: SearchIdeas(onLookFor: _lookFor)),
              _Step.writing => SliverToBoxAdapter(
                  child: SuggestedProducts(
                      written: _words, onTake: _open, onLookFor: _lookFor),
                ),
              _Step.found => FoundProducts(
                  found: _found,
                  scrolling: _scrolling,
                  offer: whatThisListOffers,
                  onQuestions: () =>
                      askWhatNarrows(context, words: _found.words),
                  nothing: _Nothing(_found),
                ),
            },
          ],
        ),
      );
}

/// The shop has nothing of that name, or nothing that is left after it was narrowed.
class _Nothing extends StatelessWidget {
  const _Nothing(this.found);

  final NarrowedProducts found;

  @override
  Widget build(BuildContext context) => Column(children: [
        LavkooEmpty(
          scene: LavkooScene.searchNone,
          title: getTranslated('nothing_called', context)!
              .replaceFirst('{words}', keptApart(found.words)),
          note: getTranslated('no_product_found_here', context),
          action: found.narrowing.isNone
              ? null
              : CustomButton(
                  isBorder: true,
                  buttonText: getTranslated('without_the_filter', context),
                  onTap: () => found.askFor(narrowing: const Narrowing()),
                ),
        ),
        const DepartmentsToLookIn(),
      ]);
}
