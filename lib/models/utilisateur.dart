enum Role { gestionnaire, conducteur }

class Utilisateur {
  final int? id;
  final String nom;
  final String prenom;
  final String adresse;
  final String telephone;
  final String email;
  final Role role;
  final String uidDistant;

  Utilisateur({
    this.id,
    required this.nom,
    required this.prenom,
    required this.adresse,
    required this.telephone,
    required this.email,
    required this.role,
    required this.uidDistant,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nom': nom,
      'prenom': prenom,
      'adresse': adresse,
      'telephone': telephone,
      'email': email,
      'role': role.name,
      'uid_distant': uidDistant,
    };
  }

  factory Utilisateur.fromMap(Map<String, dynamic> map) {
    return Utilisateur(
      id : map['id'] as int? ,
      nom: map['nom'] as String,
      prenom: map['prenom'] as String,
      adresse: map['adresse'] as String,
      telephone: map['telephone'] as String,
      email: map['email'] as String,
      role: Role.values.byName(map['role'] as String),
      uidDistant: map['uid_distant'] as String,
    );
  }
}
