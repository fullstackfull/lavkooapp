import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_tabs.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';

/// Where a reader is on a page of parts: which parts wrote a name above themselves, and which of them is being read.
class PageReading extends ChangeNotifier {
  PageReading(this.page) {
    page.addListener(_follow);
  }

  final ScrollController page;

  final Map<String, GlobalKey> _places = {};
  List<String> _names = const [];
  List<double> _starts = const [];
  int _open = 0;
  bool _isLed = false;
  bool _isOver = false;

  /// How far under the names a part may still begin when it is the one that is read.
  static const double _isRead = 120;

  List<String> get names => _names;
  int get open => _open;

  /// The key the part [uuid] is found by.
  GlobalKey placeOf(String uuid) => _places.putIfAbsent(uuid, GlobalKey.new);

  /// Looks which parts have something to show and what they are called: some fill only once the shop has answered them.
  void count() {
    if (_isOver) return;

    final named = [
      for (final place in _places.values)
        if (_nameAt(place) case final name?) (name, _startOf(place)),
    ]..sort((one, other) => one.$2.compareTo(other.$2));
    final names = [for (final (name, _) in named) name];
    _starts = [for (final (_, start) in named) start];

    if (!listEquals(names, _names)) {
      _names = names;
      _open = math.max(0, math.min(_open, names.length - 1));
      notifyListeners();
    }
    _follow();
  }

  /// Brings the part [index] under the header.
  Future<void> leadTo(int index, LavkooMotion motion) async {
    if (!page.hasClients) return;

    LavkooTouch.selection();
    _isLed = true;
    _turnTo(index);
    final to = math.min(_starts[index], page.position.maxScrollExtent);
    if (motion.moves(MotionFeature.page)) {
      await page.animateTo(to,
          duration: motion.time(MotionFeature.page, 1.6), curve: motion.curve);
    } else {
      page.jumpTo(to);
    }
    _isLed = false;
  }

  void _follow() {
    if (_isLed || _starts.isEmpty || !page.hasClients) return;

    final at = page.position;
    _turnTo(at.extentAfter < 1
        ? _starts.length - 1
        : math.max(0,
            _starts.lastIndexWhere((start) => start <= at.pixels + _isRead)));
  }

  void _turnTo(int index) {
    if (index == _open) return;
    _open = index;
    notifyListeners();
  }

  static double _startOf(GlobalKey place) {
    final box = place.currentContext!.findRenderObject()!;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
  }

  /// What the part at [place] wrote above itself, or null where it wrote nothing or has nothing to show.
  static String? _nameAt(GlobalKey place) {
    final part = place.currentContext;
    final box = part?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.height < 1) return null;

    ThemeSectionShell? shell;
    void look(Element within) {
      if (shell != null) return;
      if (within.widget case final ThemeSectionShell found) {
        shell = found;
      } else {
        within.visitChildElements(look);
      }
    }

    part!.visitChildElements(look);
    return shell?.written;
  }

  @override
  void dispose() {
    _isOver = true;
    page.removeListener(_follow);
    super.dispose();
  }
}

/// The names of the parts of a page under its header, with light on the one that is being read. Each leads to its part.
class PageChapters extends StatelessWidget {
  const PageChapters({super.key, required this.reading});

  final PageReading reading;

  /// Fewer than these are seen at a glance, and need no names of their own.
  static const int least = 3;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: reading,
        builder: (context, _) => reading.names.length < least
            ? const SliverToBoxAdapter(child: SizedBox.shrink())
            : LavkooPinned(
                height: 56,
                child: LavkooTabs(
                  labels: reading.names,
                  index: reading.open,
                  onSelect: (index) =>
                      reading.leadTo(index, LavkooMotion.of(context)),
                ),
              ),
      );
}
