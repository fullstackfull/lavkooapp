import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

import 'this_app.dart';

/// Everything a person sees as one whole, read from the source of the app: its pages, its sheets and dialogs, what
/// frames them, and the sections a merchant composes a page of. The rows of `docs/design-register` say of each how far
/// its new design is; this file says what there is, so that nothing can be forgotten.
///
/// The same file stands in the shopping app and in the management app. What differs is in `this_app.dart`.
class DesignRegister {
  DesignRegister._(this.root, this.screens, this.unnamed, this.outside,
      this.shared, this.leftOver);

  static const String folder = 'docs/design-register';

  /// Still as it was, composed anew, or nothing to compose (which the row explains).
  static const String waits = 'waits';
  static const String composed = 'composed';
  static const String apart = 'apart';

  final Directory root;

  /// What the code holds now, by key, in the order of the keys.
  final Map<String, Screen> screens;

  /// The methods that open something this cannot name, as `lib/…/file.dart#method`.
  final Set<String> unnamed;

  /// The widgets of the features a person can come to and that no row holds. There should be none.
  final List<String> outside;

  /// The shared parts that wear the old look themselves, with the marks and the number of screens that show each.
  final Map<String, ({Map<String, int> marks, int screens})> shared;

  /// The public widgets that nothing shows, neither the app nor a screen that has a row.
  final List<String> leftOver;

  factory DesignRegister.of(Directory root) {
    final reader = _Reader(_Source.of(root));
    final screens = reader.read();
    return DesignRegister._(root, screens, reader.unnamed,
        reader.outside..sort(), reader.shared, reader.leftOver..sort());
  }

  Directory get _folder => Directory('${root.path}/$folder');

  /// The rows as they are written down, by key.
  Map<String, Map<String, dynamic>> rows() => {
        if (_folder.existsSync())
          for (final file in _folder.listSync().whereType<File>())
            if (file.path.endsWith('.json'))
              for (final MapEntry(:key, :value) in (json
                      .decode(file.readAsStringSync()) as Map<String, dynamic>)
                  .entries)
                key: value as Map<String, dynamic>,
      };

  /// The row of a screen: what the code says of it now, and what a person wrote in the row before.
  Map<String, dynamic> rowOf(Screen screen, Map<String, dynamic>? before) => {
        ...screen.facts,
        'state': before?['state'] ?? waits,
        for (final written in [composed, 'keeps', 'why'])
          if (before?[written] != null) written: before![written],
      };

  /// What is wrong with a row that says its screen was composed anew or needs no composing; null when all is well.
  String? wrongWith(String key, Map<String, dynamic> row) {
    bool isSaid(String word) => (row[word] as String? ?? '').length >= 20;
    final marks = screens[key]?.marks ?? const {};
    return switch (row['state']) {
      composed when !isSaid(composed) =>
        'nobody says in a sentence what was composed there',
      composed when marks.isNotEmpty && !isSaid('keeps') =>
        'it still wears the old look: ${marks.entries.map((one) => '${one.key} ${one.value}').join(', ')}',
      apart when !isSaid('why') =>
        'nobody says in a sentence why there is nothing to compose',
      waits || composed || apart => null,
      final other => 'no state is called "$other"',
    };
  }

  /// Which of the things the code says of a screen its row says otherwise.
  List<String> outOfDate(String key, Map<String, dynamic> row) => [
        if (screens[key]?.facts case final facts?)
          for (final word in {
            ...facts.keys,
            ...row.keys.toSet().difference(const {
              'state', composed, 'keeps', 'why', //
            }),
          })
            if (json.encode(row[word]) != json.encode(facts[word])) word,
      ];

  void write(Map<String, Map<String, dynamic>> rows) {
    final Map<String, Map<String, dynamic>> families = {};
    for (final key in rows.keys.toList()..sort()) {
      (families[rows[key]!['family'] as String] ??= {})[key] = rows[key];
    }
    _folder.createSync(recursive: true);
    for (final file in _folder.listSync().whereType<File>()) {
      if (file.path.endsWith('.json')) file.deleteSync();
    }
    for (final MapEntry(key: family, value: held) in families.entries) {
      File('${_folder.path}/$family.json').writeAsStringSync(
          '${const JsonEncoder.withIndent('  ').convert(held)}\n');
    }
  }
}

/// One thing a person sees as a whole.
class Screen {
  Screen._({
    required this.key,
    required this.family,
    required this.kind,
    required this.isOpened,
    required this.lines,
    required this.places,
    required this.marks,
    required this.ios,
    required this.holds,
    required this.from,
  });

  /// `lib/…/file.dart#ClassName`, or the method that opens it where the call builds a tree without a class of its own,
  /// or the name of a section.
  final String key;
  final String family;

  /// page, sheet, dialog, frame or section.
  final String kind;

  /// Whether anything that can be reached from `main` opens it.
  final bool isOpened;

  /// The lines of code of its own widgets.
  final int lines;

  /// The marks of the old look with the place of each, as `lib/…/file.dart:12 Images.cross`.
  final Map<String, List<String>> places;
  final Map<String, int> marks;

  /// Where its code goes one way on an iPhone and another on Android.
  final List<String> ios;
  final Map<String, Object> holds;

  /// From where a person gets there.
  final List<String> from;

  String get name => key.substring(key.indexOf('#') + 1);

  Map<String, dynamic> get facts => {
        'family': family,
        'kind': kind,
        if (!isOpened) 'opened': false,
        'holds': holds,
        if (ios.isNotEmpty) 'ios': ios,
        'old look': marks,
      };
}

/// A class or a function of the app.
class _Piece {
  _Piece(this.node, this.file);

