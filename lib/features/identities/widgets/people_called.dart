import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_rail.dart';
import 'package:syriapharmacy/helper/debounce_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// The people and shops whose names answer to [words], above the products of a search. It asks for nothing and takes no place in a shop
/// that shows no people.
class PeopleCalled extends StatefulWidget {
  const PeopleCalled(this.words, {super.key});

  final String words;

  @override
  State<PeopleCalled> createState() => _PeopleCalledState();
}

class _PeopleCalledState extends State<PeopleCalled> {
  static const int _fewestLetters = 2;

  final _pause = DebounceHelper(milliseconds: 220);
  List<Identity> _people = const [];

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(PeopleCalled old) {
    super.didUpdateWidget(old);
    if (old.words.trim() != widget.words.trim()) _pause.run(_ask);
  }

  @override
  void dispose() {
    _pause.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    if (!mounted || !IdentityShop.isOn) return;
    final words = widget.words.trim();
    final people = words.length < _fewestLetters
        ? const <Identity>[]
        : await sl<IdentityShop>().called(words);
    if (mounted && words == widget.words.trim()) {
      setState(() => _people = people);
    }
  }

  @override
  Widget build(BuildContext context) => _people.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LavkooHeading(getTranslated('people_and_shops', context)!),
            IdentityRail(_people, design: IdentityDesign.circularStory),
          ]),
        );
}
