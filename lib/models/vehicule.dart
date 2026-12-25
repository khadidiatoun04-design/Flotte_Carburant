enum EtatVehicule {actif , immobile , maintenance}

class Vehicule {
  final int? id;
  final String immatriculation;
  final String marqueModele;
  final String type;
  final String carburant;
  final double capaciteReservoir;
  final int kilometrage;
  final EtatVehicule etat;
  final int? conducteurId;

  Vehicule({
    this.id,
    required this.immatriculation,
    required this.marqueModele,
    required this.type,
    required this.carburant,
    required this.capaciteReservoir,
    required this.kilometrage,
    required this.etat,
    this.conducteurId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id' : id,
      'immatriculation' : immatriculation,
      'marque_modele' : marqueModele,
      'type' : type,
      'carburant' : carburant,
      'capacite_reservoir' : capaciteReservoir,
      'kilometrage' : kilometrage,
      'etat' : etat.name,
      'conducteur_id'  : conducteurId,

    };
  }

  factory Vehicule.fromMap(Map<String, dynamic> map){
    return Vehicule(
      id : map['id'] as int?,
      immatriculation: map['immatriculation'] as String, 
      marqueModele: map['marque_modele'] as String, 
      carburant: map['carburant'] as String ,
      kilometrage: map['kilometrage'] as int,
      type: map['type'] as String,
      capaciteReservoir: (map['capacite_reservoir'] as num).toDouble(),
      etat: EtatVehicule.values.byName(map['etat'] as String),
      conducteurId: map['conducteur_id'] as int?,

       
      );
  }
}