  final CompilationUnitMember node;
  final _File file;

  /// The names other code reaches it by. An extension is reached by its members, whose names say nothing of it.
  late final List<String> names = switch (node) {
    TopLevelVariableDeclaration(:final variables) => [
        for (final one in variables.variables) one.name.lexeme
      ],
    ExtensionDeclaration() => [
        for (final word in _tokensOf(node))
          if (word.isWord) word.lexeme
      ],
    _ => [
        (node.childEntities
                    .whereType<Token>()
                    .where((token) => token.isWord)
                    .firstOrNull ??
                _tokensOf(node).firstWhere((token) => token.isWord))
            .lexeme
      ],
  };

  String get name => names.first;

  /// Every word that stands in it.
  late final Set<String> words = {
    for (final token in _tokensOf(node))
      if (token.isWord) token.lexeme
  };

  late final String? parent = switch (node) {
    ClassDeclaration(:final extendsClause) =>
      extendsClause?.superclass.name.lexeme,
    _ => null,
  };

  /// The methods, getters and fields of a class by name.
  late final Map<String, List<AstNode>> members = () {
    final Map<String, List<AstNode>> found = {};
    node.accept(
        _Members((name, member) => (found[name] ??= <AstNode>[]).add(member)));
    return found;
  }();
}

extension on Token {
  bool get isWord => type == TokenType.IDENTIFIER;
}

Iterable<Token> _tokensOf(AstNode node) sync* {
  Token token = node is AnnotatedNode
      ? node.firstTokenAfterCommentAndMetadata
      : node.beginToken;
  while (true) {
    yield token;
    if (token == node.endToken) return;
    token = token.next!;
  }
}

class _Members extends RecursiveAstVisitor<void> {
  _Members(this.found);

  final void Function(String name, AstNode node) found;

  @override
  void visitMethodDeclaration(MethodDeclaration node) =>
      found(node.name.lexeme, node);

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    for (final one in node.fields.variables) {
      found(one.name.lexeme, node);
    }
  }
}

class _File {
  _File(this.path, this.unit, this.lines);

  /// From the root of the repository, `lib/…`.
  final String path;
  final CompilationUnit unit;
  final LineInfo lines;

  /// The ends of the paths this file imports, enough to tell two classes of one name apart.
  late final Set<String> imports = {
    for (final one in unit.directives.whereType<UriBasedDirective>())
      if (one.uri.stringValue case final uri?) uri.split('/').last,
  };

  int lineOf(int offset) => lines.getLocation(offset).lineNumber;

  /// The folder of `lib/features` it lies in, or `shared`.
  late final String family =
      RegExp('^lib/features/([^/]+)/').firstMatch(path)?.group(1) ?? 'shared';

  late final bool isKit = ThisApp.kit.hasMatch(path);
}

class _Source {
  _Source(this.pieces) {
    for (final piece in pieces) {
      for (final name in piece.names) {
        (_named[name] ??= []).add(piece);
      }
    }
  }

  factory _Source.of(Directory root) => _Source([
        for (final file in Directory('${root.path}/lib')
            .listSync(recursive: true)
            .whereType<File>())
          if (file.path.endsWith('.dart')) ..._piecesOf(root, file),
      ]..sort((a, b) => a.file.path.compareTo(b.file.path)));

  final List<_Piece> pieces;
  final Map<String, List<_Piece>> _named = {};

  static List<_Piece> _piecesOf(Directory root, File file) {
    final parsed = parseString(
        content: file.readAsStringSync(), throwIfDiagnostics: false);
    final read = _File(file.path.substring(root.path.length + 1), parsed.unit,
        parsed.lineInfo);
    return [for (final node in parsed.unit.declarations) _Piece(node, read)];
  }

  /// What [name] means in [file]: what stands there itself, then what it imports, then whatever has the name.
  List<_Piece> named(String name, _File file) {
    final all = _named[name] ?? const <_Piece>[];
    if (all.length < 2 && !name.startsWith('_')) return all;
    final here = [
      for (final one in all)
        if (one.file == file) one
    ];
    if (here.isNotEmpty) return here;
    if (name.startsWith('_')) return const [];
    final imported = [
      for (final one in all)
        if (file.imports.contains(one.file.path.split('/').last)) one
    ];
    return imported.isEmpty ? all : imported;
  }

  late final Set<_Piece> widgets = () {
    final Set<_Piece> found = {};
    bool isWidget(_Piece piece, [int depth = 0]) {
      final parent = piece.parent;
      if (parent == null || depth > 6) return false;
      if (const {
        'StatelessWidget', 'StatefulWidget', 'InheritedWidget', //
        'PreferredSizeWidget', 'AnimatedWidget',
        'SingleChildRenderObjectWidget',
        'ImplicitlyAnimatedWidget', 'LeafRenderObjectWidget',
      }.contains(parent)) {
        return true;
      }
      return named(parent, piece.file).any((one) => isWidget(one, depth + 1));
    }

    for (final piece in pieces) {
      if (isWidget(piece)) found.add(piece);
    }
    return found;
  }();

  /// The widget a state belongs to: the one that makes it.
  late final Map<_Piece, _Piece> widgetOfState = {
    for (final widget in widgets)
      if (widget.members['createState'] case final made?)
        for (final word in made.expand(_tokensOf))
          if (word.isWord && word.lexeme != widget.name)
            for (final state in named(word.lexeme, widget.file))
              if (state.parent != null && !widgets.contains(state))
                state: widget,
  };

  /// The class a person would name: a state is its widget.
  String nameOf(_Piece piece) => (widgetOfState[piece] ?? piece).name;
}

