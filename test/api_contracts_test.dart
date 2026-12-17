import 'package:appariteur/models/chat.dart';
import 'package:appariteur/models/contrat.dart';
import 'package:appariteur/models/disponibilites.dart';
import 'package:appariteur/models/planning.dart';
import 'package:appariteur/services/notification_router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Contrat.fromJson', () {
    test('accepte les identifiants et montants en nombre', () {
      final c = Contrat.fromJson({
        'Id_contrat_app': 12,
        'appariteur_id': 340,
        'TypeContrat': 'CDD',
        'DateEmbauche': '2026-01-05',
        'DateFinContrat': '2026-12-31',
        'DateEdition': '2026-01-02',
        'Disponibilite': 'Temps partiel',
        'nbr_heure': 35,
        'montant_heure': 12.5,
        'name_fichier': 'contrat-340.pdf',
      });

      expect(c.idContratApp, '12');
      expect(c.appariteurId, '340');
      expect(c.nbrHeure, '35');
      expect(c.montantHeure, '12.5');
      expect(c.id, 12);
      expect(c.nbrHeureValue, 35);
      expect(c.montantHeureValue, 12.5);
    });

    test('accepte les memes champs en chaine', () {
      final c = Contrat.fromJson({
        'Id_contrat_app': '12',
        'appariteur_id': '340',
        'TypeContrat': 'CDI',
        'nbr_heure': '35',
        'montant_heure': '12,50',
        'name_fichier': 'contrat.pdf',
      });

      expect(c.idContratApp, '12');
      expect(c.nbrHeure, '35');
      expect(c.montantHeureValue, 12.5);
      // Champs absents : chaine vide plutot qu'une exception.
      expect(c.dateEmbauche, '');
    });

    test('un double entier ne devient pas "35.0"', () {
      final c = Contrat.fromJson({'nbr_heure': 35.0});
      expect(c.nbrHeure, '35');
    });

    test('les valeurs nulles ne font pas echouer le parsing', () {
      final c = Contrat.fromJson({
        'Id_contrat_app': null,
        'TypeContrat': null,
      });
      expect(c.idContratApp, '');
      expect(c.typeContrat, '');
    });
  });

  group('ChatThread.fromJson', () {
    test('fil vide (reponse observee de tchat.php)', () {
      final t = ChatThread.fromJson({
        'success': true,
        'conv_id': null,
        'messages': [],
      });
      expect(t.success, isTrue);
      expect(t.convId, isNull);
      expect(t.messages, isEmpty);
    });

    test('lit les messages et distingue l\'expediteur par role', () {
      final t = ChatThread.fromJson({
        'success': true,
        'conv_id': 7,
        'messages': [
          {
            'id': 1,
            'sender': 'admin',
            'message': 'Bonjour',
            'created_at': '2026-09-01 10:15:00',
            'sender_name': 'Service planning',
          },
          {
            'id': 2,
            'sender': 'appariteur',
            'message': 'Bien recu',
            'created_at': '2026-09-01 10:20:00',
          },
        ],
      });

      expect(t.convId, 7);
      expect(t.messages, hasLength(2));
      expect(t.messages.first.isMine(userId: 5, appariteurId: 340), isFalse);
      expect(t.messages.first.senderName, 'Service planning');
      expect(t.messages.last.isMine(userId: 5, appariteurId: 340), isTrue);
      expect(t.messages.first.sentAt, DateTime(2026, 9, 1, 10, 15));
    });

    test('drapeau explicite is_me prioritaire sur le role', () {
      final m = ChatMessage.fromJson({
        'id': 3,
        'sender': 'admin',
        'is_me': 1,
        'message': 'test',
      });
      expect(m.isMine(userId: 1), isTrue);
    });

    test('a defaut de role, compare les identifiants', () {
      final m = ChatMessage.fromJson({
        'id': 4,
        'sender_id': 340,
        'content': 'via content',
      });
      expect(m.message, 'via content');
      expect(m.isMine(appariteurId: 340), isTrue);
      expect(m.isMine(appariteurId: 999), isFalse);
    });

    test('cle "data" acceptee a la place de "messages"', () {
      final t = ChatThread.fromJson({
        'success': true,
        'data': [
          {'id': 1, 'message': 'x'}
        ],
      });
      expect(t.messages, hasLength(1));
    });
  });

  group('NotificationRouter.targetFor', () {
    test('payload d\'assignation de mission', () {
      expect(
        NotificationRouter.targetFor({
          'user_id': '5',
          'name': 'YAO N\'DRI',
          'appariteur_id': '340',
          'mission_id': '1234',
        }),
        NotificationTarget.missionsConfiees,
      );
    });

    test('un champ type explicite est prioritaire', () {
      expect(
        NotificationRouter.targetFor({'type': 'chat', 'mission_id': '1'}),
        NotificationTarget.chat,
      );
      expect(
        NotificationRouter.targetFor({'type': 'mission_assignee'}),
        NotificationTarget.missionsConfiees,
      );
    });

    test('payload de chat sans type', () {
      expect(
        NotificationRouter.targetFor({'conv_id': '7', 'message_id': '19'}),
        NotificationTarget.chat,
      );
    });

    test('mission_id vide n\'est pas pris pour une assignation', () {
      expect(
        NotificationRouter.targetFor({'mission_id': ''}),
        NotificationTarget.none,
      );
    });

    test('payload inconnu : aucune navigation', () {
      expect(
        NotificationRouter.targetFor({'foo': 'bar'}),
        NotificationTarget.none,
      );
    });
  });

  group('parseDisponibilites (reponse de disponibilites.php)', () {
    test('enveloppe reelle { success: true, result: [...] }', () {
      final list = parseDisponibilites({
        'success': true,
        'result': [
          {'date': '2026-09-22', 'matin': true, 'soir': false},
          {'date': '2026-09-23 00:00:00', 'matin': false, 'soir': true},
        ],
      });

      expect(list, hasLength(2));
      expect(list.first.date, '2026-09-22');
      expect(list.first.hasMatin, isTrue);
      expect(list.first.heureDebutMatin, '07:00');
      expect(list.first.hasSoir, isFalse);
      expect(list[1].date, '2026-09-23');
      expect(list[1].hasSoir, isTrue);
    });

    test('result vide : zero journee, et non une erreur', () {
      expect(parseDisponibilites({'success': true, 'result': []}), isEmpty);
    });

    test('dictionnaire indexe par date', () {
      final list = parseDisponibilites({
        'success': true,
        'result': {
          '2026-09-24': {'matin': true, 'soir': true}
        },
      });

      expect(list, hasLength(1));
      expect(list.single.date, '2026-09-24');
      expect(list.single.hasMatin, isTrue);
      expect(list.single.hasSoir, isTrue);
    });

    test('les horaires fixes de l\'entreprise sont bien poses', () {
      expect(Disponibilite.kDefaultDebutMatin, '07:00');
      expect(Disponibilite.kDefaultFinMatin, '13:00');
      expect(Disponibilite.kDefaultDebutSoir, '13:00');
      expect(Disponibilite.kDefaultFinSoir, '19:00');
    });
  });

  group('decision sur une mission confiee', () {
    Planning p(Map<String, dynamic> json) => Planning.fromJson(json);

    test('accept_statut "accepted" prime sur le libelle "A venir"', () {
      expect(
        missionDecisionOf(p({'status': 'À venir', 'accept_statut': 'accepted'})),
        MissionDecision.accepted,
      );
    });

    test('accept_statut "refused"', () {
      expect(
        missionDecisionOf(p({'status': 'À venir', 'accept_statut': 'refused'})),
        MissionDecision.refused,
      );
    });

    test('sans accept_statut, "A venir" reste indecis', () {
      expect(
        missionDecisionOf(p({'status': 'À venir', 'accept_statut': null})),
        isNull,
      );
    });

    test('une mission passee non decidee reste indecise', () {
      expect(missionDecisionOf(p({'status': 'Terminé'})), isNull);
    });

    test('repli sur le libelle du statut', () {
      expect(missionDecisionOf(p({'status': 'Accepté'})),
          MissionDecision.accepted);
      expect(missionDecisionOf(p({'status': 'Refusé'})),
          MissionDecision.refused);
    });

    test('le champ accept_statut est lu par le modele', () {
      expect(p({'accept_statut': 'accepted'}).acceptStatut, 'accepted');
      expect(p({}).acceptStatut, '');
    });

    test('accept_statut vide ou inconnu ne conclut rien', () {
      expect(missionDecisionFromAcceptStatut(''), isNull);
      expect(missionDecisionFromAcceptStatut(null), isNull);
      expect(missionDecisionFromAcceptStatut('en attente'), isNull);
    });

    test('accept_statut "accepted" de mission.php est reconnu', () {
      // Valeur relevee sur la vraie API : mission.php?mission_id=85509.
      expect(missionDecisionFromAcceptStatut('accepted'),
          MissionDecision.accepted);
    });
  });
}
