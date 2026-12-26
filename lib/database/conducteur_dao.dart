import 'database_helper.dart';
import '../models/conducteur.dart';

class ConducteurDao {
  static const _table = 'conducteurs';

  //INSERTION
  Future<int> ajouter(Conducteur conducteur) async {
    final db = await DatabaseHelper.db;
    return db.insert(_table, conducteur.toMap());
  }

  //READ
  Future<List<Conducteur>> lister({String? recherche}) async {
    final db = await DatabaseHelper.db;
    final filtrer = recherche != null && recherche.isNotEmpty;
    final lines = await db.query(
      _table,
      where: filtrer ? 'nom LIKE ? OR prenom LIKE ?' : null,
      whereArgs: filtrer ? ['%$recherche%', '%$recherche%'] : null,
      orderBy: 'nom',
    );
    return lines.map(Conducteur.fromMap).toList();
  }

  //UPDATE
  Future<int> modifier(Conducteur conducteur) async {
    final db = await DatabaseHelper.db;
    return db.update(
      _table,
      conducteur.toMap(),
      where: 'id = ?',
      whereArgs: [conducteur.id],
    );
  }

  //DELETE
  Future<int> supprimer(Conducteur conducteur) async {
    final db = await DatabaseHelper.db;
    return db.delete(_table, where: 'id = ?', whereArgs: [conducteur.id]);
  }
}
