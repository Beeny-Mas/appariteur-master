import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Largeur de reference pour les dimensions proportionnelles (polices, marges,
/// rayons). Elle est plafonnee : sur tablette ou en paysage, un `width / 20`
/// brut donnerait des polices et des marges demesurees.
double refWidth(BuildContext context) =>
    math.min(MediaQuery.of(context).size.width, 480.0);

/// Hauteur de reference, plafonnee pour les memes raisons.
double refHeight(BuildContext context) =>
    math.min(MediaQuery.of(context).size.height, 900.0);

/// Largeur maximale du contenu d'une page : au-dela, on centre plutot que
/// d'etirer des cartes sur toute la largeur d'un iPad.
const double kMaxContentWidth = 620.0;

/// Centre et borne la largeur de [child] sur les grands ecrans.
class MaxWidthBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const MaxWidthBody({
    Key? key,
    required this.child,
    this.maxWidth = kMaxContentWidth,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
