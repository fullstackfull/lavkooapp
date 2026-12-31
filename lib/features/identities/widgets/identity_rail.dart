import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/category_shelves.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_card.dart';

/// People beside each other in a row that is pushed aside, all as high as the highest.
class IdentityRail extends StatelessWidget {
  const IdentityRail(this.people, {super.key, this.design});

  final List<Identity> people;
  final IdentityDesign? design;

  @override
  Widget build(BuildContext context) {
    final page = MediaQuery.sizeOf(context).width;

    return ShelfRail(
      count: people.length,
      width: people
          .map((one) => (design ?? one.design).widthIn(page))
          .fold(0, (widest, width) => width > widest ? width : widest),
      item: (index) => IdentityCard(people[index], design: design),
    );
  }
}

/// People under each other: as many beside each other as was asked for, and one where the cards are lines.
class IdentityGrid extends StatelessWidget {
  const IdentityGrid(this.people,
      {super.key, this.columns = 2, this.isFirstLarge = false});

  final List<Identity> people;
  final int columns;

  /// Whether the first person stands across the whole width, before the others.
  final bool isFirstLarge;

  @override
  Widget build(BuildContext context) {
    if (isFirstLarge && people.length > 1) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        IdentityCard(people.first),
        const SizedBox(height: 16),
        IdentityGrid(people.sublist(1), columns: columns),
      ]);
    }
    final isRound =
        people.every((one) => one.design == IdentityDesign.circularStory);
    final beside = people.any((one) => one.design.isWide)
        ? 1
        : isRound
            ? 3
            : columns.clamp(1, 3);

    return Column(children: [
      for (var first = 0; first < people.length; first += beside) ...[
        if (first > 0) const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var at = first; at < first + beside; at++) ...[
              if (at > first) const SizedBox(width: 12),
              Expanded(
                child: at < people.length
                    ? IdentityCard(people[at])
                    : const SizedBox.shrink(),
              ),
            ],
          ]),
        ),
      ],
    ]);
  }
}