/// A stretch of a file: a class, a method, or what a call builds.
class _Part {
  _Part(this.piece, this.node);

  final _Piece piece;
  final AstNode node;

  bool holds(_Part other) =>
      other.piece.file == piece.file &&
      other.node.offset >= node.offset &&
      other.node.end <= node.end;
}

/// A row while it is being read.
class _Found {
  _Found(this.key, this.kind, this.family, this.starts, {this.section});

  final String key;
  String kind;
  final String family;
  final List<_Part> starts;

  /// The kind of section it draws, where one class draws several.
  final String? section;

  /// The calls that open it, each with the piece it stands in.
  final List<_Piece> openedIn = [];
  final Set<String> routes = {};
  final List<_Part> own = [];
  final List<Token> tokens = [];

  /// Read once all of its parts are known.
  late final Set<_Piece> pieces = {for (final part in own) part.piece};

  bool shows(_Piece widget, _Source source) =>
      words.contains(widget.name) &&
      pieces.any((piece) =>
          piece.words.contains(widget.name) &&
          source.named(widget.name, piece.file).contains(widget));

  late final Set<String> words = {
    for (final token in tokens)
      if (token.isWord) token.lexeme
  };
}

class _Reader {
  _Reader(this.source);

  final _Source source;
  final Map<String, _Found> found = {};

  /// The methods that open something the code around the call does not name.
  final Set<String> unnamed = {};

  /// What Flutter opens a page, a sheet or a dialog with.
  static const Map<String, String> _ofFlutter = {
    'showModalBottomSheet': 'sheet',
    'showBottomSheet': 'sheet',
    'showCupertinoModalPopup': 'sheet',
    'showCupertinoSheet': 'sheet',
    'ModalBottomSheetRoute': 'sheet',
    'CupertinoModalPopupRoute': 'sheet',
    'showDialog': 'dialog',
    'showAdaptiveDialog': 'dialog',
    'showCupertinoDialog': 'dialog',
    'showGeneralDialog': 'dialog',
    'DialogRoute': 'dialog',
    'RawDialogRoute': 'dialog',
    'CupertinoDialogRoute': 'dialog',
    'MaterialPageRoute': 'page',
    'CupertinoPageRoute': 'page',
    'PageRouteBuilder': 'page',
    ..._ofThePhone,
  };

  /// Drawn by Flutter itself; the row is the call.
  static const Map<String, String> _ofThePhone = {
    'showMenu': 'sheet',
    'showDatePicker': 'dialog',
    'showDateRangePicker': 'dialog',
    'showTimePicker': 'dialog',
    'showAboutDialog': 'dialog',
    'showLicensePage': 'page',
    'showSearch': 'page',
  };

  /// What the app opens something with, by name: what Flutter has for it, a route class made from one of those, and the
  /// functions of the app that show what they are given.
  late final Map<String, _Shows> shows = () {
    final kinds = {..._ofFlutter, ...ThisApp.shows};
    final Map<String, _Shows> found = {
      for (final MapEntry(:key, :value) in kinds.entries) key: _Shows(value),
    };
    String? kindOf(_Piece piece, [int depth = 0]) {
      final parent = piece.parent;
      if (parent == null || depth > 6) return null;
      return kinds[parent] ??
          const {'PageRoute': 'page', 'PopupRoute': 'dialog'}[parent] ??
          source
              .named(parent, piece.file)
              .map((one) => kindOf(one, depth + 1))
              .nonNulls
              .firstOrNull;
    }

    for (final piece in source.pieces) {
      if (kindOf(piece) case final kind?) {
        found[piece.name.startsWith('_')
            ? '${piece.file.path} ${piece.name}'
            : piece.name] ??= _Shows(kind);
      }
    }
    return found;
  }();

  /// What a call builds without a class of its own belongs to its own row and not to the page around it.
  final List<_Part> apart = [];

  Map<String, Screen> read() {
    _readTheCalls();
    _readThePages();
    _readTheSections();
    final rows = found.values.toList();
    for (final row in rows) {
      _readWhatIsItsOwn(row);
    }
    final reached = _reached();
    _readWhatNoRowHolds(rows, reached);
    return {
      for (final row in rows..sort((a, b) => a.key.compareTo(b.key)))
        row.key: _screenOf(row, reached),
    };
  }

  void _readTheCalls() {
    // A function that shows what it is given is found when its own call is read; then its callers are read again.
    int known;
    do {
      known = shows.length;
      found.clear();
      apart.clear();
      unnamed.clear();
      for (final piece in source.pieces) {
        piece.node.accept(_Calls(this, piece));
      }
    } while (shows.length > known);
  }

  _Found _row(String key, String kind, String family, List<_Part> starts,
          {String? section}) =>
      found[key] ??= _Found(key, kind, family, starts, section: section);

  void openedClass(_Piece widget, String kind, _Piece by) => _row(
      '${widget.file.path}#${widget.name}',
      kind,
      widget.file.family,
      [_Part(widget, widget.node)]).openedIn.add(by);

  void openedTree(AstNode tree, String method, String kind, _Piece by) {
    final part = _Part(by, tree);
    final base = '${by.file.path}#'
        '${by.node is ClassDeclaration ? '${source.nameOf(by)}.' : ''}$method';
    String key = base;
    for (int at = 2; found.containsKey(key); at++) {
      key = '$base.$at';
    }
    apart.add(part);
    _row(key, kind, by.file.family, [part]).openedIn.add(by);
  }

