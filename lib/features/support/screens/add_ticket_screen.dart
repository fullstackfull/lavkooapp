import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_group.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/domain/models/request_kind.dart';
import 'package:syriapharmacy/features/support/domain/models/support_ticket_body.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A new request: what it is about stands on a shelf, and under it what happened is told.
class AddTicketScreen extends StatefulWidget {
  final int categoryIndex;
  const AddTicketScreen({super.key, required this.categoryIndex});

  @override
  AddTicketScreenState createState() => AddTicketScreenState();
}

class AddTicketScreenState extends State<AddTicketScreen> {
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final FocusNode _subjectNode = FocusNode();
  final FocusNode _descriptionNode = FocusNode();
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late RequestKind _kind = RequestKind
      .values[widget.categoryIndex.clamp(0, RequestKind.values.length - 1)];
  bool _asksHowUrgent = false;

  @override
  void initState() {
    super.initState();
    context.read<SupportTicketController>().setInitialSelectedPriority();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _subjectNode.dispose();
    _descriptionNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final support = context.watch<SupportTicketController>();

    return LavkooPage(
      title: getTranslated('add_new_ticket', context)!,
      bottom: LavkooActionBar(
        child: CustomButton(
            isLoading: support.isLoading,
            buttonText: getTranslated('submit', context),
            onTap: () => _send(support)),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Form(
            key: _form,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LavkooHeading(getTranslated('what_is_it_about', context)!),
                  _shelf(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 26, 16, 0),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _howUrgent(support),
                          _whatHappened(),
                          _pictures(support),
                        ]),
                  ),
                ]),
          ),
        ),
      ],
    );
  }

  Widget _shelf() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final kind in RequestKind.values)
            Expanded(
              child: _OnTheShelf(
                  kind: kind,
                  isChosen: kind == _kind,
                  onTap: () {
                    LavkooTouch.selection();
                    setState(() => _kind = kind);
                  }),
            ),
        ]),
      );

  Widget _howUrgent(SupportTicketController support) {
    final isMissing = _asksHowUrgent && support.selectedPriorityIndex < 0;

    return LavkooFieldGroup(
      getTranslated('how_urgent_is_it', context)!,
      children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final (index, priority)
              in support.priority.indexed.toList().reversed)
            LavkooChip(getTranslated(priority, context)!,
                isOn: index == support.selectedPriorityIndex,
                onTap: () => support.setSelectedPriority(index)),
        ]),
        if (isMissing)
          Text(getTranslated('priority_is_required', context)!,
              style: textMedium.copyWith(
                  fontSize: 13.5,
                  height: 1.5,
                  color: LavkooLook.of(context).palette.error)),
      ],
    );
  }

  Widget _whatHappened() => LavkooFieldGroup(
        getTranslated('your_request', context)!,
        children: [
          CustomTextFieldWidget(
              controller: _subjectController,
              focusNode: _subjectNode,
              nextFocus: _descriptionNode,
              required: true,
              inputAction: TextInputAction.next,
              capitalization: TextCapitalization.sentences,
              labelText: getTranslated('subject', context),
              hintText: getTranslated('write_your_subject', context),
              validator: (words) => ValidateCheck.validateEmptyText(
                  words, 'subject_is_required')),
          CustomTextFieldWidget(
              controller: _descriptionController,
              focusNode: _descriptionNode,
              required: true,
              inputAction: TextInputAction.newline,
              inputType: TextInputType.multiline,
              capitalization: TextCapitalization.sentences,
              maxLines: 5,
              labelText: getTranslated('description', context),
              hintText: getTranslated('issue_description', context),
              validator: (words) => ValidateCheck.validateEmptyText(
                  words, 'description_is_required')),
        ],
      );

  Widget _pictures(SupportTicketController support) => LavkooFieldGroup(
        getTranslated('pictures_that_help', context)!,
        children: [
          LavkooPictures(
            onAdd: () => support.pickMultipleImage(false),
            children: [
              for (final (index, photo)
                  in support.pickedImageFileStored.indexed)
                TalkPicture(
                    onRemove: () =>
                        support.pickMultipleImage(true, index: index),
                    child: Image.file(File(photo.path), fit: BoxFit.cover)),
            ],
          ),
          // Support takes the same photos as a return does.
          const MediaGuidanceWidget(of: 'refund_photo'),
        ],
      );

  void _send(SupportTicketController support) {
    final isWritten = _form.currentState?.validate() ?? false;
    setState(() => _asksHowUrgent = true);
    if (!isWritten || support.selectedPriorityIndex < 0) return;

    support.createSupportTicket(SupportTicketBody(
        _kind.sent,
        _subjectController.text,
        _descriptionController.text,
        support.selectedPriorityEn));
  }
}

class _OnTheShelf extends StatelessWidget {
  const _OnTheShelf(
      {required this.kind, required this.isChosen, required this.onTap});

  final RequestKind kind;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final name = getTranslated(kind.words, context)!;

    return LavkooPress(
      onTap: onTap,
      outline: const NicheOutline(),
      isSelected: isChosen,
      label: name,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(children: [
            LavkooNiche(
                width: 72,
                height: 88,
                isChosen: isChosen,
                child: Center(child: LavkooStill(kind.scene, size: 58))),
            const SizedBox(height: 8),
            Text(name,
                textAlign: TextAlign.center,
                style: (isChosen ? tajawalHeavy : textMedium).copyWith(
                    fontSize: 13.5,
                    height: 1.35,
                    color:
                        isChosen ? look.palette.text : look.palette.mutedText)),
          ]),
        ),
      ),
    );
  }
}
