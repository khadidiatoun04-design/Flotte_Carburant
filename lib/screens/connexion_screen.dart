import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import 'inscription_screen.dart';
import 'accueil_screen.dart';

class ConnexionScreen extends StatefulWidget {
  const ConnexionScreen({super.key});

  @override
  State<ConnexionScreen> createState() => _ConnexionScreenState();
}

class _ConnexionScreenState extends State<ConnexionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _chargement = false;

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  void _afficher(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _connecter() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _chargement = true);

    try {
      final utilisateur = await AuthService().connecter(
        _email.text,
        _motDePasse.text,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AccueilScreen(utilisateur: utilisateur),
        ),
      );
      // _afficher('Bienvenue ${utilisateur.prenom}');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _afficher(switch (e.code) {
        'invalid-credential' => 'E-mail ou mot de passe incorrect',
        'invalid-email' => 'E-mail invalide',
        'network-request-failed' => 'Pas de connexion Internet',
        'too-many-requests' => 'Trop d\'essais, réessayez plus tard',
        _ => 'Connexion impossible (${e.code})',
      });
    } catch (e) {
      if (!mounted) return;
      _afficher('Le service est indisponible, réessayez');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connexion')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.local_gas_station, size: 80),
              const SizedBox(height: 24),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'E-mail',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || !v.contains('@')
                    ? 'Saisissez un e-mail valide'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _motDePasse,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mot de passe',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.isEmpty
                    ? 'Saisissez votre mot de passe'
                    : null,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _chargement ? null : _connecter,
                child: _chargement
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Se connecter'),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const InscriptionScreen()),
                ),
                // onPressed: () => _afficher('Écran d\'inscription à venir'),
                child: const Text('Créer un compte'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
