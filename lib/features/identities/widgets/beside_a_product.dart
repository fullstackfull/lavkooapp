import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_film.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:url_launcher/url_launcher.dart';

/// The picture or film somebody put beside a product. A film is fetched when it comes into view; one on YouTube is watched there.
class BesideTheProduct extends StatelessWidget {
  const BesideTheProduct(this.beside, {super.key});

  final BesideAProduct beside;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return beside.kind == BesideKind.link
        ? LavkooButton(
            look: look,
            isQuiet: true,
            icon: const Icon(Icons.play_arrow_rounded, size: 22),
            label: getTranslated('watch_the_film', context)!,
            onTap: () => unawaited(launchUrl(beside.watchedAt,
                    mode: LaunchMode.externalApplication)
                .catchError((_) => false)),
          )
        : AspectRatio(
            aspectRatio: 4 / 5,
            child: LavkooWindow(
              outline: RoundOutline.all(16),
              child: beside.kind == BesideKind.film
                  ? ThemeFilm(
                      video: beside.address,
                      still: ColoredBox(color: look.garden.strongFill))
                  : CustomImageWidget(
                      image: beside.address,
                      fit: BoxFit.cover,
                      drawnWidth: 180),
            ),
          );
  }
}
