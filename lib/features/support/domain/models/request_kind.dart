import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// What a request can be about.
enum RequestKind {
  shop('Website problem', 'website_problem', LavkooScene.candleOut),
  partner('Partner request', 'partner_request', LavkooScene.rings),
  complaint('Complaint', 'complaint', LavkooScene.megaphone),
  question('Info Inquiry', 'info_inquiry', LavkooScene.searchNone);

  const RequestKind(this.sent, this.words, this.scene);

  /// As the shop's own side writes it.
  final String sent;

  /// The key of its name.
  final String words;
  final LavkooScene scene;

  static RequestKind? of(String? sent) {
    for (final kind in values) {
      if (kind.sent.toLowerCase() == sent?.trim().toLowerCase()) return kind;
    }
    return null;
  }
}
