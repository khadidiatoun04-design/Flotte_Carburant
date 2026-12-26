import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static Database? _db;
  static Future<Database> get db async => _db ??= await _ouvrir();

  static Future<Database> _ouvrir() async {
    final chemin = join(await getDatabasesPath(), 'flotte.db');
    return openDatabase(
      chemin,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE stations (
          id INTEGER PRIMARY KEY AUTOINCREMENT , 
          nom TEXT NOT NULL , 
          adresse TEXT NOT NULL, 
          ville TEXT NOT NULL, 
          contact TEXT , 
          actif INTEGER NOT NULL DEFAULT 1
        )''');

        await db.execute(''' CREATE TABLE utilisateurs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nom TEXT NOT NULL,
          prenom TEXT NOT NULL,
          adresse TEXT NOT NULL,
          telephone TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE,
          role TEXT NOT NULL,
          uid_distant TEXT UNIQUE
        )

      ''');

        await db.execute(''' CREATE TABLE conducteurs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          utilisateur_id INTEGER ,
          nom TEXT NOT NULL,
          prenom TEXT NOT NULL,
          telephone TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE,
          numero_permis TEXT,
          FOREIGN KEY (utilisateur_id) REFERENCES utilisateurs(id)
          )
      ''');

        await db.execute(''' CREATE TABLE vehicules (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          conducteur_id INTEGER,
          immatriculation TEXT NOT NULL UNIQUE,
          marque_modele TEXT NOT NULL,
          type TEXT NOT NULL,
          carburant TEXT NOT NULL,
          capacite_reservoir REAL NOT NULL,
          kilometrage INTEGER NOT NULL,
          etat TEXT NOT NULL CHECK (etat IN ('actif' , 'immobile' , 'maintenance')),
          FOREIGN KEY (conducteur_id) REFERENCES conducteurs(id)
          
          )
        ''');

        await db.execute(''' CREATE TABLE bons_carburant(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          numero_bon TEXT NOT NULL UNIQUE,
          date_heure TEXT NOT NULL,
          vehicule_id INTEGER,
          conducteur_id INTEGER,
          station_id INTEGER,
          type_carburant TEXT NOT NULL,
          litres REAL NOT NULL,
          prix_unitaire REAL NOT NULL,
          montant REAL NOT NULL,
          kilometrage INTEGER NOT NULL,
          statut TEXT NOT NULL CHECK (statut IN ('cree', 'enAttenteValidation' , 'valide' , 'rejete')),
          chemin_image TEXT NOT NULL,
          statut_sync TEXT NOT NULL,
          FOREIGN KEY (vehicule_id) REFERENCES vehicules(id),
          FOREIGN KEY (conducteur_id) REFERENCES conducteurs(id),
          FOREIGN KEY (station_id) REFERENCES stations(id)

        )
        ''');

        await db.execute(''' CREATE TABLE affectations (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          vehicule_id INTEGER NOT NULL,
          conducteur_id INTEGER NOT NULL,
          date_debut TEXT NOT NULL ,
          date_fin TEXT ,
          FOREIGN KEY (vehicule_id) REFERENCES vehicules(id)          
          FOREIGN KEY (conducteur_id) REFERENCES conducteurs(id)
        )
        ''');
      },
    );
  }
}
