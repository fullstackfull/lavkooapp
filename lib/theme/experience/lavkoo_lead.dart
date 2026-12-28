import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// Tells the first part of a page that it leads it: the page's header lies over the part until the
/// page is scrolled, so the part draws its picture up to the edge of the screen, [behind] higher
/// than its own place, and [before] on it.
class LavkooLead extends InheritedWidget {
  const LavkooLead({
    super.key,
    required this.behind,
    required this.covered,
    required this.look,
    this.before,
    this.foot = 0,
    required super.child,
  });

  /// How high the header is that lies over the part.
  final double behind;

  /// How far down the header and [before] lie on the picture, about. What a picture shows begins
  /// below it.
  final double covered;

  /// The look of the part's picture, which the header and [before] wear on it.
  final LavkooLook look;

  /// What the page shows between its header and the part, such as an announcement.
  final Widget? before;

  /// How much of the foot of the part something else stands on. Its words end above that.
  final double foot;

  static LavkooLead? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LavkooLead>();

  @override
  bool updateShouldNotify(LavkooLead old) =>
      old.behind != behind ||
      old.covered != covered ||
      old.look != look ||
      old.before != before ||
      old.foot != foot;
}

/// A picture that leads a page, and the words on it: the picture reaches from the edge of the screen,
/// behind the header, to the foot of the words.
class LavkooLeadingPicture extends StatelessWidget {
  const LavkooLeadingPicture({
    super.key,
    required this.lead,
    required this.picture,
    required this.child,
  });

  final LavkooLead lead;
  final Widget picture;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -lead.behind,
            left: 0,
            right: 0,
            bottom: 0,
            child: picture,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [if (lead.before case final before?) before, child],
          ),
        ],
      );
}
