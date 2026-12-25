import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// Everything a customer can do in the app, read from its source.
///
/// Only what can be reached counts: a button whose widget nobody builds any more is a button that is gone, however much of its code is left.
/// Each finding belongs to a feature folder of `lib/features`, or to `shared` for the rest, and to one of [kinds].
class WhatTheAppCanDo {
  WhatTheAppCanDo._(this.byFeature, this.screens, this._written);

  static const Map<String, String> kinds = {
    'opens': 'the pages it leads to',
    'does': 'the calls its buttons, fields and pages make to a controller',
    'windows': 'the dialogs and sheets it opens',
    'asks': 'the settings of the shop that decide what it shows',
    'says': 'the texts it shows',
    'writes': 'the fields that are typed in',
    'uses': 'what it asks of the phone',
    'calls': 'the addresses of the server',
  };

  final Map<String, Map<String, Set<String>>> byFeature;

  /// Every page with an address of its own: the class, and how many places on it, and in the widgets of its file, can be pressed.
  final Map<String, String> screens;

  /// Every word and every text of what draws, by feature. A controller that offers something and a model that carries it are no button.
  final Map<String, Set<String>> _written;

  static final RegExp _drawsNothing =
      RegExp(r'(^|/)(controllers|domain|models|data)/|route_healper\.dart$');

  /// Whether [feature] itself still has it, whatever the thing it is asked of is called there now.
  bool has(String feature, String kind, String what) =>
      (byFeature[feature]?[kind]?.contains(what) ?? false) ||
      (_written[feature]?.contains(kind == 'says' ? "'$what'" : what) ?? false);

  /// The features that have it, when it is no longer where it was.
  List<String> elsewhere(String kind, String what) => [
        for (final feature in {...byFeature.keys, ..._written.keys})
          if (has(feature, kind, what)) feature,
      ]..sort();

  factory WhatTheAppCanDo.of(Directory lib) {
    final List<_Declared> declared = [
      for (final file in lib.listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart'))
          for (final one in parseString(
                  content: file.readAsStringSync(), throwIfDiagnostics: false)
              .unit
              .declarations)
            _Declared(one, file.path.substring(lib.path.length + 1)),
    ];
    final Map<String, List<_Declared>> named = {};
    for (final one in declared) {
      for (final name in one.names) {
        (named[name] ??= []).add(one);
      }
    }
    final Set<_Declared> reached = {};
    final List<_Declared> next = [...?named['main'], ...?named['RouterHelper']];
    while (next.isNotEmpty) {
      final one = next.removeLast();
      if (reached.add(one)) {
        next.addAll([for (final word in one.words) ...?named[word]]);
      }
    }
    final Map<String, Map<String, Set<String>>> byFeature = {};
    final Map<String, String> screens = {};
    final Map<String, Set<String>> written = {};
    for (final one in reached) {
      final features = RegExp('^features/([^/]+)/').firstMatch(one.path);
      final feature = features?.group(1) ?? 'shared';
      if (!_drawsNothing.hasMatch(one.path)) {
        final words = written[feature] ??= {};
        words.addAll(one.words);
        one.node.accept(_Words((text) => words.add("'$text'")));
      }
      final reading = _Reading();
      one.node.accept(reading);
      for (final MapEntry(key: kind, value: found) in reading.found.entries) {
        ((byFeature[feature] ??= {})[kind] ??= {}).addAll(found);
      }
      final node = one.node;
      if (node is ClassDeclaration &&
          one.path.contains('screen') &&
          one.names.first.contains('Screen') &&
          !one.names.first.startsWith('_') &&
          !one.names.first.endsWith('State')) {
        screens[one.names.first] = one.path;
      }
    }
    return WhatTheAppCanDo._(byFeature, screens, written);
  }

  Map<String, Object> toJson() => {
        'features': {
          for (final feature in byFeature.keys.toList()..sort())
            feature: {
              for (final kind in kinds.keys)
                if (byFeature[feature]![kind] case final found?)
                  kind: found.toList()..sort(),
            },
        },
        'screens': {
          for (final screen in screens.keys.toList()..sort())
            screen: screens[screen],
        },
      };
}

class _Declared {
  _Declared(this.node, this.path);

  final CompilationUnitMember node;
  final String path;

  /// The names other code reaches it by. An extension is reached by its members, whose names say nothing of it.
  late final List<String> names = switch (node) {
    TopLevelVariableDeclaration(:final variables) => [
        for (final one in variables.variables) one.name.lexeme
      ],
    ExtensionDeclaration() => [
        for (final word in _tokens())
          if (_isWord(word)) word.lexeme
      ],
    _ => [
        (node.childEntities.whereType<Token>().where(_isWord).firstOrNull ??
                _tokens().firstWhere(_isWord))
            .lexeme
      ],
  };

