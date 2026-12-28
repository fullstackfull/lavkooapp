import 'package:flutter/material.dart';

/// Where a page has the logo of the shop, for the opening to send its own there. Until that has arrived nothing is seen in the place.
class LogoPlace extends StatefulWidget {
  const LogoPlace({super.key, required this.onDark, required this.child});

  /// Whether the logo is the ivory one.
  final bool onDark;
  final Widget child;

  static final List<LogoPlaceState> _places = [];

  /// The place of the page that is shown, or null where it has none.
  static LogoPlaceState? get now => _places
      .where((place) =>
          place.where != null && TickerMode.valuesOf(place.context).enabled)
      .lastOrNull;

  @override
  State<LogoPlace> createState() => LogoPlaceState();
}

class LogoPlaceState extends State<LogoPlace> {
  bool _isHeld = false;

  /// On the whole screen, as it is laid out now.
  Rect? get where {
    if (!mounted) return null;
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
  }

  void hold() => setState(() => _isHeld = true);

  void release() {
    if (mounted && _isHeld) setState(() => _isHeld = false);
  }

  @override
  void initState() {
    super.initState();
    LogoPlace._places.add(this);
  }

  @override
  void dispose() {
    LogoPlace._places.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Opacity(opacity: _isHeld ? 0 : 1, child: widget.child);
}
