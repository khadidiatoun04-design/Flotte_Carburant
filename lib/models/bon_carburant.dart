enum StatutBonCarburant { cree, enAttenteValidation, valide, rejete }

class BonCarburant {
  final int? id;
  final String numeroBon;
  final DateTime dateHeure;
  final int? vehiculeId;
  final int? conducteurId;
  final int? stationId;
  final String typeCarburant;
  final double litres;
  final double prixUnitaire;
  final double montant;
  final int kilometrage;
  final StatutBonCarburant statut;
  final String cheminImage;
  final String statutSync;



  BonCarburant({
    this.id,
    required this.numeroBon,
    required this.dateHeure,
    this.vehiculeId,
    this.conducteurId,
    this.stationId,
    required this.typeCarburant,
    required this.litres,
    required this.prixUnitaire,
    required this.montant,
    required this.kilometrage,
    required this.statut,
    required this.cheminImage,
    required this.statutSync,
  });

  Map<String, dynamic> toMap() {
    return {
      'id' : id,
      'station_id' : stationId,
      'vehicule_id' : vehiculeId,
      'conducteur_id' : conducteurId,
      'numero_bon': numeroBon,
      'date_heure': dateHeure.toIso8601String(),
      'type_carburant': typeCarburant,
      'litres': litres,
      'prix_unitaire': prixUnitaire,
      'montant': montant,
      'kilometrage': kilometrage,
      'statut': statut.name,
      'chemin_image': cheminImage,
      'statut_sync': statutSync,
    };
  }

  factory BonCarburant.fromMap(Map<String, dynamic> map) {
    return BonCarburant(
      id : map['id'] as int? ,
      vehiculeId: map['vehicule_id'] as int? ,
      conducteurId: map['conducteur_id'] as int? ,
      stationId: map['station_id'] as int? ,
      numeroBon: map['numero_bon'] as String,
      dateHeure: DateTime.parse(map['date_heure'] as String),
      typeCarburant: map['type_carburant'] as String,
      litres: (map['litres'] as num).toDouble(),
      prixUnitaire: (map['prix_unitaire'] as num).toDouble(),
      montant: (map['montant'] as num).toDouble(),
      kilometrage: map['kilometrage'] as int,
      statut: StatutBonCarburant.values.byName(map['statut'] as String),
      cheminImage: map['chemin_image'] as String,
      statutSync: map['statut_sync'] as String,
    );
  }
}
