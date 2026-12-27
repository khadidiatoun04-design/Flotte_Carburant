import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../database/utilisateur_dao.dart';
import '../models/utilisateur.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _users = FirebaseFirestore.instance.collection('users');
  final _dao = UtilisateurDao();

  static const _delai = Duration(seconds: 15);
  Future<Utilisateur> inscrire({
    required String nom,
    required String prenom,
    required String adresse,
    required String telephone,
    required String email,
    required String motDePasse,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: motDePasse,
    );

    final compte = credential.user!;

    final utilisateur = Utilisateur(
      nom: nom.trim(),
      prenom: prenom.trim(),
      adresse: adresse.trim(),
      telephone: telephone.trim(),
      email: email.trim(),
      role: Role.conducteur,
      uidDistant: compte.uid,
    );

    try {
      final donnees = utilisateur.toMap()..remove('id');
      await _users.doc(compte.uid).set(donnees).timeout(_delai);
    } catch (e) {
      await compte.delete();
      rethrow;
    }

    await _enregistrerLocalement(utilisateur);
    return utilisateur;
  }

  Future<Utilisateur> connecter(String email, String motDepasse) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: motDepasse,
    );
    final document = await _users
        .doc(credential.user!.uid)
        .get()
        .timeout(_delai);

    if (!document.exists) {
      await _auth.signOut();
      throw Exception('Profil introuvable');
    }

    final utilisateur = Utilisateur.fromMap(document.data()!);
    await _enregistrerLocalement(utilisateur);
    return utilisateur;
  }

  Future<Utilisateur?> profilConnecte() async {
    final compte = _auth.currentUser;
    if (compte == null) return null;
    return _dao.trouverParUid(compte.uid);
  }

  Future<void> deconnecter() => _auth.signOut();

  Future<void> _enregistrerLocalement(Utilisateur utilisateur) async {
    final existant = await _dao.trouverParUid(utilisateur.uidDistant);
    if (existant == null) {
      await _dao.ajouter(utilisateur);
    } else {
      await _dao.mettreAJour(
        Utilisateur.fromMap({...utilisateur.toMap(), 'id': existant.id}),
      );
    }
  }
}
