import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

/// The two springs of the garden as curves, from rest to rest. How long they take is the theme's:
/// [tight] over some .8 of an ordinary movement, [soft] over 1.1 of it.
class LavkooSpring extends Curve {
  const LavkooSpring._(this._stiffness, this._damping, this._rest);

  /// Tabs, handles, rows: there at once, with a breath of life in its arrival.
  static const LavkooSpring tight = LavkooSpring._(420, 36, .34);

  /// Sheets and whatever is heavy.
  static const LavkooSpring soft = LavkooSpring._(220, 28, .46);

  final double _stiffness;
  final double _damping;

  /// The seconds after which nothing is left of the way.
  final double _rest;

  @override
  double transformInternal(double t) {
    final spring = SpringSimulation(
      SpringDescription(mass: 1, stiffness: _stiffness, damping: _damping),
      0,
      1,
      0,
    );
    // What the spring still lacks at its end is spread over the way.
    return spring.x(t * _rest) + (1 - spring.x(_rest)) * t;
  }
}
