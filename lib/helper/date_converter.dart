import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:intl/intl.dart';

class DateConverter {
  /// A date as it is read in the language of the app, with the digits its prices are written with.
  static DateFormat _written(String pattern) {
    final context = Get.context;
    final language = context == null
        ? null
        : Localizations.maybeLocaleOf(context)?.languageCode;

    return language != null && DateFormat.localeExists(language)
        ? (DateFormat(pattern, language)..useNativeDigits = false)
        : DateFormat(pattern);
  }

  /// The day alone, with its year when it is not this one.
  static String dayOf(DateTime moment) {
    final day = moment.toLocal();
    return _written(day.year == DateTime.now().year
            ? 'EEEE d MMMM'
            : 'EEEE d MMMM yyyy')
        .format(day);
  }

  static String monthOf(DateTime moment) {
    final day = moment.toLocal();
    return _written(day.year == DateTime.now().year ? 'MMM' : 'MMM yyyy')
        .format(day);
  }

  static String monthAndYearOf(DateTime moment) =>
      _written('MMMM yyyy').format(moment.toLocal());

  /// The hour, which no line ever parts from its half of the day.
  static String timeOf(DateTime moment) =>
      _written('h:mm a').format(moment.toLocal()).replaceAll(' ', '\u00A0');

  static String dayAndMonthOf(DateTime moment) =>
      _written('d MMM').format(moment.toLocal());

  /// The day and the hour as short as they can be told, where the year goes without saying.
  static String shortMomentOf(DateTime moment) =>
      _written('d MMM h:mm a').format(moment.toLocal());

  /// Until when something lasts that is over at [end]: the day alone where that is midnight, which nobody counts to the day that begins
  /// then, and else the day and the time.
  static String untilOf(DateTime end) {
    final moment = end.toLocal();
    return moment.hour == 0 && moment.minute == 0
        ? dayOf(moment.subtract(const Duration(minutes: 1)))
        : '${dayOf(moment)} ${timeOf(moment)}';
  }

  /// A moment the shop names in UTC, as the clock of the reader shows it; what cannot be read is left as it was written.
  static String ofUtc(String written) {
    final moment = DateTime.tryParse('${written.trim()}Z');
    return moment == null ? written : '${dayOf(moment)} ${timeOf(moment)}';
  }

  static String formatDate(DateTime dateTime) {
    return DateFormat('yyyy-MM-dd hh:mm:ss').format(dateTime);
  }

  static String estimatedDate(DateTime dateTime) {
    return _written('d MMM yyyy').format(dateTime);
  }

  static DateTime convertStringToDatetime(String dateTime) {
    return DateFormat("yyyy-MM-dd hh:mm:ss").parse(dateTime);
  }

  static String dateStringMonthYear(DateTime? dateTime) {
    return _written('d MMM,y').format(dateTime!);
  }

  static DateTime isoStringToLocalDate(String dateTime) {
    return DateFormat('yyyy-MM-ddTHH:mm:ss.SSS')
        .parse(dateTime, true)
        .toLocal();
  }

  static String localDateToIsoStringAMPM(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy').format(dateTime.toLocal());
  }

  static String supportTicketDateFormat(DateTime dateTime) {
    return _written('h:mm a dd MMM,yyyy').format(dateTime.toLocal());
  }

  static String localDateToIsoStringAMPMOrder(DateTime dateTime) {
    return _written('dd MMM yyyy, h:mm a ').format(dateTime.toLocal());
  }

  static String isoStringToLocalTimeOnly(String dateTime) {
    return DateFormat('HH:mm').format(isoStringToLocalDate(dateTime));
  }

  static String getLocalTimeWithAMPM(String dateTime) {
    return _written('hh:mm a ').format(isoStringToLocalDate(dateTime));
  }

  static String isoStringToLocalDateOnly(String dateTime) {
    return DateFormat('dd:MM:yy').format(isoStringToLocalDate(dateTime));
  }

