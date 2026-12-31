import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_rail.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// All the people or shops of one kind, as many as the reader goes down to, and one of them by name.
class IdentitiesScreen extends StatefulWidget {
  const IdentitiesScreen({super.key, required this.kind, required this.title});

  final String kind;
  final String title;

  @override
  State<IdentitiesScreen> createState() => _IdentitiesScreenState();
}

class _IdentitiesScreenState extends State<IdentitiesScreen> {
  final _scrolling = ScrollController();
  final _written = TextEditingController();

  String _words = '';
  List<Identity> _people = const [];
  IdentityList? _last;
  bool _onlyFollowed = false;

  /// Whether the shop lets this customer ask for only those they follow.
  bool _mayAskForFollowed = false;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void dispose() {
    _scrolling.dispose();
    _written.dispose();
    super.dispose();
  }

  /// Whether that part came.
  Future<bool> _ask([int page = 1]) async {
    final (words, onlyFollowed) = (_words, _onlyFollowed);
    final answer = await sl<IdentityShop>().list(widget.kind,
        page: page, words: words, onlyFollowed: onlyFollowed);
    if (!mounted || words != _words || onlyFollowed != _onlyFollowed) {
      return true;
    }
    final came = answer.came;
    setState(() {
      _hasFailed = came == null && !answer.isGone;
      if (came != null) {
        _last = came;
        _mayAskForFollowed = came.isOfFollowed != null;
        _people = page == 1 ? came.people : [..._people, ...came.people];
      } else if (answer.isGone && page == 1) {
        _people = const [];
        _last = IdentityList(
            title: widget.title, people: const [], page: 1, lastPage: 1);
      }
    });
    return came != null || answer.isGone;
  }

  void _lookFor(String words) {
    if (words.trim() == _words) return;
    setState(() {
      _words = words.trim();
      _last = null;
      _people = const [];
    });
    _ask();
  }

  void _show({required bool onlyFollowed}) {
    if (onlyFollowed == _onlyFollowed) return;
    setState(() {
      _onlyFollowed = onlyFollowed;
      _last = null;
      _people = const [];
    });
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final last = _last;

    return LavkooPage(
      screen: 'people-and-shops',
      title: last == null || last.title.isEmpty ? widget.title : last.title,
      controller: _scrolling,
      onRefresh: _ask,
      isEmpty: last != null && _people.isEmpty,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (last?.text case final text?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(text,
                          textAlign: beginningOf(context),
                          style: textRegular.copyWith(
                              fontSize: 15,
                              height: 1.5,
                              color: look.palette.mutedText)),
                    ),
                  LavkooSearchField(
                    controller: _written,
                    hint: getTranslated('search_by_name', context)!,
                    onSearch: _lookFor,
                    onClear: () => _lookFor(''),
                  ),
                  if (_mayAskForFollowed) ...[
                    const SizedBox(height: 14),
                    LavkooSegments(
                      margin: EdgeInsets.zero,
                      labels: [
                        getTranslated('all', context)!,
                        getTranslated('whom_i_follow', context)!,
                      ],
                      index: _onlyFollowed ? 1 : 0,
                      onSelect: (index) => _show(onlyFollowed: index == 1),
                    ),
                  ],
                ]),
          ),
        ),
        if (last == null)
          SliverToBoxAdapter(
            child: _hasFailed ? LavkooAskAgain(onAsk: _ask) : const _Waiting(),
          )
        else if (_people.isEmpty)
          SliverToBoxAdapter(
            child: LavkooEmpty(
              scene: LavkooScene.searchNone,
              title: getTranslated(
                  _words.isNotEmpty
                      ? 'no_name_like_that'
                      : _onlyFollowed
                          ? 'you_follow_nobody_here_yet'
                          : 'nobody_here_yet',
                  context)!,
            ),
          )
        else
          LavkooPager(
            controller: _scrolling,
            onPaginate: _ask,
            // Pages are counted, whatever the server holds a page to be.
            limit: 1,
            totalSize: last.lastPage,
            offset: last.page,
            sliver: SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverToBoxAdapter(child: IdentityGrid(_people)),
            ),
          ),
      ],
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            for (var at = 0; at < 2; at++) ...[
              if (at > 0) const SizedBox(width: 12),
              const Expanded(
                child: AspectRatio(aspectRatio: 4 / 5, child: LavkooBone()),
              ),
            ],
          ]),
        ),
      );
}