  void _readThePages() {
    // A page that takes the place of the one before it, without a route of its own.
    final inPlace = {
      for (final piece in source.pieces)
        if (!piece.file.isKit &&
            !ThisApp.pageShells.contains(piece.name) &&
            piece.words.any(ThisApp.pageShells.contains))
          source.widgetOfState[piece] ?? piece
    };
    for (final widget in source.widgets) {
      final key = '${widget.file.path}#${widget.name}';
      if (ThisApp.frames.contains(widget.name)) {
        _row(key, 'frame', widget.file.family, [_Part(widget, widget.node)])
            .kind = 'frame';
      } else if (!widget.name.startsWith('_') &&
          !widget.file.isKit &&
          (_isPageAnywhere.hasMatch(widget.name) ||
              (_isNamedAPage.hasMatch(widget.name) &&
                  ThisApp.pages.hasMatch(widget.file.path)))) {
        _row(key, 'page', widget.file.family, [_Part(widget, widget.node)])
            .kind = 'page';
      } else if (inPlace.contains(widget) && !found.containsKey(key)) {
        _row(key, 'page', widget.file.family, [_Part(widget, widget.node)]);
      }
    }
  }

  /// A page can be opened by what this does not read, so its name is enough. What is named otherwise has a row from the
  /// moment something opens it.
  static final RegExp _isNamedAPage = RegExp(r'(Screen|Page|View|List)\d?$');
  static final RegExp _isPageAnywhere = RegExp(r'(Screen|Page)\d?$');

  final List<String> outside = [];
  final List<String> leftOver = [];
  final Map<String, ({Map<String, int> marks, int screens})> shared = {};

  void _readWhatNoRowHolds(List<_Found> rows, Set<Object> reached) {
    final held = {for (final row in rows) ...row.pieces};
    for (final widget in source.widgets) {
      final states = [
        for (final MapEntry(key: state, value: of)
            in source.widgetOfState.entries)
          if (of == widget) state
      ];
      if (widget.file.isKit ||
          held.contains(widget) ||
          states.any(held.contains)) {
        continue;
      }
      final key = '${widget.file.path}#${widget.name}';
      if (!reached.contains(widget)) {
        if (!widget.name.startsWith('_')) leftOver.add(key);
      } else if (!ThisApp.shared.hasMatch(widget.file.path)) {
        if (!ThisApp.drawsNothing.hasMatch(widget.file.path)) outside.add(key);
      } else {
        final (text, _) = _writtenBy(
            [widget, ...states].expand((piece) => _tokensOf(piece.node)));
        final marks = {
          for (final MapEntry(key: mark, value: what) in ThisApp.marks.entries)
            if (what.allMatches(text).length case final many when many > 0)
              mark: many,
        };
        if (marks.isNotEmpty) {
          shared[key] = (
            marks: marks,
            screens: rows.where((row) => row.shows(widget, source)).length,
          );
        }
      }
    }
  }

  /// The words of some code as one text without spaces that mean nothing, and where in it each of them begins.
  static (String, List<int>) _writtenBy(Iterable<Token> tokens) {
    final text = StringBuffer();
    final List<int> offsets = [];
    String before = '';
    for (final token in tokens) {
      if (RegExp(r'\w$').hasMatch(before) &&
          RegExp(r'^\w').hasMatch(token.lexeme)) {
        text.write(' ');
      }
      offsets.add(text.length);
      text.write(before = token.lexeme);
    }
    return (text.toString(), offsets);
  }

  void _readTheSections() {
    for (final piece in source.pieces) {
      if (piece.parent == null || piece.parent != ThisApp.drawsSections) {
        continue;
      }
      for (final word in piece.members['types']!.expand(_tokensOf)) {
        if (word.type == TokenType.STRING) {
          final kind = word.lexeme.substring(1, word.lexeme.length - 1);
          _row('${piece.file.path}#$kind', 'section', piece.file.family,
              [_Part(piece, piece.node)],
              section: kind);
        }
      }
    }
  }

  /// The widgets a row is built of: its own class and what that builds, as far as the kit, the shared parts of the app and the
  /// other rows.
  void _readWhatIsItsOwn(_Found row) {
    final Set<_Piece> rowsOfOthers = {
      for (final other in found.values)
        if (other != row && (other.section == null || row.section == null))
          for (final part in other.starts)
            if (part.node == part.piece.node) part.piece,
    };
    final Set<Object> seen = {};
    final List<_Part> open = [...row.starts];
    while (open.isNotEmpty) {
      final part = open.removeLast();
      if (!seen.add(part.node)) continue;
      row.own.add(part);
      final isWhole = part.node == part.piece.node;
      for (final token in _wordsOf(part, row)) {
        row.tokens.add(token);
        if (!token.isWord) continue;
        // A tree without a class of its own may call the other methods of the class around it.
        if (!isWhole && token.previous?.type != TokenType.PERIOD) {
          for (final member
              in part.piece.members[token.lexeme] ?? const <AstNode>[]) {
            if (member is MethodDeclaration &&
                member.returnType?.toSource().contains('Widget') == true) {
              open.add(_Part(part.piece, member));
            }
          }
        }
        for (final next in source.named(token.lexeme, part.piece.file)) {
          if (next != part.piece &&
              !rowsOfOthers.contains(next) &&
              (_draws(next) || _isStateOf(next, part.piece))) {
            open.add(_Part(next, next.node));
          }
        }
      }
    }
  }

  /// A shared sheet is made of what stands beside it in its own file.
  bool _isStateOf(_Piece piece, _Piece widget) => piece.file == widget.file;

