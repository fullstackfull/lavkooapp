import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';

final CategoryModel _skin = CategoryModel.fromJson({
  'id': 1,
  'name': 'Skin care',
  'childes': [
    {'id': 11, 'name': 'Creams'},
    {'id': 12, 'name': 'Serums'},
  ],
});

final CategoryModel _hair = CategoryModel.fromJson({
  'id': 2,
  'name': 'Hair care',
  'childes': [
    {'id': 21, 'name': 'Shampoos'},
    {'id': 22, 'name': 'Masks'},
  ],
});

const StorefrontChange _toEmirates = StorefrontChange(
    previous: StorefrontCountry.saudiArabia,
    current: StorefrontCountry.unitedArabEmirates,
    signedIn: false);

ProductModel _part(List<int> ids, {int offset = 1, int total = 30}) =>
    ProductModel.fromJson({
      'total_size': total,
      'limit': ids.length,
      'offset': offset,
      'products': [
        for (final id in ids) {'id': id, 'name': 'Product $id'}
      ],
    });

/// Keeps every question, and answers it when the test says so.
class _Server {
  final List<({String words, Narrowing narrowing, int offset})> asked = [];
  final List<Completer<ProductModel?>> _answers = [];

  Future<ProductModel?> call(String words, Narrowing narrowing, int offset) {
    asked.add((words: words, narrowing: narrowing, offset: offset));
    _answers.add(Completer());
    return _answers.last.future;
  }

  Future<void> answer(int question, ProductModel? with_) async {
    _answers[question].complete(with_);
    await pumpEventQueue();
  }
}

void main() {
  group('what is asked for', () {
    test('a department stands for all of its parts, or for the ones chosen',
        () {
      final skin = const Narrowing().turning(_skin);
      expect(skin.askedCategories, '[1]');

      final creams = skin.turningPart(_skin.subCategories!.first);
      expect(creams.askedCategories, '[1,11]');
      expect(creams.count, 1, reason: 'the part is what was chosen');
      expect(creams.turningPart(_skin.subCategories!.first).askedCategories,
          '[1]');
    });

    test('beside a part of one department another one names all of its own',
        () {
      final both = const Narrowing()
          .turning(_skin)
          .turningPart(_skin.subCategories!.first)
          .turning(_hair);

      expect(both.askedCategories, '[1,11,2,21,22]');
      expect(both.count, 2);
    });

    test('a department that is left takes its parts with it', () {
      final none = const Narrowing()
          .turning(_skin)
          .turningPart(_skin.subCategories!.first)
          .turning(_skin);

      expect(none, const Narrowing());
      expect(none.isNone, isTrue);
    });

    test('one price alone has another one beside it that nothing lies beyond',
        () {
      expect(const Narrowing().askedLeast, isEmpty);
      expect(const Narrowing().askedMost, isEmpty);

      final from = const Narrowing().between(50, null);
      expect(from.askedLeast, '50.0');
      expect(double.parse(from.askedMost), greaterThan(999999999));

      final upTo = const Narrowing().between(null, 50);
      expect(double.parse(upTo.askedLeast), 0);
      expect(upTo.askedMost, '50.0');
    });

    test('two prices written the wrong way round change places', () {
      final settled = const Narrowing().between(90, 20).settled;

      expect((settled.least, settled.most), (20, 90));
    });

    test('a digital product has no brand and a physical one no author', () {
      final branded =
          const Narrowing().turningBrand(BrandModel(id: 3, name: 'Aloe'));

      expect(branded.askedBrands, '[3]');
      expect(branded.ofKind(ProductKind.physical).askedBrands, '[3]');
      expect(branded.ofKind(ProductKind.digital).askedBrands, '[]');
    });

    test('the brand or the department of a page is asked for, not counted', () {
      expect(const Narrowing().ofOneBrand(7).askedBrands, '[7]');
      expect(const Narrowing().ofOneBrand(7).isNone, isTrue);
      expect(const Narrowing().inside([1, 11]).askedCategories, '[1,11]');
      expect(const Narrowing().inside([1, 11]).isNone, isTrue);
    });
  });

  group('the products of a page', () {
    test('every further part is asked for with the same question', () async {
      final server = _Server();
      final found = NarrowedProducts(server.call);
      final narrowing =
          const Narrowing().turning(_skin).inOrder(ProductOrder.cheapest);
      unawaited(found.askFor(words: 'cream', narrowing: narrowing));
      await server.answer(0, _part([1, 2]));

      unawaited(found.goOn(2));
      expect(server.asked.last.words, 'cream');
      expect(server.asked.last.narrowing, narrowing);
      expect(server.asked.last.offset, 2);

      await server.answer(1, _part([3], offset: 2));
      expect(found.products.map((one) => one.id), [1, 2, 3]);
      expect(found.offset, 2);
      expect(found.totalSize, 30);
    });

    test('a part of an earlier list is not added to a later one', () async {
      final server = _Server();
      final found = NarrowedProducts(server.call);
      unawaited(found.askFor(words: 'cream'));
      await server.answer(0, _part([1]));
      unawaited(found.goOn(2));
      unawaited(found.askFor(words: 'serum'));
      await server.answer(2, _part([7]));
      await server.answer(1, _part([2], offset: 2));

      expect(found.products.single.id, 7);
    });

    test('a part that did not come can be asked for again', () async {
      final server = _Server();
      final found = NarrowedProducts(server.call);
      unawaited(found.askFor());
      await server.answer(0, _part([1]));

      final further = found.goOn(2);
      await server.answer(1, null);
      expect(await further, isFalse);
      expect(found.products.single.id, 1);
    });

    test('that no answer came is not the same as that there are none',
        () async {
      final server = _Server();
      final found = NarrowedProducts(server.call);
      expect(found.isUnanswered, isFalse);

      unawaited(found.askFor());
      expect(found.isUnanswered, isFalse);
      await server.answer(0, null);
      expect(found.isUnanswered, isTrue);
      expect(found.hasCome, isFalse);

      unawaited(found.askFor());
      await server.answer(1, _part([], total: 0));
      expect(found.isUnanswered, isFalse);
      expect(found.hasCome, isTrue);
    });

    test('an answer to a question that was given up is not kept', () async {
      final server = _Server();
      final found = NarrowedProducts(server.call);
      unawaited(found.askFor(words: 'cream'));
      found.forget();
      await server.answer(0, _part([1]));

      expect(found.hasCome, isFalse);
      expect(found.isUnanswered, isFalse);
    });

    test('nobody is told once the page is left', () async {
      final server = _Server();
      final found = NarrowedProducts(server.call);
      unawaited(found.askFor());
      found.dispose();
      await server.answer(0, _part([1]));
    });

    test(
        'on another storefront the words stay and what they were narrowed by goes',
        () async {
      final server = _Server();
      final found = NarrowedProducts(server.call);
      unawaited(found.askFor(
          words: 'cream', narrowing: const Narrowing().turning(_skin)));
      await server.answer(0, _part([1]));

      unawaited(found.onStorefrontChanged(_toEmirates));
      expect(found.products, isEmpty);
      expect(server.asked.last.words, 'cream');
      expect(server.asked.last.narrowing.isNone, isTrue);
    });
  });
}
