class Station {
  final int? id;
  final String nom;
  final String adresse;
  final String ville;
  final String contact;
  final bool actif;

  // Le constructeur
  Station({
    this.id,
    required this.nom,
    required this.adresse,
    required this.ville,
    this.contact = '',
    this.actif = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nom': nom,
      'adresse': adresse,
      'ville': ville,
      'contact': contact,
      'actif': actif ? 1 : 0,
    };
  }

  factory Station.fromMap(Map<String, dynamic> map) {
    return Station(
      id: map['id'] as int?,
      nom: map['nom'] as String,
      adresse: map['adresse'] as String,
      ville: map['ville'] as String,
      contact: map['contact'] as String? ?? '',
      actif: map['actif'] == 1,
    );
  }


}
