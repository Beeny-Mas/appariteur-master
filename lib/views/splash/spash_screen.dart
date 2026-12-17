import 'package:appariteur/controllers/loginController/childlogin.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../util/app_theme.dart';
import '../../util/responsive.dart';

class OnboardingScreen extends StatefulWidget {
  @override
  _OnboardingScreenState createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController(initialPage: 0);
  int _currentPage = 0;

  List<Widget> _buildPageContent() {
    return [
      _buildPage(
        imagePath: 'assets/images/splash 1.png',
        text:
            'Devenez rapidement et facilement surveillant. Et gagnez de l\'argent en travaillant avec nous!',
      ),
      _buildPage(
        imagePath: 'assets/images/splash 2.png',
        text:
            'Suivez vos horaires de travail, Et décidez de quand vous travaillez.',
        showButton: true,
      ),
    ];
  }

  Future<void> _setOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenOnboarding', true);
  }

  void _onFinish() async {
    await _setOnboardingSeen();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => SignInScreen()),
    );
  }

  Widget _buildPageIndicator(bool isCurrentPage) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 5.0),
      height: isCurrentPage ? 10.0 : 8.0,
      width: isCurrentPage ? 10.0 : 8.0,
      decoration: BoxDecoration(
        color: isCurrentPage ? AppColors.primary : Colors.white54,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Widget _buildPage(
      {required String imagePath,
      required String text,
      bool showButton = false}) {
    double _w = refWidth(context);
    double _h = refHeight(context);

    // Le contenu defile : en paysage ou sur un ecran court, la colonne
    // depasserait sinon la hauteur disponible.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _w * 0.05,
        _w * 0.05,
        _w * 0.05,
        MediaQuery.of(context).size.height * 0.12,
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
                horizontal: _w * 0.05, vertical: _h * 0.03),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.34,
                  ),
                  child: Image.asset(
                    imagePath,
                    width: _w * 0.75,
                    fit: BoxFit.contain,
                  ),
                ),
                SizedBox(height: _h * 0.02),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: _w * 0.045,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (showButton) ...[
                  SizedBox(height: _h * 0.04),
                  ElevatedButton(
                    onPressed: _onFinish,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: EdgeInsets.symmetric(
                          horizontal: _w * 0.1, vertical: _h * 0.02),
                    ),
                    child: const Text(
                      'Commencer',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ]
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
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
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              PageView(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                children: _buildPageContent(),
              ),
              Positioned(
                bottom: MediaQuery.of(context).size.height * 0.05,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(
                    _buildPageContent().length,
                    (int index) => _buildPageIndicator(index == _currentPage),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
