import 'package:material_ui/material_ui.dart';

import '../models/utilisateur.dart';
import '../services/auth_service.dart';
import 'connexion_screen.dart';
import 'station_screen.dart';
import 'vehicule_screen.dart';
import 'conducteur_screen.dart';
import 'scan_screen.dart';
import 'bons_sreen.dart';

class AccueilScreen extends StatelessWidget {
  final Utilisateur utilisateur;

  const AccueilScreen({super.key, required this.utilisateur});

  Future<void> _deconnecter(BuildContext context) async {
    await AuthService().deconnecter();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const ConnexionScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final gestionnaire = utilisateur.role == Role.gestionnaire;
    final menus = gestionnaire
        ? [
            'Scanner un ticket',
            'Stations',
            'Véhicules',
            'Conducteurs',
            'Bons',
            'Tableau de bord',
          ]
        : ['Scanner un ticket', 'Mes bons'];

    return Scaffold(
      appBar: AppBar(
        title: Text('Bonjour ${utilisateur.prenom}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: () => _deconnecter(context),
          ),
        ],
      ),
      body: ListView(
        children: [
          for (final menu in menus)
            ListTile(
              title: Text(menu),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                final Widget? ecran = switch (menu) {
                  'Stations' => const StationsScreen(),
                  'Véhicules' => const VehiculesScreen(),
                  'Conducteurs' => const ConducteursScreen(),
                  'Scanner un ticket' => const ScanScreen(),
                  'Bons' || 'Mes bons' => const BonsScreen(),
                  _ => null,
                };
                if (ecran != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ecran),
                  );
                } else {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('$menu : à venir')));
                }
              },
              // onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              //   SnackBar(content: Text('$menu : à venir')),
              // ),
            ),
        ],
      ),
    );
  }
}
