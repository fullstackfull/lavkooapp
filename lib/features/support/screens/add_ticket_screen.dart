import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/common/basewidget/custom_asset_image_widget.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/domain/models/support_ticket_body.dart';
import 'package:syriapharmacy/features/support/widgets/priority_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/support/widgets/support_ticket_type_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:provider/provider.dart';

class AddTicketScreen extends StatefulWidget {
  final TicketModel ticketModel;
  final int categoryIndex;
  const AddTicketScreen(
      {super.key, required this.ticketModel, required this.categoryIndex});

  @override
  AddTicketScreenState createState() => AddTicketScreenState();
}

class AddTicketScreenState extends State<AddTicketScreen> {
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final FocusNode _subjectNode = FocusNode();
  final FocusNode _descriptionNode = FocusNode();
  final List<String> categories = [
    'Website problem',
    'Partner request',
    'Complaint',
    'Info Inquiry'
  ];

  @override
  void initState() {
    super.initState();
    Provider.of<SupportTicketController>(context, listen: false)
        .setInitialSelectedPriority();
  }

  @override
  Widget build(BuildContext context) {
    final support = context.watch<SupportTicketController>();
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return LavkooPage(
      title: getTranslated('add_new_ticket', context) ?? '',
      subtitle: getTranslated(widget.ticketModel.title, context),
      bottom: LavkooActionBar(
        child: CustomButton(
            isLoading: support.isLoading,
            buttonText: getTranslated('submit', context),
            onTap: () => _send(support)),
      ),
      slivers: [
        SliverToBoxAdapter(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LavkooPanel(
              padding: EdgeInsets.zero,
              child: LavkooRow(
                title: getTranslated('priority', context)!,
                picture: CustomAssetImageWidget(widget.ticketModel.icon,
                    width: 24, height: 24, fit: BoxFit.contain),
                value: support.selectedPriority,
                onTap: () => showModalBottomSheet(
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    context: context,
                    builder: (_) => const PriorityBottomSheetWidget()),
              ),
            ),
            LavkooPanel(
              child: Column(children: [
                CustomTextFieldWidget(
                    focusNode: _subjectNode,
                    nextFocus: _descriptionNode,
                    required: true,
                    inputAction: TextInputAction.next,
                    labelText: '${getTranslated('subject', context)}',
                    hintText: getTranslated('write_your_subject', context),
                    controller: _subjectController),
                const SizedBox(height: 18),
                CustomTextFieldWidget(
                    required: true,
                    focusNode: _descriptionNode,
                    inputAction: TextInputAction.newline,
                    hintText: getTranslated('issue_description', context),
                    inputType: TextInputType.multiline,
                    controller: _descriptionController,
                    labelText: '${getTranslated('description', context)}',
                    maxLines: 5),
              ]),
            ),
            LavkooPanel(
              title: getTranslated('images', context),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      for (final (index, photo)
                          in support.pickedImageFileStored.indexed)
                        TalkPicture(
                            onRemove: () =>
                                support.pickMultipleImage(true, index: index),
                            child: Image.file(File(photo.path),
                                fit: BoxFit.cover)),
                      Semantics(
                        button: true,
                        label: getTranslated('attachment', context),
                        child: InkWell(
                          onTap: () => support.pickMultipleImage(false),
                          borderRadius: look.innerCorners,
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                                color: palette.surfaceAlt,
                                borderRadius: look.innerCorners,
                                border: Border.all(color: palette.border)),
                            child: Icon(Icons.add_photo_alternate_outlined,
                                color: palette.primary),
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    // Support takes the same photos as a return does.
                    const MediaGuidanceWidget(of: 'refund_photo'),
                  ]),
            ),
          ]),
        ),
      ],
    );
  }

  void _send(SupportTicketController supportTicketProvider) {
    if (_subjectController.text.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('subject_is_required', context), context,
          snackBarType: SnackBarType.warning);
    } else if (_descriptionController.text.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('description_is_required', context), context,
          snackBarType: SnackBarType.warning);
    } else if (supportTicketProvider.selectedPriorityIndex == -1) {
      showCustomSnackBarWidget(
          getTranslated('priority_is_required', context), context,
          snackBarType: SnackBarType.warning);
    } else {
      SupportTicketBody supportTicketModel = SupportTicketBody(
          categories[widget.categoryIndex],
          _subjectController.text,
          _descriptionController.text,
          supportTicketProvider.selectedPriorityEn);

      supportTicketProvider.createSupportTicket(supportTicketModel);
    }
  }
}