  bool _draws(_Piece piece) =>
      !piece.file.isKit &&
      !ThisApp.shared.hasMatch(piece.file.path) &&
      !ThisApp.drawsNothing.hasMatch(piece.file.path) &&
      (piece.node is ClassDeclaration ||
          piece.node is MixinDeclaration ||
          piece.node is FunctionDeclaration ||
          piece.node is TopLevelVariableDeclaration);

  /// The tokens of a part without what belongs to another row, and without the cases of the other sections.
  Iterable<Token> _wordsOf(_Part part, _Found row) sync* {
    final Map<int, int> skipped = {
      for (final other in apart)
        if (part.holds(other) &&
            !row.starts.any((one) => one.node == other.node))
          other.node.offset: other.node.end,
    };
    if (row.section case final section?) {
      part.node.accept(_OtherSections(section, (function) {
        final layouts = _Layouts(section);
        for (final one in source.named(function, part.piece.file)) {
          one.node.accept(layouts);
        }
        return layouts.found.isEmpty ? null : layouts.found;
      }, (from, to) {
        skipped[from] = max(to, skipped[from] ?? 0);
      }));
    }
    int until = -1;
    for (final token in _tokensOf(part.node)) {
      if (token.offset < until) continue;
      if (skipped[token.offset] case final end? when end > token.offset) {
        until = end;
        continue;
      }
      yield token;
    }
  }

  /// Everything that can be reached from `main`, by name. The members of the class that knows the routes count one by one,
  /// so that a route nobody goes to is seen.
  Set<Object> _reached() {
    final Set<Object> reached = {};
    final List<Object> open = [
      ...source.named('main', source.pieces.first.file)
    ];
    final _Piece? router = source.pieces
        .where((piece) => piece.name == ThisApp.router)
        .firstOrNull;
    void member(String name) {
      for (final node in router?.members[name] ?? const <AstNode>[]) {
        open.add(_Part(router!, node));
      }
    }

    final Set<String> seenMembers = {};
    while (open.isNotEmpty) {
      final next = open.removeLast();
      final (_Piece piece, AstNode node) = switch (next) {
        _Part(:final piece, :final node) => (piece, node),
        _ => (next as _Piece, next.node),
      };
      if (!reached.add(next is _Part ? node : piece)) continue;
      if (piece == router && next is _Piece) continue;
      final Map<int, int> routes = {};
      if (piece == router) {
        node.accept(_Routes((path, call) {
          if (call != node) routes[call.offset] = call.end;
          _routeOf[path] = call;
        }));
      }
      int until = -1;
      Token? before;
      for (final token in _tokensOf(node)) {
        if (token.offset < until) continue;
        if (routes[token.offset] case final end?) {
          until = end;
          continue;
        }
        if (token.isWord) {
          final afterRouter = before?.type == TokenType.PERIOD &&
              before?.previous?.lexeme == ThisApp.router;
          if (router != null &&
              (afterRouter || piece == router) &&
              router.members.containsKey(token.lexeme)) {
            if (seenMembers.add(token.lexeme)) member(token.lexeme);
            if (_routeOf[token.lexeme] case final call?) {
              open.add(_Part(router, call));
            } else {
              _asked.add(token.lexeme);
            }
          }
          open.addAll(source.named(token.lexeme, piece.file));
        }
        before = token;
      }
      // A route that was asked for before the list of the routes was read.
      if (router != null) {
        for (final path in _asked.where(_routeOf.containsKey).toList()) {
          _asked.remove(path);
          open.add(_Part(router, _routeOf[path]!));
        }
      }
    }
    return reached;
  }

  final Map<String, AstNode> _routeOf = {};
  final Set<String> _asked = {};

  Screen _screenOf(_Found row, Set<Object> reached) {
    final (written, offsets) = _writtenBy(row.tokens);
    final Map<Token, _File> fileOf = {};
    final Set<String> lines = {};
    int at = 0;
    for (final part in row.own) {
      for (final token in _wordsOf(part, row)) {
        assert(token == row.tokens[at]);
        fileOf[token] = part.piece.file;
        lines.add(
            '${part.piece.file.path}:${part.piece.file.lineOf(token.offset)}');
        at++;
      }
    }
    String placeOf(int offset) {
      int low = 0, high = offsets.length - 1;
      while (low < high) {
        final middle = (low + high + 1) >> 1;
        offsets[middle] <= offset ? low = middle : high = middle - 1;
      }
      final token = row.tokens[low];
      final file = fileOf[token]!;
      return '${file.path}:${file.lineOf(token.offset)}';
    }

    // The kit is the new look: what a sheet of its own wears is right by that.
    final isOfTheKit = row.starts.first.piece.file.isKit;
    int count(RegExp what) => what.allMatches(written).length;
    final Map<String, List<String>> places = {
      for (final MapEntry(key: mark, value: what) in ThisApp.marks.entries)
        if (!isOfTheKit && what.hasMatch(written))
          mark: [
            for (final match in what.allMatches(written))
              '${placeOf(match.start)} ${match[0]}'
          ],
    };
    final widgets = {
      for (final part in row.starts)
        if (part.node == part.piece.node) part.piece
    };
    final Set<String> from = {};
    final Set<String> opens = {};
    for (final other in found.values) {
      if (other == row) continue;
      if (row.openedIn.any(other.pieces.contains) ||
          (row.section == null &&
              widgets.any((widget) => other.shows(widget, source)))) {
        from.add(other.key.substring(other.key.indexOf('#') + 1));
      }
      if (const {'sheet', 'dialog'}.contains(other.kind) &&
          other.openedIn.any(row.pieces.contains)) {
        opens.add(other.key.substring(other.key.indexOf('#') + 1));
      }
    }
    if (from.isEmpty) from.addAll(row.openedIn.map(source.nameOf));
    final isOpened = row.section != null ||
        (widgets.isEmpty
            ? row.openedIn.any(reached.contains)
            : widgets.any(reached.contains));
    return Screen._(
      key: row.key,
      family: ThisApp.familyOf(row.family),
      kind: row.kind,
      isOpened: isOpened,
      lines: lines.length,
      places: places,
      marks: {
        for (final mark in places.entries) mark.key: mark.value.length,
        if (!isOfTheKit &&
            const {'page', 'sheet', 'dialog'}.contains(row.kind) &&
            !row.words.any(_newParts.contains))
          noNewPart: 1,
      },
      ios: {
        for (final match in _ios.allMatches(written)) match[0]!,
      }.toList()
        ..sort(),
      holds: {
        for (final MapEntry(key: what, value: pattern) in ThisApp.holds.entries)
          if (count(pattern) case final many when many > 0) what: many,
        if (opens.isNotEmpty) 'opens': opens.toList()..sort(),
      },
      from: from.toList()..sort(),
    );
  }

