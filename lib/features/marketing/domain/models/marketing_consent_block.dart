/// What the server says to ask the customer about marketing, and what to call the answer (A2-13).
///
/// `MarketingConsentChoice::apiAsk()` adds a `marketing_consent` block to `GET /api/v1/config` once the shop asks on its forms: the
/// purpose it asks about, the channels in the order to show them, and -- the part this app must never invent -- the FIELD NAME to post
/// for each channel. The block is absent entirely while the consent gate or the forms switch is off, which is every shop today, so a
/// shop that sends none is read exactly as it is read now and no box is drawn anywhere.
///
/// **Why the field names come from the server.** The endpoints that file the answer read `marketing_consent_<channel>`, and an app that
/// guessed `marketing_email` would show a box, send a field nobody reads and record nothing -- a consent screen that does nothing is
/// worse than no screen, because the customer believes they have answered. The same reasoning as
/// [StorefrontMoneyBlock]: where the server sends the rule, the server's rule wins.
class MarketingConsentBlock {
  const MarketingConsentBlock({
    required this.purpose,
    required this.channels,
    required this.fields,
  });

  /// What the shop asks about -- one purpose a customer can understand, which the server names (`newsletter` today).
  final String purpose;

  /// The channels to ask about, in the order the shop listed them. Never empty: a block that named none is read as no block.
  final List<String> channels;

  /// The field to post per channel, as the server named it. Every channel of [channels] has one.
  final Map<String, String> fields;

  /// The field name for [channel], or null for a channel this block does not carry -- which a screen must treat as "do not ask", never
  /// as a name to make up.
  String? fieldFor(String channel) => fields[channel.trim().toLowerCase()];

  /// Reads the block out of a config answer, or null for anything that is not one.
  ///
  /// Total and never throwing, for the same reason the money block is: the answer is the shop's, and one this app cannot read must leave
  /// the forms exactly as they are rather than fail. A channel with no field name is left out, because a box whose answer cannot be
  /// posted is a box that lies.
  static MarketingConsentBlock? fromJson(Object? json) {
    if (json is! Map || json['ask'] != true) {
      return null;
    }

    final Object? fields = json['fields'];
    if (fields is! Map) {
      return null;
    }

    final List<String> channels = <String>[];
    final Map<String, String> named = <String, String>{};

    for (final Object? channel in json['channels'] is List
        ? json['channels'] as List<Object?>
        : const <Object?>[]) {
      final String code = '${channel ?? ''}'.trim().toLowerCase();
      final String field = '${fields[code] ?? ''}'.trim();

      if (code.isEmpty || field.isEmpty || named.containsKey(code)) {
        continue;
      }

      channels.add(code);
      named[code] = field;
    }

    if (channels.isEmpty) {
      return null;
    }

    return MarketingConsentBlock(
      purpose: '${json['purpose'] ?? ''}'.trim(),
      channels: List<String>.unmodifiable(channels),
      fields: Map<String, String>.unmodifiable(named),
    );
  }

  /// The answer to post for [ticked]: the server's own field names, with `1` for a channel the customer ticked and `0` for one they did
  /// not.
  ///
  /// `0` and not an absent field, because the two mean different things on the ACCOUNT page: a channel the customer unticked is a
  /// withdrawal they have just decided, and leaving it out would read as silence. At REGISTRATION the server treats both the same way --
  /// an untouched box is not a decision -- so sending it there is harmless and keeps one shape for both screens.
  Map<String, String> answer(Set<String> ticked) => <String, String>{
        for (final String channel in channels)
          fields[channel]!: ticked.contains(channel) ? '1' : '0',
      };

  /// What the customer HOLDS now, out of the profile answer's own `marketing_consent` map, for the account page to show ticked.
  ///
  /// The held state and not the last decision: the server answers false for a channel granted and then withdrawn, which is what a box
  /// must show. Anything that is not a map of booleans is read as nothing held.
  static Set<String> heldFromJson(Object? json) {
    if (json is! Map) {
      return const <String>{};
    }

    final Set<String> held = <String>{};

    json.forEach((Object? channel, Object? isHeld) {
      if (isHeld == true) {
        held.add('${channel ?? ''}'.trim().toLowerCase());
      }
    });

    return held;
  }
}
