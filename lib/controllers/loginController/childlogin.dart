import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../util/app_theme.dart';
import '../../data/apihelper.dart';
import '../../views/widgets/addonglobal/bottombar.dart';
import '../../views/widgets/InputDecoration.dart';
import '../../views/widgets/preauth/pre_auth_layout.dart';
import '../passwordresetController/passwordreset.dart';
import '../registerController/childRegister.dart';

class SignInScreen extends StatefulWidget {
  @override
  _SignInScreenState createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  var emailController = TextEditingController();
  var passwordController = TextEditingController();
  FocusNode emailFocusNode = FocusNode();
  FocusNode passWordFocusNode = FocusNode();
  bool isLoading = false;

  Future<void> _launchURL() async {
    final Uri url = Uri.parse('https://www.appariteur.com');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de lancer $url')),
      );
    }
  }

  Future<void> _login() async {
    print('--- LOGIN BUTTON CLICKED ---');
    var email = emailController.text.trim();
    var password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      print('Validation failed: Empty email or password.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez remplir tous les champs')),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      print('Calling AuthApi.login...');
      var userData = await AuthApi.login(email, password);
      print('Result from AuthApi.login: $userData');
      if (userData != null) {
        print('Login successful. Navigating to MyBottomNav...');
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MyBottomNav()),
        );
      } else {
        print('Login failed: userData is null. Showing error snackbar.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Identifiants incorrects ou problème de connexion')),
        );
      }
    } catch (e) {
      print('Exception caught during login: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la connexion: ${e.toString()}')),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PreAuthLayout(
      title: 'Se connecter',
      subtitle: 'Accedez a votre espace Appariteur',
      bottomAction: TextButton(
        onPressed: _launchURL,
        child: Text(
          'En savoir plus',
          style: GoogleFonts.montserrat(
            textStyle: boldTextStyle(color: Colors.white),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer votre email',
              context: context,
              prefixIcon: Icons.email_outlined,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.EMAIL,
            keyboardType: TextInputType.emailAddress,
            controller: emailController,
            focus: emailFocusNode,
            nextFocus: passWordFocusNode,
            cursorColor: AppColors.primary,
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              borderColor: AppColors.primary,
              context: context,
              hint: 'Entrer votre mot de passe',
              prefixIcon: Icons.lock_outline,
            ),
            suffixIconColor: AppColors.primary,
            cursorColor: AppColors.primary,
            textFieldType: TextFieldType.PASSWORD,
            isPassword: true,
            keyboardType: TextInputType.visiblePassword,
            controller: passwordController,
            focus: passWordFocusNode,
          ),
          5.height,
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ResetPasswordScreen(),
                  ),
                );
              },
              child: const Text(
                'Mot de passe oublie ?',
                style: TextStyle(
                  color: AppColors.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          10.height,
          isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                )
              : AppButton(
                  text: 'Se connecter',
                  color: AppColors.primary,
                  textColor: Colors.white,
                  shapeBorder: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  width: double.infinity,
                  onTap: _login,
                ),
          30.height,
          Center(
            child: Column(
              children: [
                Text(
                  'Vous n\'avez pas de compte?',
                  style: primaryTextStyle(color: Colors.grey),
                ),
                8.height,
                Text(
                  'Inscrivez-vous ici',
                  style: GoogleFonts.montserrat(
                    textStyle: boldTextStyle(color: AppColors.primary),
                  ),
                ).onTap(() {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SignUpScreen(),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
