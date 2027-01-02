import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/dashboard/screens/dashboard_screen.dart';
import 'package:syriapharmacy/features/dashboard/widgets/lavkoo_nav_bar.dart';
import 'package:syriapharmacy/features/home/screens/home_screens.dart';
import 'package:syriapharmacy/features/order_details/screens/order_details_screen.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart' as app;
import 'package:syriapharmacy/theme/controllers/experience_controller.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

import 'a_customer.dart';
import 'the_customers_walk.dart';

/// Whoever stands beside the phone while the look is looked at: takes a picture of the screen, stills the phone's movements, and writes down
/// what was measured.
abstract class AWitness {
  Future<void> photograph(ACustomer customer, String name);
  Future<void> still(ACustomer customer, {required bool isStill});
  void note(String name, Map<String, Object?> measured);
}

/// The look, page by page, in the whole app against the platform itself: the market that has said nothing of a look, the market that has, a
/// product and its picture's way to the basket, the tabs, light and dark, a look that changes around a page somebody is typing in, an order and
/// everything its page says, the time a frame takes with glass and without, and a phone that asks for stillness.
Future<void> lookAtTheLook(WidgetTester tester, AWitness witness) async {
  final ACustomer customer = ACustomer(tester);
  int place = 0;
  Future<void> seen(String what) =>
      witness.photograph(customer, '${'${++place}'.padLeft(2, '0')}-$what');

  await app.main();
  await customer.see(find.byType(DashBoardScreen));
  await customer.see(homePageOf('SA'));
  await customer.wait(3000);
  expect(_worn, Experience.signature,
      reason: 'a market whose server says nothing of a look wears the app\'s');
  await seen('home-of-a-market-without-a-look');

  await moveToTheEmirates(customer);
  await signIn(customer);
  await customer.hearItOut();
  await customer.see(homePageOf('AE'));
  await _comeToAProduct(customer);
  _homeScroll().jumpTo(0);
  await customer.wait(3000);
  await seen('home');
  await _scrollThrough(customer, _homeScroll, (step) => seen('home-$step'),
      most: 4);
  await _theEndOfThePageIsClearOfTheBar(customer);
  await seen('home-end');
  _homeScroll().jumpTo(0);
  await customer.wait(500);

  await _comeToAProduct(customer);
  await customer.tap(find.byType(ProductWidget));
  await customer.see(find.text(customer.words('add_to_cart')));
  await customer.wait(2500);
  await seen('product-from-its-card');
  await customer.goBack();

  await putInTheCart(customer, seen: seen);
  await customer.goBack();
  _homeScroll().jumpTo(0);
  await customer.see(homePageOf('AE'));

  for (final (String tab, IconData icon) in const [
    ('categories', Icons.grid_view_outlined),
    ('wishlist', Icons.favorite_border_rounded),
    ('cart', Icons.shopping_bag_outlined),
  ]) {
    await customer.tap(_inTheBar(icon));
    await customer.wait(2500);
    await seen('tab-$tab');
  }

  RouterHelper.getMoreRoute(action: RouteAction.push);
  await customer.see(find.byIcon(Icons.dark_mode_outlined));
  await customer.wait(1500);
  await seen('account');
  await customer.tap(find.byIcon(Icons.dark_mode_outlined));
  await customer.see(find.byIcon(Icons.light_mode_outlined));
  await customer.wait(1500);
  expect(_look.isDark, isTrue);
  await seen('account-dark');
  await customer.goBack();
  await customer.tap(_inTheBar(Icons.home_outlined));
  await customer.wait(2500);
  await seen('home-dark');
  RouterHelper.getProductDetailsRoute(
      action: RouteAction.push, productId: 2, slug: 'paracetamol-ae');
  // It is in the basket by now, so its bar leads there.
  await customer.see(find.text(customer.words('view_the_cart')));
  await customer.wait(2500);
  await seen('product-dark');
  await customer.goBack();
  RouterHelper.getMoreRoute(action: RouteAction.push);
  await customer.tap(find.byIcon(Icons.light_mode_outlined));
  await customer.see(find.byIcon(Icons.dark_mode_outlined));
  await customer.goBack();

  await _aLookChangesAroundWhatIsTyped(customer, seen);

  await checkOut(customer, by: null, seen: seen);
  await customer.see(find.text('275.00 AED'));
  await seen('order-placed');
  await customer.wait(2000);
  await seen('order-placed-settled');
  await customer.tap(find.text(customer.words('explore_more_items')));
  await customer.see(find.byType(DashBoardScreen));

  RouterHelper.getOrderDetailsScreenRoute(
      action: RouteAction.push, orderId: 100001);
  await customer.see(find.textContaining('#100001'));
  await customer.wait(3000);
  await seen('order');
  bool isTheSumTold = false;
  bool isTheWayToPayTold = false;
  await _scrollThrough(
      customer, () => _scrollOf(find.byType(OrderDetailsScreen)), (step) {
    isTheSumTold |= find.text('275.00 AED').hitTestable().evaluate().isNotEmpty;
    isTheWayToPayTold |= find
        .text(customer.words('payment_info'))
        .hitTestable()
        .evaluate()
        .isNotEmpty;
    return seen('order-$step');
  }, most: 6);
  expect(isTheSumTold, isTrue, reason: 'on the way down the order');
  expect(isTheWayToPayTold, isTrue, reason: 'on the way down the order');
  await customer.goBack();

  await _theTimeOfAFrame(customer, witness);

  await witness.still(customer, isStill: true);
  final LavkooMotion still = LavkooMotion.of(_context);
  expect(still.distance, 0);
  expect(still.sharedImages, isFalse);
  expect(still.continuous, isFalse);
  RouterHelper.getProductDetailsRoute(
      action: RouteAction.push, productId: 2, slug: 'paracetamol-ae');
  await customer.see(find.text(customer.words('add_to_cart')));
  await customer.wait(300);
  await seen('product-without-movement');
  await customer.goBack();
  await witness.still(customer, isStill: false);
}

