import 'package:sqflite/sqflite.dart';

import '../models/station.dart';
import 'database_helper.dart';

class StationDao {
  static const _table = 'stations';

  Future<int> ajouter(Station station) async {
    final db = await DatabaseHelper.db;
    return db.insert(_table, station.toMap());
  }

  //READ
  Future<List<Station>> lister({bool activesSeulement = false}) async {
    final db = await DatabaseHelper.db;
    final lignes = await db.query(
      _table,
      where: activesSeulement ? 'actif = ?' : null,
      whereArgs: activesSeulement ? [1] : null,
      orderBy: 'nom',
    );
    return lignes.map(Station.fromMap).toList();
  }

  //UPDATE
  Future<int> modifier(Station station) async {
    final db = await DatabaseHelper.db;
    return db.update(
      _table,
      station.toMap(),
      where: 'id = ?',
      whereArgs: [station.id],
    );
  }

  //Activer ou desactiver
  Future<int> changerEtat(int id, bool actif) async {
    final db = await DatabaseHelper.db;
    return db.update(
      _table,
      {'actif': actif ? 1 : 0},
      where: 'id: ?',
      whereArgs: [id],
    );
  }

  //Les 5 stations du premier lancement
  Future<void> chargerStationInitiales() async {
    final db = await DatabaseHelper.db;
    final total = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $_table'),
    );
    if (total != 0) return;

    const donnees = [
      ['Station Oasis Thiès', 'Thiès', 'Route de Dakar'],
      ['Station Horizon Mbour', 'Mbour', 'Avenue Caroline Faye'],
      ['Station Teranga Rufisque', 'Rufisque', 'Route de Bargny'],
      ['Station Sahel Diamniadio', 'Diamniadio', 'Sortie Pôle urbain'],
      ['Station Baobab Kaolack', 'Kaolack', 'Route de Kaolack Centre'],
    ];
    for (final d in donnees) {
      await ajouter(Station(nom: d[0], ville: d[1], adresse: d[2]));
    }
  }
}
