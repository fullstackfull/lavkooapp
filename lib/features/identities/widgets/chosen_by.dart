import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_card.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Who chose a product, and what they say of it. It asks for nothing and takes no place in a shop that shows no people.
class ChosenBy extends StatefulWidget {
  const ChosenBy({super.key, required this.product});

  final int product;

  @override
  State<ChosenBy> createState() => _ChosenByState();
}

class _ChosenByState extends State<ChosenBy> {
  List<Identity> _people = const [];

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(ChosenBy old) {
    super.didUpdateWidget(old);
    if (old.product == widget.product) return;
    _people = const [];
    _ask();
  }

  Future<void> _ask() async {
    if (!IdentityShop.isOn) return;
    final product = widget.product;
    final people = await sl<IdentityShop>().whoChose(product);
    if (mounted && product == widget.product) setState(() => _people = people);
  }

  @override
  Widget build(BuildContext context) => _people.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LavkooHeading(getTranslated('chosen_by', context)!),
            for (final one in _people)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: IdentityCard(one, design: IdentityDesign.minimal),
              ),
          ]),
        );
}
