import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';

import '../../../util/app_theme.dart';
import '../images.dart';

class PreAuthLayout extends StatelessWidget {
  const PreAuthLayout({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.bottomAction,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? bottomAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg appariteur app.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.primary.withValues(alpha: 0.72),
                AppColors.primary.withValues(alpha: 0.55),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.montserrat(
                          textStyle: boldTextStyle(
                            size: 28,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (subtitle != null) ...[
                        8.height,
                        Text(
                          subtitle!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            textStyle: secondaryTextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.topCenter,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 50),
                            padding: const EdgeInsets.fromLTRB(16, 72, 16, 20),
                            decoration: boxDecorationWithShadow(
                              borderRadius: BorderRadius.circular(28),
                              backgroundColor: Colors.white,
                            ),
                            child: child,
                          ),
                          Container(
                            alignment: Alignment.center,
                            height: 100,
                            width: 100,
                            decoration: boxDecorationRoundedWithShadow(
                              30,
                              backgroundColor: Colors.white,
                            ),
                            child: Image.asset(
                              Images.logo,
                              height: 50,
                              width: 80,
                              fit: BoxFit.fill,
                            ),
                          ),
                        ],
                      ),
                      if (bottomAction != null) ...[
                        16.height,
                        bottomAction!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
