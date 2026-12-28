import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// Members of a page under each other, of which one that goes folds away, so that what stood below
/// comes up instead of jumping. On its way out it takes no touch.
class LavkooLeaving<T> extends StatefulWidget {
  const LavkooLeaving({
    super.key,
    required this.members,
    required this.idOf,
    required this.builder,
  });

  final List<T> members;
  final Object? Function(T member) idOf;

  /// Draws a member, which stands at [index] among those that are seen.
  final Widget Function(BuildContext context, T member, int index) builder;

  @override
  State<LavkooLeaving<T>> createState() => _LavkooLeavingState<T>();
}

class _LavkooLeavingState<T> extends State<LavkooLeaving<T>> {
  late List<T> _seen = widget.members;
  final Set<Object?> _leaving = {};

  @override
  void didUpdateWidget(LavkooLeaving<T> old) {
    super.didUpdateWidget(old);
    final here = widget.members.map(widget.idOf).toSet();
    _leaving.removeWhere(here.contains);
    if (LavkooMotion.of(context).distance == 0) {
      _leaving.clear();
      _seen = widget.members;
      return;
    }

    final seen = [...widget.members];
    Object? before;
    for (final (at, member) in _seen.indexed) {
      final id = widget.idOf(member);
      if (!here.contains(id)) {
        _leaving.add(id);
        final place = at == 0
            ? 0
            : seen.indexWhere((other) => widget.idOf(other) == before) + 1;
        seen.insert(place, member);
      }
      before = id;
    }
    _seen = seen;
  }

  void _isGone(Object? id) => setState(() {
        _leaving.remove(id);
        _seen = _seen.where((member) => widget.idOf(member) != id).toList();
      });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, member) in _seen.indexed)
            _Member(
              key: ValueKey(widget.idOf(member)),
              isLeaving: _leaving.contains(widget.idOf(member)),
              onGone: () => _isGone(widget.idOf(member)),
              child: widget.builder(context, member, index),
            ),
        ],
      );
}

class _Member extends StatefulWidget {
  const _Member({
    super.key,
    required this.isLeaving,
    required this.onGone,
    required this.child,
  });

  final bool isLeaving;
  final VoidCallback onGone;
  final Widget child;

  @override
  State<_Member> createState() => _MemberState();
}

class _MemberState extends State<_Member> with SingleTickerProviderStateMixin {
  late final AnimationController _there = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360), value: 1);

  @override
  void didUpdateWidget(_Member old) {
    super.didUpdateWidget(old);
    if (old.isLeaving == widget.isLeaving) return;
    if (widget.isLeaving) {
      _there.reverse().then((_) {
        if (mounted && widget.isLeaving) widget.onGone();
      });
    } else {
      _there.forward();
    }
  }

  @override
  void dispose() {
    _there.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: widget.isLeaving,
        child: AnimatedBuilder(
          animation: _there,
          child: widget.child,
          builder: (context, child) => ClipRect(
            clipBehavior: _there.isCompleted ? Clip.none : Clip.hardEdge,
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: Curves.easeInOutCubic.transform(_there.value),
              child: Opacity(
                opacity: Curves.easeIn.transform(_there.value),
                child: child,
              ),
            ),
          ),
        ),
      );
}
