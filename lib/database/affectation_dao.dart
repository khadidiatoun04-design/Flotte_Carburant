import 'database_helper.dart';

class AffectationDao {
  Future<void> affecter(int vehiculeId, int conducteurId) async {
    final db = await DatabaseHelper.db;
    final maintenant = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.update(
        'affectations',
        {'date_fin': maintenant},
        where: '(vehicule_id = ? OR conducteur_id = ?) AND date_fin IS NULL',
        whereArgs: [vehiculeId, conducteurId],
      );

      await txn.update(
        'vehicules',
        {'conducteur_id': null},
        where: 'conducteur_id = ?',
        whereArgs: [conducteurId],
      );

      await txn.insert('affectations', {
        'vehicule_id': vehiculeId,
        'conducteur_id': conducteurId,
        'date_debut': maintenant,
      });

      await txn.update(
        'vehicules',
        {'conducteur_id': conducteurId},
        where: 'id = ?',
        whereArgs: [vehiculeId],
      );
    });
  }

  Future<List<Map<String, dynamic>>> historique(int vehiculeId) async {
    final db = await DatabaseHelper.db;
    return db.rawQuery(
      '''
      SELECT a.date_debut , a.date_fin , c.nom,c.prenom 
      FROM affectations a 
      JOIN conducteurs c ON c.id = a.conducteur_id
      WHERE a.vehicule_id = ?
      ORDER BY a.date_debut DESC
     ''',
      [vehiculeId],
    );
  }
}