  /// The mark of a page or a sheet that is built without a single part of the new kit.
  static const String noNewPart = 'none of the new parts';

  late final Set<String> _newParts = {
    for (final piece in source.pieces)
      if (piece.file.isKit)
        for (final name in piece.names)
          if (!name.startsWith('_') &&
              (source.widgets.contains(piece) ||
                  piece.node is FunctionDeclaration))
            name
  };

  /// A widget in the look of an iPhone alone is no such place: it is drawn alike on both.
  static final RegExp _ios = RegExp(
      r'\b(?:Platform\.is(?:IOS|Android)|TargetPlatform\.(?:iOS|android)|Android\w+Controller|\w+\.adaptive|SignInWithApple|'
      r'AppTrackingTransparency)\b');
}

class _Shows {
  const _Shows(this.kind, {this.isFrame = false});

  final String kind;

  /// Whether the function builds a frame around the widgets it is given: then every call of it is a sheet of its own.
  final bool isFrame;
}

/// The routes of the app by the name of their path.
class _Routes extends RecursiveAstVisitor<void> {
  _Routes(this.found);

  final void Function(String path, AstNode call) found;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name.endsWith('GoRoute')) {
      for (final one in node.argumentList.arguments) {
        if (one is NamedExpression && one.name.label.name == 'path') {
          return found(one.expression.toSource().split('.').last, node);
        }
      }
    }
    super.visitMethodInvocation(node);
  }
}

/// What draws other sections than the one that is read.
class _OtherSections extends RecursiveAstVisitor<void> {
  _OtherSections(this.section, this.layouts, this.found);

  final String section;

  /// The functions that name the layout of a kind of section, with the layouts each names for [section].
  final Set<String>? Function(String function) layouts;
  final void Function(int from, int to) found;

  static final RegExp _type = RegExp(r'(^|\.)type$');
  static final RegExp _isOne = RegExp(r"\.type == '(\w+)'");

  void _leaveOut(
      Iterable<(String, int, int)> cases, bool Function(String) isOwn) {
    // A case under a condition leaves the last one to whoever does not meet it.
    final hasOwn =
        cases.any((one) => isOwn(one.$1) && !one.$1.contains(' when '));
    for (final (pattern, from, to) in cases) {
      final isElse = pattern.trim() == '_' || pattern.isEmpty;
      if (!isOwn(pattern) && (!isElse || hasOwn)) found(from, to);
    }
  }

  void _choose(Expression by, List<(String, int, int)> cases) {
    if (_type.hasMatch(by.toSource())) {
      _leaveOut(cases, (pattern) => pattern.contains("'$section'"));
    } else if (by is MethodInvocation &&
        by.argumentList.arguments.isNotEmpty &&
        _type.hasMatch(by.argumentList.arguments.first.toSource())) {
      if (layouts(by.methodName.name) case final own?) {
        _leaveOut(cases, own.contains);
      }
    }
  }

  @override
  void visitSwitchExpression(SwitchExpression node) {
    _choose(node.expression, [
      for (final one in node.cases)
        (one.guardedPattern.toSource(), one.offset, one.end)
    ]);
    super.visitSwitchExpression(node);
  }

  @override
  void visitConditionalExpression(ConditionalExpression node) {
    if (_isOne.firstMatch(node.condition.toSource())?.group(1)
        case final one?) {
      final other = one == section ? node.elseExpression : node.thenExpression;
      found(other.offset, other.end);
    }
    super.visitConditionalExpression(node);
  }

  @override
  void visitIfStatement(IfStatement node) {
    final condition = node.expression.toSource();
    if (_isOne.firstMatch(condition)?.group(1) case final one?) {
      if (one != section && !condition.contains('||')) {
        found(node.thenStatement.offset, node.thenStatement.end);
      } else if (one == section && node.elseStatement == null) {
        final block = node.parent;
        final last = switch (node.thenStatement) {
          Block(:final statements) => statements.lastOrNull,
          final only => only,
        };
        if (block is Block && last is ReturnStatement) {
          final after =
              block.statements.skip(block.statements.indexOf(node) + 1);
          if (after.isNotEmpty) found(after.first.offset, after.last.end);
        }
      }
    }
    super.visitIfStatement(node);
  }
}

/// The values of an enum a function names for one kind of section.
class _Layouts extends RecursiveAstVisitor<void> {
  _Layouts(this.section);

  final String section;
  final Set<String> found = {};

