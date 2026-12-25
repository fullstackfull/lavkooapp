import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

import '../app_screen_harness.dart';

Experience experienceOf(
        [Map<String, dynamic> groups = const <String, dynamic>{}]) =>
    Experience.fromJson(<String, dynamic>{'engine': 'signature', ...groups});

LavkooLook lookOf(
        [Map<String, dynamic> groups = const <String, dynamic>{},
        Brightness brightness = Brightness.light]) =>
    LavkooLook(experienceOf(groups), brightness);

/// [child] on a page of an app that wears [look], or, where it is null, on a page whose theme says nothing of
/// one.
Widget wearing(
  LavkooLook? look,
  Widget child, {
  String language = 'en',
  double textScale = 1,
  bool isReduced = false,
}) =>
    MaterialApp(
      theme: look == null
          ? ThemeData()
          : signatureTheme(look, languageCode: language),
      locale: Locale(language),
      supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
      localizationsDelegates: appLocalizations,
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: isReduced,
          textScaler: TextScaler.linear(textScale),
        ),
        child: page!,
      ),
      home: Scaffold(body: child),
    );
