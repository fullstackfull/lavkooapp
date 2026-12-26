import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:provider/provider.dart';

class RefundImageSelectionWidget extends StatelessWidget {
  const RefundImageSelectionWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final refundProvider = context.watch<RefundController>();

    return LavkooPictures(
      onAdd: () => refundProvider.pickRefundImage(false),
      children: [
        for (final (index, picture) in refundProvider.refundImage.indexed)
          TalkPicture(
            onRemove: () => refundProvider.removeRefundImage(index),
            child: Image.file(File(picture!.path), fit: BoxFit.cover),
          ),
      ],
    );
  }
}
