import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';

class _PromiseEntry {
  final String label;
  final String? networkImageUrl;

  const _PromiseEntry({
    required this.label,
    this.networkImageUrl,
  });
}

class PromiseWidget extends StatelessWidget {
  const PromiseWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final splashController =
        Provider.of<SplashController>(context, listen: false);
    final List<CompanyReliability>? reliabilityData =
        splashController.configModel?.companyReliability;
    List<_PromiseEntry> entries = [];

    if (reliabilityData != null && reliabilityData.isNotEmpty) {
      entries = reliabilityData
          .where((item) => item.status == 1)
          .map(
            (item) => _PromiseEntry(
                label: item.title ?? '',
                networkImageUrl: item.imageFullUrl?.path),
          )
          .toList();
    }

    if (entries.isEmpty) {
      return const SizedBox();
    }

    final isRow = entries.length <= 3;
    final tiles = [
      for (final entry in entries)
        isRow
            ? Expanded(child: PromiseItem(entry: entry))
            : SizedBox(width: 118, child: PromiseItem(entry: entry)),
    ];

    return LavkooPanel(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: isRow
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: tiles)
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: tiles)),
    );
  }
}

class PromiseItem extends StatelessWidget {
  final _PromiseEntry entry;

  const PromiseItem({super.key, required this.entry});

  static const double iconSize = 26;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final url = entry.networkImageUrl ?? '';
    final blank =
        Icon(Icons.verified_outlined, size: iconSize, color: palette.primary);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: palette.surfaceAlt, borderRadius: look.innerCorners),
          child: url.isEmpty
              ? blank
              : Image.network(url,
                  width: iconSize,
                  height: iconSize,
                  fit: BoxFit.contain,
                  color: palette.primary,
                  errorBuilder: (_, __, ___) => blank),
        ),
        const SizedBox(height: 8),
        Text(entry.label,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textMedium.copyWith(
                fontSize: 12.5, height: 1.45, color: palette.text)),
      ]),
    );
  }
}
