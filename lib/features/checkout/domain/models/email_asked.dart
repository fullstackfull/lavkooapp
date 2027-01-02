/// The e-mail address the market of this storefront asks for before one pays, as the shop answered it. The app knows no country that asks.
class EmailAsked {
  const EmailAsked(
      {required this.forEveryWay,
      this.gateways = const <String>{},
      this.known});

  final bool forEveryWay;

  /// The ways that need it, where not every one does.
  final Set<String> gateways;

  /// The address on record: it is told and not asked for.
  final String? known;

  static EmailAsked? fromJson(dynamic told) => told is Map
      ? EmailAsked(
          forEveryWay: told['for_every_way'] == true,
          gateways: <String>{
            for (final dynamic way in told['gateways'] as List? ?? const [])
              '$way'
          },
          known: '${told['known'] ?? ''}'.isEmpty ? null : '${told['known']}',
        )
      : null;

  /// Whether paying by [way] needs it. Null where no way is chosen yet.
  bool isFor(String? way) => forEveryWay || gateways.contains(way);

  /// What is wrong with what was written, by its key in the words of the app. Whether the address exists is the shop's to say.
  static String? faultOf(String written) => written.isEmpty
      ? 'email_is_required'
      : RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(written)
          ? null
          : 'enter_valid_email_address';
}
