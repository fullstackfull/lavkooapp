import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';

/// Asks the shop for one part of a list, by the words that were written and what it is narrowed by. Answers null where the shop does not.
typedef AskForProducts = Future<ProductModel?> Function(
    String words, Narrowing narrowing, int offset);

/// The products of one page: what was asked for, what came, and the way further on with the same question.
///
/// The page owns it. Another page that is opened over it and asks for something else leaves it as it is.
class NarrowedProducts with ChangeNotifier, StorefrontChangeAware {
  NarrowedProducts(
    this._ask, {
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
    HowFresh.isBack.addListener(_askAnew);
  }

  final AskForProducts _ask;

  String _words = '';
  Narrowing _narrowing = const Narrowing();
  ProductModel? _found;
  int _question = 0;
  bool _isAsked = false;
  bool _isAsking = false;
  bool _isLeft = false;

  String get words => _words;
  Narrowing get narrowing => _narrowing;

  /// Whether anything was asked for, answered or not.
  bool get isAsked => _isAsked;

  /// Whether the first part is on its way.
  bool get isAsking => _isAsking;

  /// Whether something was asked for that the shop did not answer.
  bool get isUnanswered => _isAsked && !_isAsking && _found == null;

  bool get hasCome => _found != null;
  List<Product> get products => _found?.products ?? const [];
  int get totalSize => _found?.totalSize ?? products.length;

  /// The last part that came, and how many the shop puts into one.
  int? get offset => _found?.offset;
  int? get limit => _found?.limit;

  /// Asks from the beginning, for what is given and for the rest of what was asked before. An answer to an earlier question that arrives
  /// later is not kept.
  Future<void> askFor({String? words, Narrowing? narrowing}) async {
    _words = words ?? _words;
    _narrowing = narrowing ?? _narrowing;
    _found = null;
    _isAsking = _isAsked = true;
    final int question = ++_question;
    notifyListeners();

    final ProductModel? answer = await _ask(_words, _narrowing, 1);
    if (_isLeft || question != _question) return;
    _isAsking = false;
    _found = answer?.products == null ? null : answer;
    notifyListeners();
  }

  /// Asks for a further part of the same list. False where it did not come, so that the reader can ask again.
  Future<bool> goOn(int offset) async {
    final int question = _question;
    final ProductModel? part = await _ask(_words, _narrowing, offset);
    if (_isLeft || question != _question) return true;
    if (part?.products case final further?) {
      _found
        ?..products?.addAll(further)
        ..offset = part!.offset
        ..totalSize = part.totalSize;
      notifyListeners();
      return true;
    }

    return false;
  }

  /// The same list again, as far as it was read. It stays on screen until all of it has come, and where it does not.
  Future<void> _askAnew() async {
    final int? last = _found?.offset;
    if (last == null) return;
    final int question = _question;

    ProductModel? anew;
    for (int offset = 1; offset <= last; offset++) {
      final ProductModel? part = await _ask(_words, _narrowing, offset);
      if (_isLeft || question != _question || _found?.offset != last) return;
      if (part?.products == null) return;
      if (anew == null) {
        anew = part;
      } else {
        anew
          ..products?.addAll(part!.products!)
          ..offset = part!.offset
          ..totalSize = part.totalSize;
      }
    }
    _found = anew;
    notifyListeners();
  }

  /// Nothing is asked for any more. What is still on its way is not waited for.
  void forget() {
    _drop();
    notifyListeners();
  }

  void _drop() {
    _question++;
    _found = null;
    _isAsking = _isAsked = false;
  }

  @override
  void dispose() {
    _isLeft = true;
    HowFresh.isBack.removeListener(_askAnew);
    super.dispose();
  }

  /// The customer is on another storefront: what was found belongs to the one they left, and so does what it was narrowed by.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    final bool wasAsked = _isAsked;
    _narrowing = const Narrowing();
    _drop();
    notifyListeners();
    if (wasAsked) await askFor();
  }
}
