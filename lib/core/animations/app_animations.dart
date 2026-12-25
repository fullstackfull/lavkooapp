import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_reveal.dart';

/// How the parts of a page come in: all in the one way the look asks for, or not at all where the look,
/// the shopper or the phone asks for stillness.
extension AppAnimateExtension on Widget {
  /// [animate] for a part of a page that had an entrance of its own. It is simply there: its page has
  /// already come in, and no part of it may move more than the phone allows.
  Animate animateEntrance() => animate(autoPlay: false, value: 1);

  /// A page comes in with its route.
  Widget animateScreenEntrance() => this;

  Widget animateSectionEntrance({int index = 0}) => LavkooReveal(child: this);

  Widget animateCardEntrance() => LavkooReveal(child: this);

  Widget animateListEntrance(int index) =>
      LavkooReveal(index: index, child: this);

  Widget animateHorizontalListEntrance(int index) =>
      LavkooReveal(index: index, axis: Axis.horizontal, child: this);

  Widget animateEmptyState() => LavkooReveal(child: this);
}
