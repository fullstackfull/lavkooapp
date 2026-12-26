import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

/// The theme a page wears before the shop has said anything of its look.
ThemeData theAppsTheme([Brightness brightness = Brightness.light]) =>
    signatureTheme(LavkooLook(Experience.signature, brightness),
        languageCode: 'en');
