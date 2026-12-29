import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../database/bon_carburant_dao.dart';
import '../database/conducteur_dao.dart';
import '../database/database_helper.dart';
import '../database/station_dao.dart';
import '../database/vehicule_dao.dart';
import '../models/bon_carburant.dart';
import '../models/utilisateur.dart';
import 'auth_service.dart';

class SyncService {
  static bool _enCours = false;
  static const _delai = Duration(seconds: 10);
  static const _serveur = GetOptions(source: Source.server);

  final _cloud = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _bons =>
      _cloud.collection('bons');

  String _id(BonCarburant bon) => p.basenameWithoutExtension(bon.cheminImage);

  Future<bool> synchroniser() async {
    if (_enCours) return true;
    _enCours = true;
    try {
      final profil = await AuthService().profilConnecte();
      if (profil == null) return false;
      final gestionnaire = profil.role == Role.gestionnaire;
      final email = profil.email.toLowerCase();

      // Un gestionnaire sur un téléphone vide reçoit au lieu d'envoyer
      final vide =
          (await VehiculeDao().lister()).isEmpty &&
          (await ConducteurDao().lister()).isEmpty;
      if (gestionnaire && !vide) {
        await _envoyerDonnees();
      } else {
        await _recevoirDonnees(gestionnaire, email);
      }

      final succes = await _envoyerBons(gestionnaire, email);
      await _recevoirBons(gestionnaire, email);
      return succes;
    } catch (e) {
      debugPrint('Synchronisation : $e');
      return false;
    } finally {
      _enCours = false;
    }
  }

  Future<void> _envoyerDonnees() async {
    final lot = _cloud.batch();
    for (final s in await StationDao().lister()) {
      lot.set(_cloud.collection('stations').doc('${s.id}'), s.toMap());
    }
    for (final v in await VehiculeDao().lister()) {
      lot.set(_cloud.collection('vehicules').doc('${v.id}'), v.toMap());
    }
    for (final c in await ConducteurDao().lister()) {
      lot.set(
        _cloud.collection('conducteurs').doc('${c.id}'),
        c.toMap()
          ..remove('utilisateur_id')
          ..['email'] = c.email.toLowerCase(),
      );
    }
    await lot.commit().timeout(_delai);
  }

  Future<void> _recevoirDonnees(bool gestionnaire, String email) async {
    final db = await DatabaseHelper.db;

    Future<void> enregistrer(String table, Map<String, dynamic> d) async {
      final n = await db.update(
        table,
        d,
        where: 'id = ?',
        whereArgs: [d['id']],
      );
      if (n == 0) await db.insert(table, d);
    }

    final stations = await _cloud
        .collection('stations')
        .get(_serveur)
        .timeout(_delai);
    for (final doc in stations.docs) {
      await enregistrer('stations', doc.data());
    }

    Query<Map<String, dynamic>> requete = _cloud.collection('conducteurs');
    if (!gestionnaire) requete = requete.where('email', isEqualTo: email);
    for (final doc in (await requete.get(_serveur).timeout(_delai)).docs) {
      await enregistrer('conducteurs', doc.data());
    }

    final connus = (await ConducteurDao().lister()).map((c) => c.id).toSet();
    final vehicules = await _cloud
        .collection('vehicules')
        .get(_serveur)
        .timeout(_delai);
    for (final doc in vehicules.docs) {
      final d = doc.data();
      if (!connus.contains(d['conducteur_id'])) d['conducteur_id'] = null;
      await enregistrer('vehicules', d);
    }
  }

  Future<int?> _monId(String email) async {
    for (final c in await ConducteurDao().lister()) {
      if (c.email.toLowerCase() == email) return c.id;
    }
    return null;
  }

