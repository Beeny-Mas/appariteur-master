  class UserData {
    final int? userId;
    final int? appariteurId;
    final String? name;
    /// Nom et prenom separes, attendus par register.php. Facultatifs : a defaut
    /// ils sont deduits de [name].
    final String? nom;
    final String? prenom;
    final String? email;
    final String? tel;
    final String? sexe;
    final String? image;
    final String? adresse;
    final String? lieunais;
    final String? rue;
    final String? datenais;
    final String? codepostal;
    final String? ville;
    final String? pays;
    final String? paysNaissance;
    final String? Statut;
    final String? niveau;
    final String? user;
    final String? password;
    final String? token;

    UserData({
      this.userId,
      this.appariteurId,
      this.name,
      this.nom,
      this.prenom,
      this.email,
      this.tel,
      this.sexe,
      this.image,
      this.adresse,
      this.datenais,
      this.lieunais,
      this.rue,
      this.codepostal,
      this.ville,
      this.Statut,
      this.pays,
      this.paysNaissance,
      this.niveau,
      this.user,
      this.password,
      this.token,
    });

    factory UserData.fromJson(Map<String, dynamic> json) =>
        UserData(
          userId: json['userId'] as int?,
          appariteurId: json['appariteurId'] as int?,
          name: json['name'] as String?,
          nom: json['nom'] as String?,
          prenom: json['prenom'] as String?,
          email: json['email'] as String?,
          tel: json['tel'] as String?,
          sexe: json['sexe'] as String?,
          image: json['image'] as String?,
          adresse: json['adresse'] as String?,
          datenais: json['datenais'] as String?,
          lieunais: json['lieunais'] as String?,
          rue: json['rue'] as String?,
          codepostal: json['codepostal'] as String?,
          ville: json['ville'] as String?,
          pays: json['pays'] as String?,
          paysNaissance: json['paysNaissance'] as String?,
          niveau: json['niveau'] as String?,
          user: json['user'] as String?,
          token: json['token'] as String?,
        );

    Map<String, dynamic> toJson() =>
        {
          'userId': userId,
          'appariteurId': appariteurId,
          'name': name,
          'nom': nom,
          'prenom': prenom,
          'email': email,
          'tel': tel,
          'sexe': sexe,
          'image': image,
          'adresse': adresse,
          'datenais': datenais,
          'lieunais': lieunais,
          'rue': rue,
          'codepostal': codepostal,
          'ville': ville,
          'Statut':Statut,
          'pays': pays,
          'paysNaissance': paysNaissance,
          'niveau': niveau,
          'user': user,
          'password': password,
          'token': token,
        };

    /// Corps attendu par `POST api/users/register.php`.
    ///
    /// Champs de l'endpoint : nameUser, nomUser, prenomUser, emailUser,
    /// telUser ({ internationalNumber }), sexeUser, passwordUser,
    /// datenaisUser, lieunaisUser, paysNaissanceUser, adresseAp, rueAp,
    /// codepostalAp, villeAp, paysAp.
    ///
    /// Le formulaire ne demande qu'un seul champ "noms et prenoms" : on
    /// repartit le dernier mot en nom, le reste en prenom, sauf si [nom] et
    /// [prenom] sont deja fournis.
    Map<String, dynamic> toApiJson() {
      final complet = (name ?? '').trim();
      final mots = complet
          .split(RegExp(r'\s+'))
          .where((m) => m.isNotEmpty)
          .toList();
      final nomDeduit = mots.isEmpty ? '' : mots.last;
      final prenomDeduit =
          mots.length <= 1 ? '' : mots.sublist(0, mots.length - 1).join(' ');

      String nonVide(String? valeur, String repli) {
        final v = (valeur ?? '').trim();
        return v.isNotEmpty ? v : repli;
      }

      return {
        'nameUser': complet,
        'nomUser': nonVide(nom, nomDeduit),
        'prenomUser': nonVide(prenom, prenomDeduit),
        'emailUser': email,
        'telUser': {'internationalNumber': tel},
        'sexeUser': sexe,
        'passwordUser': password,
        'datenaisUser': datenais,
        'lieunaisUser': lieunais,
        'paysNaissanceUser': nonVide(paysNaissance, pays ?? ''),
        'adresseAp': nonVide(adresse, rue ?? ''),
        'rueAp': rue,
        'codepostalAp': codepostal,
        'villeAp': ville,
        'paysAp': pays,
      };
    }


  }