  late final Set<String> words = {
    for (final word in _tokens())
      if (_isWord(word)) word.lexeme
  };

  static bool _isWord(Token token) => token.type == TokenType.IDENTIFIER;

  Iterable<Token> _tokens() sync* {
    Token token = node.firstTokenAfterCommentAndMetadata;
    while (true) {
      yield token;
      if (token == node.endToken) return;
      token = token.next!;
    }
  }
}

class _Reading extends RecursiveAstVisitor<void> {
  final Map<String, Set<String>> found = {};

  void _find(String kind, String what) => (found[kind] ??= {}).add(what);

  static final RegExp _controller =
      RegExp(r'(controller|provider)\s*[?!)]*$', caseSensitive: false);
  static final RegExp _asked =
      RegExp(r'(Provider\s*\.of<|\.read<|\.watch<)\w*(Controller|Provider)>');
  static const Set<String> _ofThePhone = {
    'launchUrl', 'launchUrlString', 'share', 'shareXFiles', 'setData', //
    'pickImage', 'pickMultiImage', 'pickVideo', 'pickFiles', 'pickMedia',
    'pickMultipleMedia', 'getCurrentPosition', 'requestPermission', 'open',
  };
  static const Set<String> _ofFlutter = {
    'dispose', 'addListener', 'removeListener', 'animateTo', 'jumpTo', //
    'forward', 'reverse', 'repeat', 'stop', 'reset', 'animateToPage',
    'toString',
    'jumpToPage', 'nextPage', 'previousPage', 'clear', 'notifyListeners', 'of',
  };
  static final RegExp _window = RegExp(
      r'^show(\w*Dialog|ModalBottomSheet|\w*BottomSheet|\w*Sheet|DatePicker|DateRangePicker|TimePicker|Menu)$');

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    final target = node.realTarget?.toSource();
    if (target == 'RouterHelper') _find('opens', name);
    if (name == 'getTranslated') {
      final first = node.argumentList.arguments.firstOrNull;
      first?.accept(_Words((word) => _find('says', word)));
    }
    if (_ofThePhone.contains(name) && target != 'Provider') {
      _find('uses', name);
    }
    if (target != null &&
        !_ofFlutter.contains(name) &&
        (_controller.hasMatch(target) || _asked.hasMatch(target))) {
      _find('does', name);
    }
    if (_window.hasMatch(name)) {
      final shown = _Built();
      node.argumentList.accept(shown);
      _find('windows', shown.first ?? name);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    if (node.initializer?.toSource().startsWith('TextEditingController(') ??
        false) {
      _find('writes', node.name.lexeme.replaceFirst('_', ''));
    }
    super.visitVariableDeclaration(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _property(node.prefix.name, node.identifier.name);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    _property(node.realTarget.toSource(), node.propertyName.name);
    super.visitPropertyAccess(node);
  }

  void _property(String target, String name) {
    if (RegExp(r'configModel[?!]?$').hasMatch(target)) _find('asks', name);
    if (target == 'AppConstants' &&
        RegExp(r'(uri|url|api)$', caseSensitive: false).hasMatch(name)) {
      _find('calls', name);
    }
  }
}

/// Every text written out in an expression, both sides of a choice included.
class _Words extends RecursiveAstVisitor<void> {
  _Words(this.found);

  final void Function(String word) found;

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) => found(node.value);
}

/// The first widget of the app itself that an expression builds. Without its types a constructor looks like a function with a capital.
class _Built extends RecursiveAstVisitor<void> {
  String? first;

  static const Set<String> _ofFlutter = {
    'Text', 'Container', 'Column', 'Row', 'Padding', 'SizedBox', 'Dialog', //
    'AlertDialog', 'Center', 'Material', 'EdgeInsets', 'Color', 'Expanded',
    'RoundedRectangleBorder', 'BorderRadius', 'Radius', 'Offset', 'Navigator',
    'Consumer', 'Builder', 'StatefulBuilder', 'SafeArea', 'Provider',
    'BoxDecoration',
    'AnimatedBuilder', 'SlideTransition', 'FadeTransition', 'ScaleTransition',
    'Tween', 'CurvedAnimation', 'Duration', 'DateTime', 'Opacity', 'Transform',
    'BoxConstraints', 'MediaQuery', 'Theme', 'ClipRRect', 'Align', 'PopScope',
    'WillPopScope', 'GestureDetector', 'InkWell', 'SingleChildScrollView',
  };

  void _seen(String name) {
    if (RegExp('^_?[A-Z]').hasMatch(name) && !_ofFlutter.contains(name)) {
      first ??= name;
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.realTarget == null) _seen(node.methodName.name);
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _seen(node.constructorName.type.toSource());
    super.visitInstanceCreationExpression(node);
  }
}
