import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../database/conducteur_dao.dart';
import '../models/conducteur.dart';
import 'conducteur_form_screen.dart';

class ConducteursScreen extends StatefulWidget {
  const ConducteursScreen({super.key});

  @override
  State<ConducteursScreen> createState() => _ConducteursScreenState();
}

class _ConducteursScreenState extends State<ConducteursScreen> {
  final _dao = ConducteurDao();
  List<Conducteur> _conducteurs = [];
  String _recherche = '';

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final liste = await _dao.lister(recherche: _recherche);
    if (!mounted) return;
    setState(() => _conducteurs = liste);
  }

  Future<void> _ouvrirFormulaire([Conducteur? conducteur]) async {
    final modifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) => ConducteurFormScreen(conducteur: conducteur)),
    );
    if (modifie == true) await _charger();
  }

  Future<void> _supprimer(Conducteur conducteur) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer ${conducteur.prenom} ${conducteur.nom} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      await _dao.supprimer(conducteur);
      await _charger();
    } on DatabaseException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Suppression impossible : conducteur déjà utilisé'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Conducteurs')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Rechercher un conducteur',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (texte) {
                _recherche = texte.trim();
                _charger();
              },
            ),
          ),
          Expanded(
            child: _conducteurs.isEmpty
                ? const Center(child: Text('Aucun conducteur'))
                : ListView.builder(
                    itemCount: _conducteurs.length,
                    itemBuilder: (context, i) {
                      final c = _conducteurs[i];
                      return ListTile(
                        leading: const Icon(Icons.person),
                        title: Text('${c.prenom} ${c.nom}'),
                        subtitle: Text(c.telephone),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _supprimer(c),
                        ),
                        onTap: () => _ouvrirFormulaire(c),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _ouvrirFormulaire(),
        child: const Icon(Icons.add),
      ),
    );
  }
}