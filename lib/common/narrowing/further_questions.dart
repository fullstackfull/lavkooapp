import 'package:flutter/foundation.dart';

/// One answer a product of the list gives: a shade, an option of one of the shop's own attributes, or what the shop says of it.
@immutable
class NarrowingMark {
  const NarrowingMark(
      {required this.asks, required this.value, required this.name});

  /// What the shop's server calls the question.
  final String asks;

  /// What it knows the answer by.
  final String value;
  final String name;

  static const String shade = 'color_ids';
  static const String option = 'attribute_options';
  static const String fact = 'fact_choices';

  bool get isShade => asks == shade;

  @override
  bool operator ==(Object other) =>
      other is NarrowingMark && other.asks == asks && other.value == value;

  @override
  int get hashCode => Object.hash(asks, value);
}

/// A question that has several answers, with those the products of the list give.
typedef MarksToChooseFrom = ({String? name, List<NarrowingMark> marks});

/// What a list can be narrowed by beside its department, its brand and its price, as the products that stand in it answer it. What none of
/// them answers is not asked.
@immutable
class FurtherQuestions {
  const FurtherQuestions({
    this.inStock = false,
    this.onOffer = false,
    this.stars = const [],
    this.groups = const [],
  });

  factory FurtherQuestions.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> all(String key) =>
        [...?(json[key] as List?)?.whereType<Map<String, dynamic>>()];

    return FurtherQuestions(
      inStock: json['in_stock'] == true,
      onOffer: json['on_offer'] == true,
      stars: [...?(json['min_rating'] as List?)?.whereType<int>()],
      groups: [
        (
          name: null,
          marks: [
            for (final shade in all('colors'))
              NarrowingMark(
                  asks: NarrowingMark.shade,
                  value: '${shade['code']}',
                  name: '${shade['name']}'),
          ],
        ),
        for (final attribute in all('attributes'))
          (
            name: '${attribute['name']}',
            marks: [
              for (final option in attribute['options'] as List? ?? const [])
                NarrowingMark(
                    asks: NarrowingMark.option,
                    value: '${attribute['id']}:$option',
                    name: '$option'),
            ],
          ),
        for (final fact in all('facts'))
          (
            name: '${fact['name']}',
            marks: [
              for (final choice in fact['choices'] as List? ?? const [])
                NarrowingMark(
                    asks: NarrowingMark.fact,
                    value: '${choice['id']}',
                    name: '${choice['name']}'),
            ],
          ),
      ].where((group) => group.marks.isNotEmpty).toList(),
    );
  }

  final bool inStock;
  final bool onOffer;

  /// From how many stars on, the most first.
  final List<int> stars;

  /// The shades first, under no name of their own.
  final List<MarksToChooseFrom> groups;
}
