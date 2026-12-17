import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Logique pure de la saisie des disponibilites (dates et horaires).
/// Isolee de l'UI pour rester testable.

/// Horaires poses par defaut quand on active un creneau depuis un badge.
class DispoDefaults {
  DispoDefaults._();

  static const startMorning = TimeOfDay(hour: 7, minute: 0);
  static const endMorning = TimeOfDay(hour: 13, minute: 0);
  static const startEvening = TimeOfDay(hour: 13, minute: 0);
  static const endEvening = TimeOfDay(hour: 19, minute: 0);
}

/// Ramene une date a minuit local, sans composante horaire.
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Cle utilisee par l'API et par la map des disponibilites.
String dayKey(DateTime d) => DateFormat('yyyy-MM-dd').format(dayOnly(d));

/// Toutes les dates de [start] a [end] inclus.
///
/// On incremente le quantieme (`DateTime(y, m, d + i)`) plutot que d'ajouter
/// des `Duration(days: 1)` : lors des changements d'heure d'ete, une journee
/// ne fait pas 24 h et l'addition de durees produit des 23h00 / 01h00 qui
/// cassent la comparaison des dates.
List<DateTime> daysBetween(DateTime start, DateTime end) {
  final a = dayOnly(start);
  final b = dayOnly(end);
  if (b.isBefore(a)) return daysBetween(b, a);
  final days = <DateTime>[];
  for (var d = a; !d.isAfter(b); d = DateTime(d.year, d.month, d.day + 1)) {
    days.add(d);
  }
  return days;
}

/// "HH:mm" a partir d'une heure de l'UI. C'est le format attendu par l'API.
String formatApiTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Lit une heure renvoyee par l'API ("07:00", "7:00:00").
TimeOfDay parseApiTime(String value) {
  final parts = value.split(':');
  final h = parts.isEmpty ? 0 : (int.tryParse(parts[0]) ?? 0);
  final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
  return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
}

/// Libelle court "07:00" pour l'affichage.
String labelTime(TimeOfDay t) => formatApiTime(t);
