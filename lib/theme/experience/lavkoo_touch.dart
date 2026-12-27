import 'package:flutter/services.dart';

/// What the hand feels. The same thing always feels the same, wherever in the app it happens.
///
/// Only an answer to the customer's own act is felt, and never while a page is being scrolled.
abstract final class LavkooTouch {
  /// One of several was chosen: a tab, a shade, a quantity.
  static void selection() => HapticFeedback.selectionClick();

  /// Something arrived where it was sent: a product in the bag, a heart that is full.
  static void light() => HapticFeedback.lightImpact();

  /// The shop said yes to something that matters: an order, a coupon.
  static void success() => HapticFeedback.successNotification();

  /// The shop, or a field, said no.
  static void error() => HapticFeedback.errorNotification();
}
