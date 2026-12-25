class Conducteur {
  final int? id;
  final int? utilisateurId;
  final String nom;
  final String prenom;
  final String telephone;
  final String email;
  final String? numeroPermis;

  Conducteur({
    this.id,
    this.utilisateurId,
    required this.nom,
    required this.prenom,
    required this.telephone,
    required this.email,
    this.numeroPermis,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'utilisateur_id' : utilisateurId,
      'nom': nom,
      'prenom': prenom,
      'telephone': telephone,
      'email': email,
      'numero_permis': numeroPermis,
    };
  }

  factory Conducteur.fromMap(Map<String, dynamic> map) {
    return Conducteur(
      id: map['id'] as int?,
      utilisateurId : map['utilisateur_id'] as int? ,
      nom: map['nom'] as String,
      prenom: map['prenom'] as String,
      telephone: map['telephone'] as String,
      email: map['email'] as String,
      numeroPermis: map['numero_permis'] as String?,
    );
  }
}