BuildContext get _context => app.navigatorKey.currentContext!;
LavkooLook get _look => LavkooLook.of(_context);
ExperienceController get _looks => _context.read<ExperienceController>();
Experience get _worn => _looks.experience;

Finder _inTheBar(IconData icon) =>
    find.descendant(of: find.byType(LavkooNavBar), matching: find.byIcon(icon));

ScrollPosition _homeScroll() => _scrollOf(find.byType(HomePage));

/// The page itself, and not a rail or a field in it.
ScrollPosition _scrollOf(Finder page) => find
    .descendant(of: page, matching: find.byType(Scrollable))
    .evaluate()
    .map((element) =>
        ((element as StatefulElement).state as ScrollableState).position)
    .where((position) =>
        position.axis == Axis.vertical && position.hasContentDimensions)
    .reduce((longest, position) =>
        position.maxScrollExtent > longest.maxScrollExtent
            ? position
            : longest);

Future<void> _scrollThrough(ACustomer customer, ScrollPosition Function() page,
    Future<void> Function(int step) seen,
    {required int most}) async {
  for (int step = 1; step <= most; step++) {
    final ScrollPosition position = page();
    if (position.pixels >= position.maxScrollExtent - 1) return;
    position.animateTo(
        (position.pixels + position.viewportDimension * .7)
            .clamp(0, position.maxScrollExtent),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOut);
    await customer.wait(2200);
    await seen(step);
  }
}

/// Down the home page to its first product. How far that is depends on the picture a shop opens with, so a page may start without one.
Future<void> _comeToAProduct(ACustomer customer) async {
  final Stopwatch watch = Stopwatch()..start();
  while (find.byType(ProductWidget).evaluate().isEmpty &&
      watch.elapsed.inSeconds < 40) {
    final ScrollPosition page = _homeScroll();
    page.jumpTo((page.pixels + page.viewportDimension * .3)
        .clamp(0, page.maxScrollExtent));
    await customer.wait(500);
  }
  await customer.see(find.byType(ProductWidget), seconds: 1);
}

