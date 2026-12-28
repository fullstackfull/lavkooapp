import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';

/// A page on which it is evening, by day as well: its ground and its words are those of the night, the phone's clock over it is light, and
/// the strip under the phone's own bar goes along.
class LavkooNightPage extends StatelessWidget {
  const LavkooNightPage({super.key, required this.child, this.foot});

  final Widget child;

  /// The colour the page ends in at the foot of the screen. The ground's own where nothing is said.
  final Color? foot;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light
            .copyWith(statusBarColor: Colors.transparent),
        child: LavkooNight(
          child: Builder(
            builder: (context) => LavkooToTheEdge(
              color: foot ?? LavkooLook.of(context).garden.ground.last,
              child: child,
            ),
          ),
        ),
      );
}
