import '../models/bon_carburant.dart';
import 'database_helper.dart';

class BonCarburantDao {
  static const _table = 'bons_carburant';
  static const enAttente = 'en_attente';
  static const synchronise = 'synchronise';

  Future<int> ajouter(BonCarburant bon) async {
    final db = await DatabaseHelper.db;
    return db.insert(_table, bon.toMap());
  }

  //ANTI-DOUBLON
  Future<bool> existeDeja(BonCarburant bon) async {
    final db = await DatabaseHelper.db;
    final lignes = await db.query(
      _table,
      where:
          '(numero_bon = ? OR (vehicule_id = ? AND date_heure = ? '
          'AND montant = ?)) AND id != ?',
      whereArgs: [
        bon.numeroBon,
        bon.vehiculeId,
        bon.dateHeure.toIso8601String(),
        bon.montant,
        bon.id ?? -1,
      ],
      limit: 1,
    );
    return lignes.isNotEmpty;
  }

  Future<List<BonCarburant>> lister({
    int? vehiculeId,
    int? conducteurId,
    int? stationId,
    StatutBonCarburant? statut,
    DateTime? dateDebut,
    DateTime? dateFin,
    String? recherche,
  }) async {
    final db = await DatabaseHelper.db;
    final conditions = <String>[];
    final valeurs = <Object>[];

    void filtrer(String condition, Object valeur) {
      conditions.add(condition);
      valeurs.add(valeur);
    }

    if (vehiculeId != null) filtrer('vehicule_id = ?', vehiculeId);
    if (conducteurId != null) filtrer('conducteur_id = ?', conducteurId);
    if (stationId != null) filtrer('station_id = ?', stationId);
    if (statut != null) filtrer('statut = ?', statut.name);

    if (dateDebut != null) {
      final debut = DateTime(dateDebut.year, dateDebut.month, dateDebut.day);
      filtrer('date_heure >= ?', debut.toIso8601String());
    }

    if (dateFin != null) {
      final lendemain = DateTime(dateFin.year, dateFin.month, dateFin.day + 1);
      filtrer('date_heure < ?', lendemain.toIso8601String());
    }

    if (recherche != null && recherche.isNotEmpty) {
      filtrer('numero_bon LIKE ?', '%$recherche%');
    }

    final lines = await db.query(
      _table,
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: valeurs.isEmpty ? null : valeurs,
      orderBy: 'date_heure DESC',
    );
    return lines.map(BonCarburant.fromMap).toList();
  }

  Future<int> modifier(BonCarburant bon) async {
    final db = await DatabaseHelper.db;
    return db.update(
      _table,
      {...bon.toMap(), 'statut_sync': enAttente},
      where: 'id = ?',
      whereArgs: [bon.id],
    );
  }

  Future<int> supprimer(int id) async {
    final db = await DatabaseHelper.db;
    return db.delete(_table, where: 'id =?', whereArgs: [id]);
  }

  Future<int> changerStatut(int id, StatutBonCarburant statut) async {
    final db = await DatabaseHelper.db;
    return db.update(
      _table,
      {'statut': statut.name, 'statut_sync': enAttente},
      where: 'id =?',
      whereArgs: [id],
    );
  }

  Future<List<BonCarburant>> listerNonSynchronises() async {
    final db = await DatabaseHelper.db;
    final lines = await db.query(
      _table,
      where: 'statut_sync = ?',
      whereArgs: [enAttente],
    );
    return lines.map(BonCarburant.fromMap).toList();
  }

  Future<int> marquerSynchronise(int id) async {
    final db = await DatabaseHelper.db;
    return db.update(
      _table,
      {'statut_sync': synchronise},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
