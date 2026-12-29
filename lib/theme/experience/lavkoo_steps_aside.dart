import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// A button that floats over a page and never lies on what the page says or sells. While the page moves it is out of the way, and when the page
/// rests it comes back only where nothing that is read or pressed is under it. The website's round buttons do the same.
class LavkooStepsAside extends StatefulWidget {
  const LavkooStepsAside({super.key, required this.page, required this.child});

  /// Speaks when the page under the button moves or grows.
  final Listenable page;
  final Widget child;

  @override
  State<LavkooStepsAside> createState() => _LavkooStepsAsideState();
}

class _LavkooStepsAsideState extends State<LavkooStepsAside> {
  static const Duration _rest = Duration(milliseconds: 220);

  /// Where it is looked under the button, along both of its sides: closer together than the lowest line of words is high.
  static const List<double> _places = [.04, .27, .5, .73, .96];

  Timer? _timer;
  bool _isAside = true;

  @override
  void initState() {
    super.initState();
    widget.page.addListener(_pageMoved);
    _lookWhenItRests();
    _lookAfterEachDrawing();
  }

  @override
  void didUpdateWidget(LavkooStepsAside old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) {
      old.page.removeListener(_pageMoved);
      widget.page.addListener(_pageMoved);
    }
  }

  @override
  void dispose() {
    widget.page.removeListener(_pageMoved);
    _timer?.cancel();
    super.dispose();
  }

  void _pageMoved() {
    if (!mounted) return;
    if (!_isAside) setState(() => _isAside = true);
    _lookWhenItRests();
  }

  void _lookWhenItRests() {
    _timer?.cancel();
    _timer = Timer(_rest, () {
      final bool isAside = _coversSomething();
      if (isAside != _isAside) setState(() => _isAside = isAside);
    });
  }

  /// What the page brings after it came to rest, such as a shelf's products, is looked at too. No drawing, no looking.
  void _lookAfterEachDrawing() =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!(_timer?.isActive ?? false)) _lookWhenItRests();
        _lookAfterEachDrawing();
      });

  bool _coversSomething() {
    final _RenderSeeThrough? button =
        context.findRenderObject() as _RenderSeeThrough?;
    if (button == null || !button.hasSize) return true;

    final Rect place = button.localToGlobal(Offset.zero) & button.size;
    final int view = View.of(context).viewId;
    button.isSeenThrough = true;
    try {
      return <Offset>[
        for (final double across in _places)
          for (final double down in _places)
            place.topLeft + Offset(place.width * across, place.height * down),
      ].any((Offset point) {
        final HitTestResult under = HitTestResult();
        WidgetsBinding.instance.hitTestInView(under, point, view);

        return under.path.any((one) => _isReadOrPressed(one.target));
      });
    } finally {
      button.isSeenThrough = false;
    }
  }

  bool _isReadOrPressed(HitTestTarget target) => switch (target) {
        RenderParagraph() => true,
        RenderSemanticsGestureHandler(:final onTap) => onTap != null,
        RenderSemanticsAnnotations(:final properties) =>
          properties.onTap != null,
        _ => false,
      };

  @override
  Widget build(BuildContext context) => _SeeThrough(
        child: IgnorePointer(
          ignoring: _isAside,
          child: ExcludeSemantics(
            excluding: _isAside,
            child: AnimatedOpacity(
              duration: LavkooMotion.of(context).duration * .5,
              opacity: _isAside ? 0 : 1,
              child: widget.child,
            ),
          ),
        ),
      );
}

class _SeeThrough extends SingleChildRenderObjectWidget {
  const _SeeThrough({required super.child});

  @override
  _RenderSeeThrough createRenderObject(BuildContext context) =>
      _RenderSeeThrough();
}

/// Lets a look for what lies under the button pass the button itself.
class _RenderSeeThrough extends RenderProxyBox {
  bool isSeenThrough = false;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !isSeenThrough && super.hitTest(result, position: position);
}
