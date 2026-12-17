import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import '../../util/app_theme.dart';
import '../../data/apihelper.dart';
import '../../views/widgets/InputDecoration.dart';
import '../../views/widgets/preauth/pre_auth_layout.dart';
import '../loginController/childlogin.dart';

class ResetPasswordScreen extends StatefulWidget {
  @override
  _ResetPasswordScreenState createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  var emailController = TextEditingController();
  FocusNode emailFocusNode = FocusNode();
  bool isLoading = false;

  Future<void> _resetPassword() async {
    var email = emailController.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez entrer votre email')),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      bool success = await AuthApi.resetPassword(email);
      if (success) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text('Réinitialisation du mot de passe'),
              content: SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    Text('Nous vous avons envoyé un e-mail contenant un lien de réinitialisation de votre mot de passe.'),
                    Text('Cliquez sur ce lien pour récupérer votre compte sur appariteur.com !'),
                    Text('Si vous n\'avez pas reçu le mail sous  10 minutes, vérifiez vos courriers indésirables.'),
                    Text('Merci !!!'),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('OK'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => SignInScreen()));
                  },
                ),
              ],
            );
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la réinitialisation du mot de passe')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la réinitialisation du mot de passe: ${e.toString()}')),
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
      title: 'Reinitialiser le mot de passe',
      subtitle: 'Recevez un lien de recuperation par email',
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
          ),
          30.height,
          isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : AppButton(
                  text: 'Reinitialiser le mot de passe',
                  color: AppColors.primary,
                  textColor: Colors.white,
                  shapeBorder: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  width: double.infinity,
                  onTap: _resetPassword,
                ),
        ],
      ),
    );
  }
}