  @override
  void visitSwitchExpression(SwitchExpression node) {
    if (!_OtherSections._type.hasMatch(node.expression.toSource())) return;
    final own = node.cases
        .where((one) => one.guardedPattern.toSource().contains("'$section'"));
    for (final one in own.isNotEmpty
        ? own
        : node.cases.where((one) => one.guardedPattern.toSource() == '_')) {
      found.addAll([
        for (final match
            in RegExp(r'\b[A-Z]\w+\.\w+').allMatches(one.expression.toSource()))
          match[0]!,
      ]);
    }
  }
}

/// The calls that open something, and what each opens.
class _Calls extends RecursiveAstVisitor<void> {
  _Calls(this.reader, this.piece);

  final _Reader reader;
  final _Piece piece;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _call(node, node.constructorName.type.name.lexeme, null, node.argumentList);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _call(node, node.methodName.name, node.realTarget?.toSource(),
        node.argumentList);
    super.visitMethodInvocation(node);
  }

  /// Something that goes to a page by a route neither Flutter nor the app has, or that lies over all pages.
  bool _isUnknown(String name, String? target, ArgumentList given) =>
      name == 'OverlayEntry' ||
      name == 'OverlayPortal' ||
      target == 'OverlayPortal' ||
      (const {'push', 'pushReplacement', 'pushAndRemoveUntil'}.contains(name) &&
          given.arguments.map(_builtBy).any((route) =>
              RegExp('^_*[A-Z]').hasMatch(route) &&
              _opener(route, null) == null));

  static String _builtBy(Expression one) => switch (one) {
        InstanceCreationExpression(:final constructorName) =>
          constructorName.type.name.lexeme,
        MethodInvocation(:final methodName) => methodName.name,
        _ => '',
      };

  _Shows? _opener(String name, String? target) =>
      // A method of the class around the call, a function of the file, one of another class, or one for all.
      (target == null || target == 'this'
          ? reader.shows['${piece.name}.$name'] ??
              reader.shows['${piece.file.path} $name']
          : reader.shows['$target.$name']) ??
      reader.shows[name];

  void _call(AstNode node, String name, String? target, ArgumentList given) {
    final known = _opener(name, target);
    if (known == null) {
      if (!piece.file.isKit && _isUnknown(name, target, given)) {
        reader.unnamed.add('${piece.file.path}#${_around(node).$1}');
      }
      return;
    }
    final (method, names) = _around(node);
    final shown = _Shown(reader.source, piece);
    if (known.isFrame || _Reader._ofThePhone.containsKey(name)) {
      return reader.openedTree(node, method, known.kind, piece);
    }
    final what = _whatIsShown(given);
    if (what == null) {
      reader.unnamed.add('${piece.file.path}#$method');
      return;
    }
    shown.look(what);
    if (names[shown.given] case final function?) {
      // It shows what it is given: whoever calls it opens something.
      reader.shows[_nameOf(function)] ??= _Shows(known.kind);
      return;
    }
    if (shown.isBuiltHere) {
      for (final token in _tokensOf(what)) {
        if (names[token.lexeme] case final function? when function.isWidget) {
          reader.shows[_nameOf(function)] ??= _Shows(known.kind, isFrame: true);
          return;
        }
      }
    }
    if (known.kind == 'page' && !shown.isBuiltHere && shown.classes.isEmpty) {
      // A page out of a list: the class is known as a page by its folder or its name.
      reader.unnamed.add('${piece.file.path}#$method');
    } else if (!shown.isBuiltHere && shown.classes.isNotEmpty) {
      for (final widget in shown.classes) {
        reader.openedClass(widget, known.kind, piece);
      }
    } else {
      reader.openedTree(what, method, known.kind, piece);
    }
  }

  /// What a function that shows something is looked up by, which tells how far its name reaches.
  String _nameOf(_Parameter one) => one.isLocal
      ? '${piece.file.path} ${one.function}'
      : piece.node is ClassDeclaration
          ? '${piece.name}.${one.function}'
          : one.function.startsWith('_')
              ? '${piece.file.path} ${one.function}'
              : one.function;

  static Expression? _whatIsShown(ArgumentList given) {
    for (final name in const [
      'builder', 'pageBuilder', 'child', 'page', 'dialog', 'widget', 'sheet',
      'home', //
    ]) {
      for (final one in given.arguments) {
        if (one is NamedExpression && one.name.label.name == name) {
          return one.expression;
        }
      }
    }
    final inOrder = [
      for (final one in given.arguments)
        if (one is! NamedExpression) one
    ];
    return inOrder.whereType<FunctionExpression>().firstOrNull ??
        inOrder
            .where((one) => !RegExp(r'[cC]ontext!?$').hasMatch(one.toSource()))
            .firstOrNull;
  }

  /// The method around a call, and every parameter of the functions around it with the function that has it.
  (String, Map<String, _Parameter>) _around(AstNode node) {
    String method = piece.name;
    bool isNamed = false;
    final Map<String, _Parameter> names = {};
    void add(FormalParameterList? parameters, String function, bool isLocal) {
      for (final one in parameters?.parameters ?? const <FormalParameter>[]) {
        if (one.name case final name?) {
          names.putIfAbsent(
              name.lexeme,
              () => _Parameter(function,
                  isLocal: isLocal,
                  isWidget: one.toSource().contains('Widget')));
        }
      }
    }

    for (AstNode? at = node.parent; at != null; at = at.parent) {
      if (at is MethodDeclaration) {
        if (!isNamed) method = at.name.lexeme;
        isNamed = true;
        add(at.parameters, at.name.lexeme, false);
      } else if (at is FunctionDeclaration) {
        final isLocal = at.parent is FunctionDeclarationStatement;
        if (!isNamed && at.name.lexeme.isNotEmpty) method = at.name.lexeme;
        isNamed = true;
        add(at.functionExpression.parameters, at.name.lexeme, isLocal);
      } else if (at is FieldDeclaration && !isNamed) {
        method = at.fields.variables.first.name.lexeme;
        isNamed = true;
      }
    }
    return (method, names);
  }
}

