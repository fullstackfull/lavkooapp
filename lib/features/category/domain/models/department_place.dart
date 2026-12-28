import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';

/// A department of the shop, or a part of one, however deep it lies.
@immutable
class Department {
  const Department(
      {required this.id, required this.name, this.picture, this.count});

  Department.top(CategoryModel one)
      : this(
            id: one.id!,
            name: one.name ?? '',
            picture: one.displayImageUrl,
            count: one.totalProductCount);

  Department.part(SubCategory one)
      : this(
            id: one.id!,
            name: one.name ?? '',
            picture: one.displayImageUrl,
            count: one.totalProductCount);

  Department.innerPart(SubSubCategory one)
      : this(
            id: one.id!,
            name: one.name ?? '',
            picture: one.imageFullUrl?.path,
            count: one.totalProductCount);

  final int id;
  final String name;
  final String? picture;
  final int? count;
}

/// Where a department stands in the shop: what it lies in, and what it is made of or, where it has no parts, what lies beside it.
@immutable
class DepartmentPlace {
  const DepartmentPlace(
      {required this.path, this.whole, this.parts = const []});

  /// From the department at the entrance down to the one that is meant.
  final List<Department> path;

  /// What [parts] are the parts of.
  final Department? whole;
  final List<Department> parts;

  Department get here => path.last;
  Iterable<Department> get above => path.take(path.length - 1);
  List<int> get ids => [for (final one in path) one.id];

  /// The place of the department with this [id] in the [shop], or null where the shop has none.
  static DepartmentPlace? of(int? id, List<CategoryModel> shop) {
    for (final one in shop) {
      final top = Department.top(one);
      final parts = [
        for (final part in one.subCategories ?? const <SubCategory>[])
          Department.part(part)
      ];
      if (one.id == id) {
        return DepartmentPlace(path: [top], whole: top, parts: parts);
      }
      for (final (at, part)
          in (one.subCategories ?? const <SubCategory>[]).indexed) {
        final inner = [
          for (final one in part.subSubCategories ?? const <SubSubCategory>[])
            Department.innerPart(one)
        ];
        if (part.id == id) {
          return DepartmentPlace(
              path: [top, parts[at]],
              whole: inner.isEmpty ? top : parts[at],
              parts: inner.isEmpty ? parts : inner);
        }
        for (final one in inner) {
          if (one.id != id) continue;
          return DepartmentPlace(
              path: [top, parts[at], one], whole: parts[at], parts: inner);
        }
      }
    }

    return null;
  }
}
