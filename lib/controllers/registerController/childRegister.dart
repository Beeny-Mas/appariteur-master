import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nb_utils/nb_utils.dart';
import '../../util/app_theme.dart';
import '../../models/user.dart';
import '../../views/widgets/InputDecoration.dart';
import '../../views/widgets/preauth/pre_auth_layout.dart';
import '../loginController/childlogin.dart';
import '../../data/api_http.dart';
import '../../util/app_log.dart';
class SignUpScreen extends StatefulWidget {
  @override
  _SignUpScreenState createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  var nameController = TextEditingController();
  var emailController = TextEditingController();
  var passwordController = TextEditingController();
  var confirmPasswordController = TextEditingController();
  var phoneController = TextEditingController();
  var birthdateController = TextEditingController();
  var birthplaceController = TextEditingController();
  var streetController = TextEditingController();
  var cityController = TextEditingController();
  var codepostalController = TextEditingController();
  var countryController = TextEditingController();
  FocusNode nameFocusNode = FocusNode();
  FocusNode emailFocusNode = FocusNode();
  FocusNode passwordFocusNode = FocusNode();
  FocusNode confirmPasswordFocusNode = FocusNode();
  FocusNode phoneFocusNode = FocusNode();
  FocusNode birthdateFocusNode = FocusNode();
  FocusNode birthplaceFocusNode = FocusNode();
  FocusNode streetFocusNode = FocusNode();
  FocusNode cityFocusNode = FocusNode();
  FocusNode codepostalFocusNode = FocusNode();
  FocusNode countryFocusNode = FocusNode();
  bool isLoading = false;

  String selectedGender = "";

