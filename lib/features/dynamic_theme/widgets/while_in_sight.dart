import 'package:flutter/material.dart';

/// Lets what goes on by itself go on only while it is on the screen.
///
/// Out of sight its tickers stand still, as they do on a page behind another one. It is for loops
/// only: what has yet to come into place must not wait in here, or it could stay unseen.
class WhileInSight extends StatefulWidget {
  const WhileInSight({super.key, required this.builder});

  final WidgetBuilder builder;

  /// Whether any of what [context] draws is on the screen, on a page that is being looked at.
  static bool of(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final top = box.localToGlobal(Offset.zero).dy;

    return top < MediaQuery.sizeOf(context).height &&
        top + box.size.height > 0 &&
        TickerMode.valuesOf(context).enabled;
  }

  @override
  State<WhileInSight> createState() => _WhileInSightState();
}

class _WhileInSightState extends State<WhileInSight> {
  ScrollPosition? _page;
  bool _isInSight = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final page = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (page != _page) {
      _page?.removeListener(_look);
      _page = page?..addListener(_look);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  void _look() {
    if (!mounted) return;
    final isInSight = WhileInSight.of(context);
    if (isInSight != _isInSight) setState(() => _isInSight = isInSight);
  }

  @override
  void dispose() {
    _page?.removeListener(_look);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TickerMode(
        enabled: _isInSight,
        child: Builder(builder: widget.builder),
      );
}