  Future<bool> _envoyerBons(bool gestionnaire, String email) async {
    final dao = BonCarburantDao();
    final monId = await _monId(email);
    final vehicules = {for (final v in await VehiculeDao().lister()) v.id: v};
    final conducteurs = {
      for (final c in await ConducteurDao().lister()) c.id: c,
    };
    final stations = {for (final s in await StationDao().lister()) s.id: s};
    var succes = true;

    for (final bon in await dao.listerNonSynchronises()) {
      if (!gestionnaire && bon.conducteurId != monId) continue;
      final c = conducteurs[bon.conducteurId];
      final donnees = bon.toMap()
        ..remove('id')
        ..remove('vehicule_id')
        ..remove('conducteur_id')
        ..remove('station_id')
        ..remove('chemin_image')
        ..remove('statut_sync')
        ..['immatriculation'] = vehicules[bon.vehiculeId]?.immatriculation
        ..['conducteurNom'] = c == null ? null : '${c.prenom} ${c.nom}'
        ..['conducteurEmail'] = c?.email.toLowerCase()
        ..['station'] = stations[bon.stationId]?.nom;
      try {
        await _bons.doc(_id(bon)).set(donnees).timeout(_delai);
        await dao.marquerSynchronise(bon.id!);
      } catch (e) {
        debugPrint('Envoi ${bon.numeroBon} : $e');
        succes = false;
      }
    }
    return succes;
  }

  Future<void> _recevoirBons(bool gestionnaire, String email) async {
    Query<Map<String, dynamic>> requete = _bons;
    if (!gestionnaire) {
      requete = requete.where('conducteurEmail', isEqualTo: email);
    }
    final distants = await requete.get(_serveur).timeout(_delai);

    final db = await DatabaseHelper.db;
    final dao = BonCarburantDao();
    final dossier = await getApplicationDocumentsDirectory();
    final locaux = {for (final b in await dao.lister()) _id(b): b};
    final vehicules = {
      for (final v in await VehiculeDao().lister()) v.immatriculation: v.id,
    };
    final conducteurs = {
      for (final c in await ConducteurDao().lister())
        c.email.toLowerCase(): c.id,
    };
    final stations = {for (final s in await StationDao().lister()) s.nom: s.id};

    for (final doc in distants.docs) {
      final local = locaux[doc.id];
      // Une modification locale pas encore envoyée reste prioritaire
      if (local?.statutSync == BonCarburantDao.enAttente) continue;

      final d = doc.data();
      final ligne = <String, Object?>{
        for (final cle in [
          'numero_bon',
          'date_heure',
          'type_carburant',
          'litres',
          'prix_unitaire',
          'montant',
          'kilometrage',
          'statut',
        ])
          cle: d[cle],
        'vehicule_id': vehicules[d['immatriculation']],
        'conducteur_id': conducteurs[d['conducteurEmail']],
        'station_id': stations[d['station']],
        'chemin_image':
            local?.cheminImage ?? p.join(dossier.path, '${doc.id}.jpg'),
        'statut_sync': BonCarburantDao.synchronise,
      };

      try {
        if (local == null) {
          await db.insert('bons_carburant', ligne);
        } else {
          await db.update(
            'bons_carburant',
            ligne,
            where: 'id = ?',
            whereArgs: [local.id],
          );
        }
      } on DatabaseException catch (e) {
        debugPrint('Réception ${d['numero_bon']} : $e');
      }
    }

    // Supprimer les bons effacés sur un autre téléphone
    final ids = distants.docs.map((d) => d.id).toSet();
    final monId = await _monId(email);
    for (final entree in locaux.entries) {
      final b = entree.value;
      if (b.statutSync == BonCarburantDao.synchronise &&
          !ids.contains(entree.key) &&
          (gestionnaire || b.conducteurId == monId)) {
        await dao.supprimer(b.id!);
      }
    }
  }

  void supprimer(BonCarburant bon) {
    _bons
        .doc(_id(bon))
        .delete()
        .catchError((Object e) => debugPrint('Suppression : $e'));
  }
}
