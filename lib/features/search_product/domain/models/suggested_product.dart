/// A name the shop answers while something is looked for, and the product it belongs to.
class SuggestedProduct {
  const SuggestedProduct({required this.id, required this.name, this.slug});

  factory SuggestedProduct.fromJson(Map<String, dynamic> json) =>
      SuggestedProduct(
          id: json['id'], name: json['name'] ?? '', slug: json['slug']);

  final int id;
  final String name;
  final String? slug;
}
