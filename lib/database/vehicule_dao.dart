import 'database_helper.dart';
import '../models/vehicule.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class VehiculeDao {
  static const _table = 'vehicules';

  //Ajouter des vehicules
  Future<int> ajouter(Vehicule vehicule) async {
    final db = await DatabaseHelper.db;
    return db.insert(_table, vehicule.toMap());
  }

  //READ
  Future<List<Vehicule>> lister({String? recherche}) async {
    final db = await DatabaseHelper.db;
    final filtrer = recherche != null && recherche.isNotEmpty;
    final lines = await db.query(
      _table,
      where: filtrer ? 'immatriculation LIKE ?' : null,
      whereArgs: filtrer ? ['%$recherche%'] : null,
      orderBy: 'immatriculation',
    );
    return lines.map(Vehicule.fromMap).toList();
  }

  //UPDATE
  Future<int> modifier(Vehicule vehicule) async {
    final db = await DatabaseHelper.db;
    return db.update(
      _table,
      vehicule.toMap(),
      where: 'id = ?',
      whereArgs: [vehicule.id],
    );
  }

  //DELETE
  Future<int> supprimer(Vehicule vehicule) async {
    final db = await DatabaseHelper.db;
    final n = await db.delete(
      _table,
      where: 'id = ?',
      whereArgs: [vehicule.id],
    );
    FirebaseFirestore.instance
        .collection(_table)
        .doc('${vehicule.id}')
        .delete()
        .ignore();
    return n;
  }

  Future<int> majKilometrage(int id, int km) async {
    final db = await DatabaseHelper.db;
    return db.update(
      _table,
      {'kilometrage': km},
      where: 'id = ? AND kilometrage < ?',
      whereArgs: [id, km],
    );
  }
}
