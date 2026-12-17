import 'package:flutter/material.dart';

import '../../util/app_theme.dart';

/// Fond de page et style cartes type « bulletins de salaire » (liste moderne).
class DocListTheme {
  static const Color pageBackground = Color(0xFFF1F4F8);
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color actionButtonBg = Color(0xFFF1F5F9);
  static const Color countPillBg = Color(0xFFE8ECF2);
  static const Color countPillFg = Color(0xFF475569);
  static const Color badgeAvailableBg = Color(0xFFD1FAE5);
  static const Color badgeAvailableFg = Color(0xFF065F46);
  static const Color dateBoxAccent = Color(0xFF93C5FD);

  static const double cardRadius = 12;
  static const double dateBoxRadius = 8;
}

/// En-tête de section : titre + pastille de comptage (texte libre, ex. « 3 fiches »).
class DocListSectionHeader extends StatelessWidget {
  const DocListSectionHeader({
    super.key,
    required this.title,
    required this.countBadgeText,
  });

  final String title;
  final String countBadgeText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    letterSpacing: -0.3,
                  ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: DocListTheme.countPillBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              countBadgeText,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: DocListTheme.countPillFg,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastille « DISPONIBLE ».
class DocAvailableBadge extends StatelessWidget {
  const DocAvailableBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: DocListTheme.badgeAvailableBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'DISPONIBLE',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: DocListTheme.badgeAvailableFg,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
      ),
    );
  }
}

/// Bloc date gauche (mois abrégé + année).
class DocDateBadge extends StatelessWidget {
  const DocDateBadge({
    super.key,
    required this.monthAbbrev,
    required this.year,
  });

  final String monthAbbrev;
  final String year;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(DocListTheme.dateBoxRadius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            monthAbbrev.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: DocListTheme.dateBoxAccent,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            year,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

/// Variante documents : libellé court + ligne secondaire dans le carré.
class DocTypeBadge extends StatelessWidget {
  const DocTypeBadge({
    super.key,
    required this.topLabel,
    required this.bottomLabel,
  });

  final String topLabel;
  final String bottomLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(DocListTheme.dateBoxRadius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            topLabel.toUpperCase(),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: DocListTheme.dateBoxAccent,
                  fontWeight: FontWeight.w600,
                  fontSize: 9,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            bottomLabel,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
          ),
        ],
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: DocListTheme.actionButtonBg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
      ),
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Carte ligne : badge gauche, textes, statut, actions.
class DocListCard extends StatelessWidget {
  const DocListCard({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onView,
    required this.onDownload,
    this.onMenuSelected,
    this.menuItems,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onView;
  final VoidCallback onDownload;
  final void Function(String)? onMenuSelected;
  final List<PopupMenuEntry<String>>? menuItems;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DocListTheme.cardRadius),
        side: const BorderSide(color: DocListTheme.cardBorder, width: 1),
      ),
      child: InkWell(
        onTap: onView,
        borderRadius: BorderRadius.circular(DocListTheme.cardRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              leading,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const DocAvailableBadge(),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SquareIconButton(
                        icon: Icons.visibility_outlined,
                        tooltip: 'Voir',
                        onPressed: onView,
                      ),
                      const SizedBox(width: 6),
                      _SquareIconButton(
                        icon: Icons.download_outlined,
                        tooltip: 'Télécharger',
                        onPressed: onDownload,
                      ),
                      if (menuItems != null &&
                          menuItems!.isNotEmpty &&
                          onMenuSelected != null) ...[
                        const SizedBox(width: 6),
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          offset: const Offset(0, 40),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          onSelected: onMenuSelected,
                          itemBuilder: (context) => menuItems!,
                          child: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: DocListTheme.actionButtonBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String frenchMonthAbbrev(String mois) {
  final m = mois.trim().toLowerCase();
  const map = <String, String>{
    'janvier': 'JAN',
    'janv': 'JAN',
    'jan': 'JAN',
    'février': 'FÉV',
    'fevrier': 'FÉV',
    'févr': 'FÉV',
    'fevr': 'FÉV',
    'mars': 'MAR',
    'avril': 'AVR',
    'mai': 'MAI',
    'juin': 'JUN',
    'juillet': 'JUL',
    'août': 'AOÛ',
    'aout': 'AOÛ',
    'septembre': 'SEP',
    'octobre': 'OCT',
    'novembre': 'NOV',
    'décembre': 'DÉC',
    'decembre': 'DÉC',
    '01': 'JAN',
    '1': 'JAN',
    '02': 'FÉV',
    '2': 'FÉV',
    '03': 'MAR',
    '3': 'MAR',
    '04': 'AVR',
    '4': 'AVR',
    '05': 'MAI',
    '5': 'MAI',
    '06': 'JUN',
    '6': 'JUN',
    '07': 'JUL',
    '7': 'JUL',
    '08': 'AOÛ',
    '8': 'AOÛ',
    '09': 'SEP',
    '9': 'SEP',
    '10': 'OCT',
    '11': 'NOV',
    '12': 'DÉC',
  };
  if (map.containsKey(m)) return map[m]!;
  if (m.length >= 3) return mois.substring(0, 3).toUpperCase();
  return mois.isNotEmpty ? mois.toUpperCase() : '—';
}
