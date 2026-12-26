import '../models/utilisateur.dart';
import 'database_helper.dart';

class UtilisateurDao {
  static const _table = 'utilisateurs';

  Future<int> ajouter(Utilisateur utilisateur) async {
    final db = await DatabaseHelper.db;
    return db.insert(_table, utilisateur.toMap());
  }

  //RECHERCHE PAR UID
  Future<Utilisateur?> trouverParUid(String uid) async {
    final db = await DatabaseHelper.db;
    final lignes = await db.query(
      _table,
      where: 'uid_distant = ?',
      whereArgs: [uid],
      limit: 1,
    );
    return lignes.isEmpty ? null : Utilisateur.fromMap(lignes.first);
  }

  //UPDATE
  Future<int> mettreAJour(Utilisateur utilisateur) async {
    final db = await DatabaseHelper.db;
    return db.update(
      _table,
      utilisateur.toMap(),
      where: 'id = ?',
      whereArgs: [utilisateur.id],
    );
  }
}
