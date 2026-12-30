import 'package:flutter/foundation.dart';

/// [address] as a build of the store asks for it: over https, also when the shop still has a picture written down with http. An address of
/// a developer's own table or network stays as it is, and a debug build asks for what it is told.
String onlyHttps(String address, {bool isStore = kReleaseMode}) {
  if (!isStore || !address.toLowerCase().startsWith('http://')) return address;

  final String? host = Uri.tryParse(address)?.host;
  return host == null || _isNearby.hasMatch(host)
      ? address
      : 'https://${address.substring('http://'.length)}';
}

/// This phone, a private network, or a name without a dot, none of which can hold a certificate of its own.
final RegExp _isNearby = RegExp(
    r'^(localhost|[^.]+|.+\.local|127(\.\d+){3}|10(\.\d+){3}|192\.168(\.\d+){2}|172\.(1[6-9]|2\d|3[01])(\.\d+){2})$');
