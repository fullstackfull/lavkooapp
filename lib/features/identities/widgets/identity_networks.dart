import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:url_launcher/url_launcher.dart';

/// Where else somebody is found, each network by its mark. A press leaves the app for it.
class IdentityNetworks extends StatelessWidget {
  const IdentityNetworks(this.networks, {super.key, this.isCentred = false})
      : _isOnCard = false;

  /// The first three, on a card that leads somewhere itself.
  IdentityNetworks.onCard(Identity identity,
      {super.key, this.isCentred = false})
      : networks = identity.showsNetworksOnCard
            ? identity.networks.take(3).toList(growable: false)
            : const [],
        _isOnCard = true;

  final List<IdentityNetwork> networks;
  final bool isCentred;
  final bool _isOnCard;

  /// Drawn with one line as the website draws them.
  static const Map<String, String> _drawn = {
    'instagram':
        '<rect x="3.5" y="3.5" width="17" height="17" rx="5"/><circle cx="12" cy="12" r="4"/><path d="M16.9 7.1v.01"/>',
    'tiktok':
        '<path d="M13.5 3.5v11.8a3.7 3.7 0 1 1-3.7-3.7"/><path d="M13.5 3.5c.3 2.7 2.2 4.6 5 4.9"/>',
    'snapchat':
        '<path d="M12 3.5c2.9 0 4.6 2 4.6 4.8v2.2l1.9.3-1.6 1.7c.7 1.9 1.9 2.9 3.6 3.3-.5 1-1.6 1.2-2.8 1.4l-.5 1.5c-1.9-.3-2.7.2-5.2 1.8-2.5-1.6-3.3-2.1-5.2-1.8l-.5-1.5c-1.2-.2-2.3-.4-2.8-1.4 1.7-.4 2.9-1.4 3.6-3.3l-1.6-1.7 1.9-.3V8.3c0-2.8 1.7-4.8 4.6-4.8z"/>',
    'youtube':
        '<rect x="3" y="5.5" width="18" height="13" rx="4"/><path d="m10.3 9.3 4.7 2.7-4.7 2.7z"/>',
    'x':
        '<path d="M4 4.5h4.3L20 19.5h-4.3z"/><path d="M18.8 4.5 13.1 10.8M10.7 13.4l-5.5 6.1"/>',
    'facebook': '<path d="M13 20.5V9.3a2.8 2.8 0 0 1 2.8-2.8h1.7M9 12.5h7.5"/>',
    'threads':
        '<path d="M17 8.8C16.3 6.5 14.5 5 12 5c-3.6 0-5.3 2.8-5.3 7s1.7 7 5.3 7c2.9 0 5-1.6 5-4 0-4.3-7.7-3.9-7.7-.5 0 1.2 1.1 2 2.4 2 3.3 0 3.2-4.6 1.6-6.5"/>',
    'telegram':
        '<path d="M20.5 4.5 3.5 11.2l5.3 2 2 5.8 3-3.6 4.2 3.1z"/><path d="m8.8 13.2 6.9-4.9"/>',
    'whatsapp':
        '<path d="m4 20 1.2-4A8.3 8.3 0 1 1 8.2 19z"/><path d="M9.4 8.6c-.2 3.4 2.6 6.2 6 6l.4-1.7-1.9-.8-.9.8a5.3 5.3 0 0 1-1.9-1.9l.8-.9-.8-1.9z"/>',
    'pinterest':
        '<circle cx="12" cy="12" r="8.8"/><path d="m10.2 20 2.1-9M8.9 13.2A4.3 4.3 0 1 1 13 15.3c-1.2 0-1.9-.5-2.2-1.1"/>',
    'linkedin':
        '<rect x="3.5" y="3.5" width="17" height="17" rx="3.5"/><path d="M8 11v5.5M8 7.6v.01M12 16.5V11M12 13.3a2.3 2.3 0 0 1 4.6 0v3.2"/>',
  };

  @override
  Widget build(BuildContext context) {
    if (networks.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: _isOnCard ? 4 : 16),
      child: Wrap(
        spacing: _isOnCard ? 0 : 6,
        runSpacing: 4,
        alignment: isCentred ? WrapAlignment.center : WrapAlignment.start,
        children: [for (final one in networks) _mark(context, one)],
      ),
    );
  }

  Widget _mark(BuildContext context, IdentityNetwork one) {
    final look = LavkooLook.of(context);
    final color = look.palette.text;
    final lines = _drawn[one.network];

    return IconButton(
      tooltip: one.name,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      padding: EdgeInsets.zero,
      onPressed: () => unawaited(launchUrl(Uri.parse(one.address),
              mode: LaunchMode.externalApplication)
          .catchError((_) => false)),
      icon: Container(
        width: _isOnCard ? 34 : 44,
        height: _isOnCard ? 34 : 44,
        alignment: Alignment.center,
        decoration:
            BoxDecoration(shape: BoxShape.circle, color: look.garden.fill),
        child: lines == null
            ? Icon(Icons.link_rounded, size: 20, color: color)
            : SvgPicture.string(
                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" '
                'stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">$lines</svg>',
                width: _isOnCard ? 18 : 21,
                height: _isOnCard ? 18 : 21,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
      ),
    );
  }
}
