import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/category/domain/models/department_place.dart';

final List<CategoryModel> _shop = [
  CategoryModel.fromJson({
    'id': 1,
    'name': 'Skin care',
    'childes': [
      {
        'id': 2,
        'name': 'Face',
        'childes': [
          {'id': 62, 'name': 'Creams'},
          {'id': 63, 'name': 'Serums'},
        ],
      },
      {'id': 3, 'name': 'Body'},
    ],
  }),
  CategoryModel.fromJson({'id': 9, 'name': 'Tools'}),
];

/// The doors of a page lead from a department to its parts and from a part to its neighbours, however deep it lies.
void main() {
  test('a department has its parts behind it', () {
    final place = DepartmentPlace.of(1, _shop)!;

    expect(place.here.name, 'Skin care');
    expect(place.above, isEmpty);
    expect(place.ids, [1]);
    expect(place.parts.map((one) => one.name), ['Face', 'Body']);
  });

  test('a part with parts of its own has those behind it', () {
    final place = DepartmentPlace.of(2, _shop)!;

    expect(place.here.name, 'Face');
    expect(place.above.map((one) => one.name), ['Skin care']);
    expect(place.ids, [1, 2]);
    expect(place.parts.map((one) => one.name), ['Creams', 'Serums']);
  });

  test('a part without any stands among its neighbours', () {
    final place = DepartmentPlace.of(62, _shop)!;

    expect(place.here.name, 'Creams');
    expect(place.above.map((one) => one.name), ['Skin care', 'Face']);
    expect(place.ids, [1, 2, 62]);
    expect(place.parts.map((one) => one.name), ['Creams', 'Serums']);
    expect(place.whole?.name, 'Face');
  });

  test('one the shop does not have has no place', () {
    expect(DepartmentPlace.of(77, _shop), isNull);
    expect(DepartmentPlace.of(null, _shop), isNull);
  });
}
