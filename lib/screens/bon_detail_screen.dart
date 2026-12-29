import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../database/bon_carburant_dao.dart';
import '../database/vehicule_dao.dart';
import '../models/bon_carburant.dart';
import '../services/ticket_parser.dart';
import 'bon_form_screen.dart';
import '../services/sync_service.dart';

String libelleStatut(StatutBonCarburant s) => switch (s) {
  StatutBonCarburant.cree => 'Créé',
  StatutBonCarburant.enAttenteValidation => 'En attente',
  StatutBonCarburant.valide => 'Validé',
  StatutBonCarburant.rejete => 'Rejeté',
};
Color couleurStatut(StatutBonCarburant s) => switch (s) {
  StatutBonCarburant.cree => Colors.blueGrey,
  StatutBonCarburant.enAttenteValidation => const Color(0xFFE86F24),
  StatutBonCarburant.valide => Colors.green,
  StatutBonCarburant.rejete => Colors.red,
};

class BonDetailScreen extends StatelessWidget {
  const BonDetailScreen({
    super.key,
    required this.bon,
    required this.vehicule,
    required this.conducteur,
    required this.station,
    required this.gestionnaire,
  });

  final BonCarburant bon;
  final String vehicule, conducteur, station;
  final bool gestionnaire;

  Future<void> _changer(BuildContext context, StatutBonCarburant s) async {
    await BonCarburantDao().changerStatut(bon.id!, s);
    if (s == StatutBonCarburant.valide && bon.vehiculeId != null) {
      await VehiculeDao().majKilometrage(bon.vehiculeId!, bon.kilometrage);
    }
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _supprimer(BuildContext context) async {
    final oui = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer ce bon ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (oui != true) return;

    await BonCarburantDao().supprimer(bon.id!);
    SyncService().supprimer(bon);
    final image = File(bon.cheminImage);
    if (await image.exists()) await image.delete();
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _modifier(BuildContext context) async {
    final donnees = DonneesTicket()
      ..numeroBon = bon.numeroBon
      ..dateHeure = bon.dateHeure
      ..carburant = bon.typeCarburant
      ..kilometrage = bon.kilometrage
      ..litres = bon.litres
      ..prixUnitaire = bon.prixUnitaire
      ..montant = bon.montant;

    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BonFormScreen(
          donnees: donnees,
          cheminImage: bon.cheminImage,
          bon: bon,
        ),
      ),
    );
    if (ok == true && context.mounted) Navigator.pop(context);
  }

  Widget _ligne(String label, String valeur) =>
      ListTile(dense: true, title: Text(label), trailing: Text(valeur));

  @override
  Widget build(BuildContext context) {
    final enAttente = bon.statut == StatutBonCarburant.enAttenteValidation;

    return Scaffold(
      appBar: AppBar(
        title: Text(bon.numeroBon),
        actions: [
          if (bon.statut != StatutBonCarburant.valide)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _modifier(context),
            ),
          if (gestionnaire || bon.statut != StatutBonCarburant.valide)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => _supprimer(context),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 300,
            child: InteractiveViewer(
              child: Image.file(
                File(bon.cheminImage),
                errorBuilder: (_, _, _) =>
                    const Center(child: Text('Photo indisponible')),
              ),
            ),
          ),
          _ligne('Statut', libelleStatut(bon.statut)),
          _ligne('Date', DateFormat('dd/MM/yyyy HH:mm').format(bon.dateHeure)),
          _ligne('Station', station),
          _ligne('Véhicule', vehicule),
          _ligne('Conducteur', conducteur),
          _ligne('Carburant', bon.typeCarburant),
          _ligne('Kilométrage', '${bon.kilometrage} km'),
          _ligne('Litres', '${bon.litres} L'),
          _ligne('Prix unitaire', '${bon.prixUnitaire.round()} FCFA'),
          _ligne('Montant', '${bon.montant.round()} FCFA'),
          _ligne(
            'Synchronisation',
            bon.statutSync == 'synchronise' ? 'Synchronisé' : 'En attente',
          ),
          if (gestionnaire && enAttente)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        _changer(context, StatutBonCarburant.rejete),
                    child: const Text('Rejeter'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () =>
                        _changer(context, StatutBonCarburant.valide),
                    child: const Text('Valider'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