/// The bar floats over the page, so the page has to end above it, and the button that opens a conversation lies neither on it nor on a product.
Future<void> _theEndOfThePageIsClearOfTheBar(ACustomer customer) async {
  double end = -1;
  while (_homeScroll().maxScrollExtent != end) {
    end = _homeScroll().maxScrollExtent;
    _homeScroll().jumpTo(end);
    await customer.wait(1500);
  }
  final double bar = customer.tester.getRect(find.byType(LavkooNavBar)).top;
  for (final Element card
      in find.byType(ProductWidget).hitTestable().evaluate()) {
    expect(customer.tester.getRect(find.byWidget(card.widget)).bottom,
        lessThanOrEqualTo(bar));
  }
  // It steps aside where something is sold under it, so it may not be here at all.
  final Finder talk = find.byType(FloatingActionButton).hitTestable();
  if (talk.evaluate().isEmpty) return;

  final Rect button = customer.tester.getRect(talk);
  expect(button.bottom, lessThanOrEqualTo(bar));
  for (final Element card
      in find.byType(ProductWidget).hitTestable().evaluate()) {
    expect(customer.tester.getRect(find.byWidget(card.widget)).overlaps(button),
        isFalse);
  }
}

/// The look is given to the app here as its answer from the server is, at a moment nobody chose: in the middle of a word.
Future<void> _aLookChangesAroundWhatIsTyped(
    ACustomer customer, Future<void> Function(String) seen) async {
  final Experience published = _worn;
  RouterHelper.getSearchRoute(action: RouteAction.push);
  await customer.see(find.byType(TextField));
  await customer.wait(1500);
  await customer.write(find.byType(TextField), 'فيتامين');
  await seen('typing');
  _looks.take(_with(published, {
    'shape': {'radius_card': 6, 'radius_button': 8, 'radius_input': 6},
    'light': {'background': '#FBF5EA', 'surface_alt': '#F1E3CD'},
    'components': {'mobile_nav': 'docked'},
  }));
  await customer.wait(1500);
  expect(find.text('فيتامين'), findsWidgets);
  await seen('typing-as-the-look-changed');
  _looks.take(published);
  await customer.wait(800);
  expect(find.text('فيتامين'), findsWidgets);
  await customer.goBack();
}

Experience _with(Experience look, Map<String, Map<String, Object?>> groups) {
  final Map<String, dynamic> written =
      json.decode(json.encode(look.toJson())) as Map<String, dynamic>;
  groups.forEach((name, values) => (written[name] as Map).addAll(values));

  return Experience.fromJson(written);
}

/// The home page scrolled down and up again, with its glass and without.
Future<void> _theTimeOfAFrame(ACustomer customer, AWitness witness) async {
  final Experience published = _worn;
  for (final bool isGlass in [true, false, true, false]) {
    _looks.take(_with(published, {
      'glass': {'enabled': isGlass}
    }));
    _homeScroll().jumpTo(0);
    await customer.wait(1500);
    final List<FrameTiming> frames = <FrameTiming>[];
    SchedulerBinding.instance.addTimingsCallback(frames.addAll);
    for (final double to in [_homeScroll().maxScrollExtent, 0]) {
      _homeScroll().animateTo(to,
          duration: const Duration(seconds: 3), curve: Curves.easeInOut);
      await customer.wait(3200);
    }
    await customer.wait(1200);
    SchedulerBinding.instance.removeTimingsCallback(frames.addAll);
    witness.note(
        isGlass ? 'frames-with-glass' : 'frames-without-glass', _times(frames));
  }
  _looks.take(published);
  _homeScroll().jumpTo(0);
  await customer.wait(500);
}

Map<String, Object?> _times(List<FrameTiming> frames) {
  Map<String, double> of(Duration Function(FrameTiming) part) {
    final List<double> times = [
      for (final FrameTiming frame in frames) part(frame).inMicroseconds / 1000
    ]..sort();
    double at(double share) => times.isEmpty
        ? 0
        : times[(times.length * share).floor().clamp(0, times.length - 1)];

    return {'median': at(.5), 'p90': at(.9), 'p99': at(.99)};
  }

  return {
    'frames': frames.length,
    'build_ms': of((frame) => frame.buildDuration),
    'raster_ms': of((frame) => frame.rasterDuration),
  };
}