  static String localDateToIsoString(DateTime dateTime) {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime.toLocal());
  }

  static String isoStringToLocalDateAndTime(String dateTime) {
    return _written('dd-MMM-yyyy hh:mm a')
        .format(isoStringToLocalDate(dateTime));
  }

  static String isoStringToLocalDateAndTimeConversation(String dateTime) {
    return _written('dd MMM yyyy, ${_timeFormatter()}')
        .format(isoUtcStringToLocalDate(dateTime));
  }

  static DateTime isoUtcStringToLocalDate(String dateTime) {
    return DateFormat('yyyy-MM-ddTHH:mm:ss.SSS')
        .parse(dateTime, true)
        .toLocal();
  }

  static String dateFormatForWalletBonus(String dateTime) {
    return _written('dd MMM, yyyy').format(isoStringToLocalDate(dateTime));
  }

  static String dateTimeStringToDateTime(String dateTime) {
    return _written('dd MMM, yyyy')
        .format(DateFormat('yyyy-MM-ddTHH:mm:ss').parse(dateTime));
  }

  static String dateTimeStringToDateAndTime(String dateTime) {
    return _written('d MMM yyyy, h:mm a')
        .format(DateFormat('yyyy-MM-ddTHH:mm:ss').parse(dateTime));
  }

  static String dateTimeStringToMonthDateAndTime(String dateTime) {
    return _written('MMMM d, yyyy')
        .format(DateFormat('yyyy-MM-ddTHH:mm:ss').parse(dateTime));
  }

  static String refundDateTime(String dateTime) {
    return _written('dd MMM yyyy')
        .format(DateFormat('yyyy-MM-ddTHH:mm:ss').parse(dateTime));
  }

  static String estimatedDateYear(DateTime dateTime) {
    return DateFormat('dd-MM-yyyy').format(dateTime);
  }

  static String inboxLocalDateToIsoStringAMPM(DateTime dateTime) {
    return _written('${_timeFormatter()} | dd-MMM-yyyy ')
        .format(dateTime.toLocal());
  }

  static DateTime isoUtcStringToLocalTimeOnly(String dateTime) {
    return DateFormat('yyyy-MM-ddTHH:mm:ss.SSS')
        .parse(dateTime, true)
        .toLocal();
  }

  static String convertStringTimeToDate(DateTime time) {
    return _written('EEE, ${_timeFormatter()}').format(time.toLocal());
  }

  static String convertStringTimeToDateChatting(DateTime time) {
    return _written('EEE, ${_timeFormatter()}').format(time.toLocal());
  }

  static String convert24HourTimeTo12HourTimeWithDay(
      DateTime time, bool isToday) {
    if (isToday) {
      return "${getTranslated('today_at', Get.context!)} ${_written(_timeFormatter()).format(time)}";
    } else {
      return "${getTranslated('yesterday_at', Get.context!)} ${_written(_timeFormatter()).format(time)}";
    }
  }

  static String convert24HourTimeTo12HourTime(DateTime time) {
    return _written(_timeFormatter()).format(time);
  }

  // static String _timeFormatter() {
  //   return '24';
  // }

  static String _timeFormatter() {
    return 'hh:mm a';
  }

  static String customTime(DateTime dateTime) {
    DateTime now = DateTime.now();
    DateTime justNow = now.subtract(const Duration(minutes: 1));
    DateTime localDateTime = dateTime.toLocal();

    if (!localDateTime.difference(justNow).isNegative) {
      return 'just now';
    }

    String roughTimeString = _written('jm').format(dateTime);

    if (localDateTime.day == now.day &&
        localDateTime.month == now.month &&
        localDateTime.year == now.year) {
      return roughTimeString;
    }

    DateTime yesterday = now.subtract(const Duration(days: 1));

    if (localDateTime.day == yesterday.day &&
        localDateTime.month == now.month &&
        localDateTime.year == now.year) {
      return 'yesterday';
    }

    if (now.difference(localDateTime).inDays < 4) {
      String weekday = _written('EEEE').format(dateTime.toLocal());

      return weekday;
    }

    return localDateToIsoStringAMPM(dateTime);
  }

  static String compareDates(String inputDate) {
    DateTime currentDate = DateTime.now();
    DateTime parsedDate = DateTime.parse(inputDate).toLocal();

    Duration difference = currentDate.difference(parsedDate);
    int hoursDifference = difference.inHours;
    int daysDifference = difference.inDays;

    if (hoursDifference < 1) {
      return _written('hh:mm a').format(parsedDate);
    } else if (hoursDifference >= 1 && hoursDifference <= 23) {
      return countedWords(Get.context!, hoursDifference, 'hours_ago');
    } else if (daysDifference == 1) {
      return '${getTranslated("yesterday", Get.context!)}';
    } else if (daysDifference >= 2 && daysDifference <= 7) {
      return countedWords(Get.context!, daysDifference, 'days_ago');
    } else {
      return dayOf(parsedDate);
    }
  }

  static int countDays(DateTime? dateTime) {
    final startDate = dateTime!;
    final endDate = DateTime.now();
    final difference = endDate.difference(startDate).inDays;
    return difference;
  }

  static String getRelativeDateStatus(String inputDate, BuildContext context) {
    try {
      final parsedDate = DateTime.parse(inputDate).toLocal();
      final currentDate = DateTime.now();
      final normalizedParsedDate =
          DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
      final normalizedCurrentDate =
          DateTime(currentDate.year, currentDate.month, currentDate.day);
      final difference =
          normalizedCurrentDate.difference(normalizedParsedDate).inDays;

      if (difference == 0) {
        return getTranslated("today", context) ?? '';
      } else if (difference == 1) {
        return getTranslated("yesterday", context) ?? '';
      } else {
        return dayOf(parsedDate);
      }
    } catch (e) {
      return getTranslated("invalid_date", context) ??
          ''; // Localized "Invalid date"
    }
  }

  static String durationDateTime(DateTime dateTime) =>
      DateFormat('MM/dd/yyyy hh:mm:ss a').format(dateTime);
  static DateTime? convertDurationDateTimeFromString(String? dateTime) =>
      DateFormat('MM/dd/yyyy hh:mm:ss a').tryParse(dateTime ?? '');
}
