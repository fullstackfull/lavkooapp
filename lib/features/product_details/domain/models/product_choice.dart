import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/wholesale/domain/wholesale_steps.dart';

/// One kind of a product as it is chosen: its shade, its options or its file, and how many of it.
/// All the shop says of that very kind is read here, for the product's page and for the sheet a card
/// opens alike.
class ProductChoice {
  ProductChoice(
    this.product, {
    this.shade = 0,
    this.options = const [],
    this.fileType = 0,
    this.file = 0,
    int? quantity,
  }) : quantity = quantity ?? product.minimumOrderQty ?? 1;

  final ProductDetailsModel product;

  /// Its place among the product's colours.
  final int shade;

  /// The place of what is chosen in each of the product's options.
  final List<int> options;

  /// The place of the kind of file, and of the file in it, where the product is one.
  final int fileType;
  final int file;
  final int quantity;

  /// The first kind of [product] of which its least number is left. Null where there is none, or where a file is to be chosen.
  static ProductChoice? firstThatIsThere(ProductDetailsModel product) =>
      _firstOf(
          product,
          (choice) =>
              choice.isOffered &&
              (!choice.isPhysical || choice.stock >= choice.least));

  /// The kind of [product] the shop calls [kind], where it has one of that name.
  static ProductChoice? called(ProductDetailsModel product, String kind) {
    final name = kind.replaceAll(' ', '');
    return _firstOf(product, (choice) => choice.kind == name);
  }

  static ProductChoice? _firstOf(ProductDetailsModel product,
      bool Function(ProductChoice choice) isMeant) {
    var ways = [<int>[]];
    for (final choice in product.choiceOptions ?? const <ChoiceOptions>[]) {
      ways = [
        for (final way in ways)
          for (var at = 0; at < (choice.options?.length ?? 0); at++)
            [...way, at]
      ];
    }
    final shades = product.colors?.length ?? 0;
    for (var shade = 0; shade < (shades == 0 ? 1 : shades); shade++) {
      for (final way in ways) {
        final choice = ProductChoice(product, shade: shade, options: way);
        if (choice.files.isNotEmpty) return null;
        if (isMeant(choice)) return choice;
      }
    }

    return null;
  }

  ProductChoice copyWith(
          {int? shade,
          List<int>? options,
          int? fileType,
          int? file,
          int? quantity}) =>
      ProductChoice(product,
          shade: shade ?? this.shade,
          options: options ?? this.options,
          fileType: fileType ?? this.fileType,
          file: file ?? this.file,
          quantity: quantity ?? this.quantity);

  bool get isPhysical => product.productType == 'physical';

  int get least => product.minimumOrderQty ?? 1;

  List<ChoiceOptions> get _choices => product.choiceOptions ?? const [];

  ColorModel? get colour {
    final colours = product.colors ?? const [];
    return colours.isEmpty ? null : colours[shade.clamp(0, colours.length - 1)];
  }

  /// What the shop's list of kinds and the basket call this one.
  late final String kind = [
    if (colour?.name case final name?) name,
    for (final (index, choice) in _choices.indexed)
      choice.options![index < options.length ? options[index] : 0].trim(),
  ].join('-').replaceAll(' ', '');

  /// The kinds of file the product comes as, each with its files.
  late final List<(String, List<String>)> files = [
    for (final MapEntry(:key, :value)
        in (product.digitalProductExtensions ?? const {}).entries)
      (key, [for (final extension in value as List) '$extension']),
  ];

  /// What the basket calls the chosen file; null where the product is none.
  String? get fileKey {
    final names = files.elementAtOrNull(fileType);
    final name = names?.$2.elementAtOrNull(file);
    return name == null ? null : '${names!.$1}-$name';
  }

  late final Variation? _offered = (product.variation ?? const [])
      .where((one) => one.type?.replaceAll(' ', '') == kind)
      .firstOrNull;

  /// Whether the shop has such a kind at all.
  bool get isOffered =>
      (product.variation?.isEmpty ?? true) || _offered != null;

  /// The chosen kind as the shop writes it in its list; null where the product has no such list.
  String? get kindOfTheShop => _offered?.type;

  /// What one of it costs before anything is taken off.
  double? get price {
    if (fileKey case final key?) {
      final one = (product.digitalVariation ?? const [])
          .where((one) => one.variantKey == key)
          .firstOrNull;
      if (double.tryParse('${one?.price}') case final price?) return price;
    }
    return _offered?.price ?? product.unitPrice;
  }

  int get stock =>
      (_offered == null ? product.currentStock : _offered.qty) ?? 0;

  bool get isGone => isPhysical && stock <= 0;

  String get _kindOfItsPrice => fileKey ?? (_offered == null ? '' : kind);

  /// What this kind costs a business that buys at prices of its own, from so many pieces on.
  List<WholesaleStep> get wholesaleSteps =>
      product.wholesale.of(_kindOfItsPrice);

  /// The step that counts for as many as are chosen.
  WholesaleStep? get wholesaleStep =>
      product.wholesale.at(quantity, kind: _kindOfItsPrice);

  bool get _isCleared => (product.clearanceSale?.discountAmount ?? 0) > 0;

  double get discount {
    if (wholesaleStep case final step?) return (price ?? 0) - step.price;
    return (_isCleared
            ? product.clearanceSale?.discountAmount
            : product.discount) ??
        0;
  }

  String? get discountType => wholesaleStep != null
      ? 'flat'
      : _isCleared ? product.clearanceSale?.discountType : product.discountType;

  /// How much is taken off as a share of its price, in whole hundredths. Null where that would be
  /// nothing, or all of it.
  int? get saving {
    final before = price ?? 0;
    if (discount <= 0 || before <= 0) return null;
    final isAShare = discountType == 'percent' || discountType == 'percentage';
    final share = (isAShare ? discount : discount / before * 100).round();
    return share > 0 && share < 100 ? share : null;
  }

  /// The picture of its shade, where the shop has one.
  String? get picture {
    final code = colour?.code;
    if (code == null || code.length < 7) return null;
    return (product.colorImagesFullUrl ?? const [])
        .where((each) =>
            each.color?.toLowerCase() == code.substring(1, 7).toLowerCase())
        .firstOrNull
        ?.imageName
        ?.path;
  }

  /// The one to show of it: of its shade, or else of the product.
  String get photo => picture ?? product.thumbnailFullUrl?.path ?? '';

  /// Whether the customer asked to be told when it is back.
  bool get isWaitedFor {
    if (product.isRestockRequested != 1) return false;
    final hasKinds = (product.colors?.isNotEmpty ?? false) ||
        (product.choiceOptions?.isNotEmpty ?? false);
    return !hasKinds || (product.restockRequestedList?.contains(kind) ?? false);
  }

  /// The line of the basket this very kind is on.
  CartModel? lineIn(List<CartModel> basket) {
    bool isThisKind(CartModel line) {
      if (line.productId != product.id) return false;
      final named = (line.variant ?? '').replaceAll(' ', '');
      if (fileKey case final key?) {
        return named == key.replaceAll(' ', '');
      }
      return named == kind;
    }

    return basket.where(isThisKind).firstOrNull;
  }

  /// How many of it a page begins with: as many as there are in the [basket], or the fewest that
  /// can be ordered.
  int startIn(List<CartModel> basket) => lineIn(basket)?.quantity ?? least;

  CartModelBody get order => CartModelBody(
      productId: product.id,
      variant: colour?.name ?? '',
      color: colour?.code ?? '',
      variation: null,
      quantity: quantity,
      variantKey: fileKey,
      digitalVariantPrice: fileKey == null ? null : price);
}
