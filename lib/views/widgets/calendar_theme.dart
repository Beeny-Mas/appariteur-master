import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../util/app_theme.dart';

/// Style commun aux calendriers de l'application (disponibilites et planning).
///
/// Les deux ecrans partagent la meme carte, le meme entete, les memes cases
/// arrondies et la meme hauteur de ligne : un changement fait ici se voit des
/// deux cotes, et les deux calendriers ne peuvent plus diverger.

/// Forme des cases. table_calendar anime le passage d'une decoration a
/// l'autre (AnimatedContainer + DecorationTween) : toutes les decorations
/// doivent rester dans la meme famille, sinon l'interpolation d'un cercle vers
/// un rectangle arrondi leve une assertion. On n'utilise donc que des
/// BoxDecoration a borderRadius, jamais de BoxShape.circle.
final BoxDecoration kCalendarCellShape = BoxDecoration(
  borderRadius: BorderRadius.circular(12),
);

/// Carte blanche qui entoure le calendrier (et les cartes voisines).
BoxDecoration get kCalendarCardDecoration => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withOpacity(0.06),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    );

/// Hauteur d'une case : de la place pour le numero du jour ET les pastilles
/// (badges M / S des disponibilites, compteur de missions du planning).
const double kCalendarRowHeight = 62;
const double kCalendarDaysOfWeekHeight = 24;

const HeaderStyle kCalendarHeaderStyle = HeaderStyle(
  titleCentered: true,
  formatButtonVisible: false,
  leftChevronIcon: Icon(Icons.chevron_left, color: AppColors.primary),
  rightChevronIcon: Icon(Icons.chevron_right, color: AppColors.primary),
  headerPadding: EdgeInsets.symmetric(vertical: 6),
  titleTextStyle: TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  ),
);

const DaysOfWeekStyle kCalendarDaysOfWeekStyle = DaysOfWeekStyle(
  weekdayStyle: TextStyle(
      fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted),
  weekendStyle: TextStyle(
      fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted),
);

/// Style des cases, identique pour les deux ecrans.
CalendarStyle buildCalendarStyle() => CalendarStyle(
      outsideDaysVisible: false,
      cellMargin: const EdgeInsets.all(2),
      cellAlignment: Alignment.topCenter,
      cellPadding: const EdgeInsets.only(top: 6),
      defaultDecoration: kCalendarCellShape,
      weekendDecoration: kCalendarCellShape,
      outsideDecoration: kCalendarCellShape,
      disabledDecoration: kCalendarCellShape,
      holidayDecoration: kCalendarCellShape,
      defaultTextStyle: const TextStyle(
          fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      weekendTextStyle: const TextStyle(
          fontWeight: FontWeight.w600, color: AppColors.textMuted),
      todayTextStyle: const TextStyle(
          fontWeight: FontWeight.w800, color: AppColors.primary),
      todayDecoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.08),
        border: Border.all(color: AppColors.primary.withOpacity(0.55)),
        borderRadius: BorderRadius.circular(12),
      ),
      selectedDecoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      selectedTextStyle:
          const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
      rangeStartDecoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      rangeEndDecoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      rangeStartTextStyle:
          const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
      rangeEndTextStyle:
          const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
      withinRangeDecoration: kCalendarCellShape,
      withinRangeTextStyle: const TextStyle(
          color: AppColors.primary, fontWeight: FontWeight.w700),
      rangeHighlightColor: AppColors.primary.withOpacity(0.10),
      canMarkersOverflow: false,
    );
