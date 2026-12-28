import 'package:material_ui/material_ui.dart';

import '../models/utilisateur.dart';
import '../services/auth_service.dart';
import 'accueil_screen.dart';
import 'connexion_screen.dart';

class DemarrageScreen extends StatefulWidget {
  const DemarrageScreen({super.key});

  @override
  State<DemarrageScreen> createState() => _DemarrageScreenState();
}

class _DemarrageScreenState extends State<DemarrageScreen> {
  late final Future<Utilisateur?> _profil = AuthService().profilConnecte();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Utilisateur?>(
      future: _profil,
      builder: (context, resultat) {
        if (resultat.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final utilisateur = resultat.data;
        if (utilisateur == null) return const ConnexionScreen();
        return AccueilScreen(utilisateur: utilisateur);
      },
    );
  }
}