/// A parameter of a function around a call.
class _Parameter {
  const _Parameter(this.function,
      {required this.isLocal, required this.isWidget});

  final String function;

  /// Whether the function stands inside another one.
  final bool isLocal;

  /// Whether it is a widget, several of them, or builds them.
  final bool isWidget;
}

/// What an expression builds: classes of the app, or a tree of its own.
class _Shown {
  _Shown(this.source, this.piece);

  final _Source source;
  final _Piece piece;
  final Set<_Piece> classes = {};
  bool isBuiltHere = false;

  /// The parameter that is shown, where the function shows what it was given.
  String? given;

  /// They lie around something and show nothing themselves.
  static final RegExp _around = RegExp(
      r'^(Dialog|Material|Padding|SafeArea|Container|Center|Align|SizedBox|Consumer\d?|Selector\d?|Builder|StatefulBuilder|'
      r'ChangeNotifierProvider|ListenableProvider|MultiProvider|Provider|Theme|MediaQuery|PopScope|WillPopScope|'
      r'DraggableScrollableSheet|SingleChildScrollView|ConstrainedBox|FractionallySizedBox|AnimatedPadding|'
      r'AnimatedContainer|FadeTransition|ScaleTransition|SlideTransition|Transform|ClipRRect|GestureDetector|'
      r'BackdropFilter|Directionality|ListenableBuilder|ValueListenableBuilder|AnimatedBuilder|LayoutBuilder|'
      r'Expanded|Flexible|IntrinsicHeight|DefaultTabController|Semantics|Localizations|Opacity|Scaffold|Wrap)$');

  void look(Expression? what) {
    switch (what) {
      case null:
        break;
      case ParenthesizedExpression(:final expression):
      case AsExpression(:final expression):
      case AwaitExpression(:final expression):
        look(expression);
      case NamedExpression(:final expression):
        look(expression);
      case ConditionalExpression(:final thenExpression, :final elseExpression):
        look(thenExpression);
        look(elseExpression);
      case SwitchExpression(:final cases):
        cases.map((one) => one.expression).forEach(look);
      case BinaryExpression(:final leftOperand, :final rightOperand)
          when what.operator.lexeme == '??':
        look(leftOperand);
        look(rightOperand);
      case FunctionExpression(:final body):
        switch (body) {
          case ExpressionFunctionBody(:final expression):
            look(expression);
          case BlockFunctionBody(:final block):
            final returns = _Returns();
            block.accept(returns);
            returns.found.forEach(look);
          default:
            break;
        }
      case InstanceCreationExpression(
          :final constructorName,
          :final argumentList
        ):
        _built(constructorName.type.name.lexeme, argumentList);
      case MethodInvocation(
          :final methodName,
          :final argumentList,
          :final realTarget
        ):
        final target = realTarget?.toSource() ?? '';
        if (RegExp('^_*[A-Z]').hasMatch(methodName.name)) {
          // With or without the prefix of an import.
          _built(methodName.name, argumentList);
        } else if (RegExp(r'^_*[A-Z]\w*$').hasMatch(target)) {
          _built(target, argumentList);
        } else if (realTarget is MethodInvocation ||
            realTarget is InstanceCreationExpression) {
          // Something done to a widget afterwards, such as an entrance.
          look(realTarget);
        } else if (realTarget is SimpleIdentifier &&
            argumentList.arguments.isNotEmpty &&
            methodName.name != 'call') {
          isBuiltHere = true;
        } else {
          isBuiltHere = true;
        }
      case SimpleIdentifier(:final name):
        given = name;
      case FunctionExpressionInvocation(
          function: SimpleIdentifier(:final name)
        ):
        given = name;
      case PrefixedIdentifier() || PropertyAccess():
        break;
      default:
        isBuiltHere = true;
    }
  }

  void _built(String name, ArgumentList given) {
    final widgets =
        source.named(name, piece.file).where(source.widgets.contains).toList();
    final inside = [
      for (final one in given.arguments)
        if (one is NamedExpression &&
            const {
              'child', 'children', 'builder', 'body', 'content', 'create', //
              'sliver', 'slivers', 'actions', 'action', 'bottom', 'form',
            }.contains(one.name.label.name))
          (one.name.label.name, one.expression)
    ];
    final hasTree = inside.any((one) =>
        one.$1 != 'create' &&
        (one.$2 is InstanceCreationExpression ||
            one.$2 is MethodInvocation ||
            one.$2 is ListLiteral ||
            one.$2 is FunctionExpression ||
            one.$2 is ConditionalExpression));
    if (widgets.isNotEmpty) {
      hasTree ? isBuiltHere = true : classes.addAll(widgets);
    } else if (_around.hasMatch(name) && inside.isNotEmpty) {
      for (final (label, expression) in inside) {
        if (label == 'create') continue;
        if (expression case ListLiteral(:final elements)) {
          elements.length == 1 && elements.single is Expression
              ? look(elements.single as Expression)
              : isBuiltHere = true;
        } else {
          look(expression);
        }
      }
    } else {
      isBuiltHere = true;
    }
  }
}

class _Returns extends RecursiveAstVisitor<void> {
  final List<Expression> found = [];

  @override
  void visitReturnStatement(ReturnStatement node) {
    if (node.expression case final expression?) found.add(expression);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}
}
