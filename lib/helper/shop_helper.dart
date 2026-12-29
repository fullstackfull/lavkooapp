import 'package:flutter/cupertino.dart';
import 'package:syriapharmacy/features/shop/domain/enums/vacation_duration_type.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class ShopHelper {
  static bool isVacationActive(
    BuildContext context, {
    required DateTime? startDate,
    required DateTime? endDate,
    required VacationDurationType? vacationDurationType,
    required bool? vacationStatus,
    required bool isInHouseSeller,
  }) {
    final now = DateTime.now();

    if (isInHouseSeller) {
      return _checkInHouseVacation(context, now);
    } else {
      return _checkSellerVacation(
        startDate: startDate,
        endDate: endDate,
        currentDate: now,
        vacationDurationType: vacationDurationType,
        vacationStatus: vacationStatus,
      );
    }
  }

  static bool _checkInHouseVacation(
      BuildContext context, DateTime currentDate) {
    try {
      final configModel =
          Provider.of<SplashController>(context, listen: false).configModel;

      if (!(configModel?.inhouseVacationAdd?.status ?? false)) return false;

      if (configModel?.inhouseVacationAdd?.vacationDurationType ==
          VacationDurationType.untilChange) {
        return true;
      }

      if (configModel?.inhouseVacationAdd?.vacationStartDate == null ||
          configModel?.inhouseVacationAdd?.vacationEndDate == null) {
        return false;
      }

      return currentDate
              .isAfter(configModel!.inhouseVacationAdd!.vacationStartDate!) &&
          currentDate
              .isBefore(configModel.inhouseVacationAdd!.vacationEndDate!);
    } catch (e) {
      debugPrint('Error checking in-house vacation: $e');
      return false;
    }
  }

  static bool _checkSellerVacation(
      {required DateTime? startDate,
      required DateTime? endDate,
      required DateTime currentDate,
      required VacationDurationType? vacationDurationType,
      required bool? vacationStatus}) {
    try {
      // Check normal vacation period
      if (!(vacationStatus ?? false)) return false;

      if (vacationDurationType == VacationDurationType.untilChange ||
          vacationDurationType == null) {
        return true;
      }
      if (startDate == null || endDate == null) return false;

      return currentDate.isAfter(startDate) && currentDate.isBefore(endDate);
    } catch (e) {
      debugPrint('Error checking seller vacation: $e');
      return false;
    }
  }

  /// What stands on the door of a shop that is shut now, with the day it comes back where it named one. Null for a shop that is open.
  static String? shutWords(
    BuildContext context, {
    required bool isClosed,
    required bool isAway,
    required DateTime? until,
    required VacationDurationType? vacationDurationType,
    required bool isInHouseSeller,
  }) {
    if (isClosed) return getTranslated('temporary_closed', context);
    if (!isAway) return null;

    final own = isInHouseSeller
        ? context.read<SplashController>().configModel?.inhouseVacationAdd
        : null;
    final comesBack = own == null ? until : own.vacationEndDate;
    final hasADay =
        (own == null ? vacationDurationType : own.vacationDurationType) !=
            VacationDurationType.untilChange;

    return hasADay && comesBack != null
        ? getTranslated('away_until', context)
            ?.replaceFirst('{day}', DateConverter.dayOf(comesBack))
        : getTranslated('close_for_now', context);
  }
}