  Future<void> signUpUser() async {
    setState(() {
      isLoading = true;
    });

    // Vérification des champs obligatoires
    if (nameController.text.isEmpty ||
        emailController.text.isEmpty ||
        passwordController.text.isEmpty ||
        confirmPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Veuillez remplir tous les champs obligatoires'),
          duration: Duration(seconds: 3),
        ),
      );
      setState(() {
        isLoading = false;
      });
      return;
    }

    // Validation du numéro de téléphone
    String phone = phoneController.text;

    // Si le numéro commence par "0", on le transforme en "+33"
    if (phone.startsWith('0')) {
      phone = '+33${phone.substring(1)}';
    }

    final phonePattern = RegExp(r'^\+33[0-9]{9}$');

    if (!phonePattern.hasMatch(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Numéro de téléphone invalide'),
          duration: Duration(seconds: 3),
        ),
      );
      setState(() {
        isLoading = false;
      });
      return;
    }

    // Vérification de la correspondance des mots de passe
    if (passwordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Les mots de passe ne correspondent pas'),
          duration: Duration(seconds: 3),
        ),
      );
      setState(() {
        isLoading = false;
      });
      return;
    }

    // Vérification du format de l'adresse e-mail
    final emailPattern = RegExp(r'^[a-zA-Z0-9.]+@[a-zA-Z0-9]+\.[a-zA-Z]+');
    if (!emailPattern.hasMatch(emailController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Adresse e-mail invalide'),
          duration: Duration(seconds: 3),
        ),
      );
      setState(() {
        isLoading = false;
      });
      return;
    }

    // Valeurs par defaut des champs non obligatoires.
    final gender = selectedGender == 'Masculin'
        ? 'homme'
        : selectedGender == 'Feminin'
            ? 'femme'
            : '';
    final birthdate = birthdateController.text;
    final pays =
        countryController.text.isNotEmpty ? countryController.text : 'France';

    // POST api/users/register.php : le corps exact attendu (nameUser, nomUser,
    // prenomUser, telUser sous forme d'objet, adresseAp, rueAp, codepostalAp,
    // villeAp, paysAp...) est construit par UserData.toApiJson().
    final payload = UserData(
      name: nameController.text,
      email: emailController.text,
      tel: phone, // numero deja normalise en +33
      sexe: gender,
      password: passwordController.text,
      datenais: birthdate,
      lieunais: birthplaceController.text,
      paysNaissance: pays,
      adresse: streetController.text,
      rue: streetController.text,
      codepostal: codepostalController.text,
      ville: cityController.text,
      pays: pays,
    ).toApiJson();

    AppLog.info('INSCRIPTION', 'Envoi de register.php pour ${emailController.text}');
    try {
      final response = await ApiHttp.post(
        Uri.parse('https://appariteur.com/api/users/register.php'),
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(payload),
      );

      // L'endpoint repond 201 Created en cas de succes.
      if (response.statusCode == 201 || response.statusCode == 200) {
        AppLog.success('INSCRIPTION', 'Compte cree pour ${emailController.text}.');
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text('Succès'),
              content: SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    Text('Inscription réussie! Vous pouvez maintenant vous connecter'),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('OK'),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SignInScreen()),
                    );
                  },
                ),
              ],
            );
          },
        );
      } else {
        // Le serveur explique souvent le refus dans "message" : on le montre.
        var message = 'Inscription refusée (HTTP ${response.statusCode}).';
        try {
          final data = jsonDecode(utf8.decode(response.bodyBytes));
          if (data is Map && data['message'] != null) {
            message = data['message'].toString();
          }
        } catch (_) {
          // Corps non JSON : on garde le message generique.
        }
        AppLog.error('INSCRIPTION', message);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      AppLog.error('INSCRIPTION', 'Erreur reseau : $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de contacter le serveur. Réessayez.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }


  @override
  void initState() {
    super.initState();
    countryFocusNode.unfocus();
    phoneController.text = "";
    phoneController.addListener(() {
      if (phoneController.text.length > 12) {
        phoneController.text = phoneController.text.substring(0, 12);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    countryController.text = "France";
    countryController..text = "France";

    return PreAuthLayout(
      title: "S'inscrire",
      subtitle: 'Creez votre compte en gardant vos informations a jour',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: const [
              Text('*', style: TextStyle(color: Colors.red)),
              Expanded(child: Text(' Indique un champ obligatoire')),
            ],
          ),
          15.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer vos noms et prenoms',
              context: context,
              prefixIcon: Icons.person_outline,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.NAME,
            keyboardType: TextInputType.text,
            controller: nameController,
            focus: nameFocusNode,
            nextFocus: emailFocusNode,
            cursorColor: AppColors.primary,
            suffix: const Text('*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer votre adresse mail',
              context: context,
              prefixIcon: Icons.mail_outline,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.EMAIL,
            keyboardType: TextInputType.text,
            controller: emailController,
            focus: emailFocusNode,
            suffix: const Text('*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            nextFocus: phoneFocusNode,
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer votre numero de telephone',
              context: context,
              prefixIcon: Icons.phone_outlined,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.NUMBER,
            keyboardType: TextInputType.phone,
            controller: phoneController,
            focus: phoneFocusNode,
            cursorColor: AppColors.primary,
          ),
          16.height,
          // Wrap plutot que Row : sur un petit ecran (ou avec une grande
          // echelle de texte) les deux options passent a la ligne.
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Sexe', style: primaryTextStyle()).paddingOnly(right: 16),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Radio(
                    activeColor: AppColors.primary,
                    value: 'Masculin',
                    groupValue: selectedGender,
                    onChanged: (value) {
                      setState(() {
                        selectedGender = value.toString();
                      });
                    },
                  ),
                  Text('Masculin', style: primaryTextStyle()),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Radio(
                    activeColor: AppColors.primary,
                    value: 'Feminin',
                    groupValue: selectedGender,
                    onChanged: (value) {
                      setState(() {
                        selectedGender = value.toString();
                      });
                    },
                  ),
                  Text('Feminin', style: primaryTextStyle()),
                ],
              ),
            ],
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer votre mot de passe',
              context: context,
              prefixIcon: Icons.lock_clock_outlined,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.PASSWORD,
            keyboardType: TextInputType.visiblePassword,
            controller: passwordController,
            focus: passwordFocusNode,
            nextFocus: birthdateFocusNode,
            cursorColor: AppColors.primary,
            suffix: const Text('*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Confirmation de votre mot de passe',
              context: context,
              prefixIcon: Icons.lock_clock_outlined,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.PASSWORD,
            keyboardType: TextInputType.visiblePassword,
            controller: confirmPasswordController,
            focus: confirmPasswordFocusNode,
            nextFocus: passwordFocusNode,
            cursorColor: AppColors.primary,
            suffix: const Text('*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
          16.height,
          GestureDetector(
            onTap: () async {
              DateTime? selectedDate = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(1900),
                lastDate: DateTime.now(),
              );

              if (selectedDate != null && selectedDate != DateTime.now()) {
                String formattedDate =
                    '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
                birthdateController.text = formattedDate;
              }
            },
            child: AbsorbPointer(
              child: AppTextField(
                decoration: coInputDecoration(
                  hint: 'Choisir la date de naissance',
                  context: context,
                  prefixIcon: Icons.calendar_today,
                  borderColor: AppColors.primary,
                ),
                keyboardType: TextInputType.text,
                controller: birthdateController,
                focus: birthdateFocusNode,
                nextFocus: birthplaceFocusNode,
                textFieldType: TextFieldType.OTHER,
                cursorColor: AppColors.primary,
              ),
            ),
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer votre lieu de naissance',
              context: context,
              prefixIcon: Icons.place_outlined,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.NAME,
            keyboardType: TextInputType.text,
            controller: birthplaceController,
            focus: birthplaceFocusNode,
            nextFocus: streetFocusNode,
            cursorColor: AppColors.primary,
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer votre rue',
              context: context,
              prefixIcon: Icons.streetview_outlined,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.NAME,
            keyboardType: TextInputType.text,
            controller: streetController,
            focus: streetFocusNode,
            nextFocus: cityFocusNode,
            cursorColor: AppColors.primary,
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer votre ville de residence',
              context: context,
              prefixIcon: Icons.location_city_outlined,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.NAME,
            keyboardType: TextInputType.text,
            controller: cityController,
            focus: cityFocusNode,
            nextFocus: codepostalFocusNode,
            cursorColor: AppColors.primary,
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer votre code postal',
              context: context,
              prefixIcon: Icons.markunread_mailbox_outlined,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.NUMBER,
            keyboardType: TextInputType.number,
            controller: codepostalController,
            focus: codepostalFocusNode,
            nextFocus: countryFocusNode,
            cursorColor: AppColors.primary,
          ),
          16.height,
          AppTextField(
            decoration: coInputDecoration(
              hint: 'Entrer votre pays de residence',
              context: context,
              prefixIcon: Icons.place_outlined,
              borderColor: AppColors.primary,
            ),
            textFieldType: TextFieldType.NAME,
            keyboardType: TextInputType.text,
            controller: countryController,
            focus: countryFocusNode,
            cursorColor: AppColors.primary,
          ),
          24.height,
          isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : AppButton(
                  text: "S'inscrire",
                  color: AppColors.primary,
                  textColor: Colors.white,
                  shapeBorder: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  width: double.infinity,
                  onTap: signUpUser,
                ),
        ],
      ),
    );
  }
}
