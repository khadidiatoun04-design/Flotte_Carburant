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
  bool _masque = true;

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
        _ => 'Connexion impossible : ${e.message}',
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
    const petrole = Color(0xFF0B4F5C);
    final bordure = OutlineInputBorder(borderRadius: BorderRadius.circular(12));

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: const AssetImage('assets/images/station.jpeg'),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    petrole.withValues(alpha: 0.75),
                    BlendMode.srcOver,
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 64, 24, 32),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Color(0xFFE86F24),
                    child: Icon(
                      Icons.local_gas_station,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Flotte Carburant',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Pilotez vos véhicules et vos bons de carburant.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                elevation: 0,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Connexion',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: 'Adresse e-mail',
                            prefixIcon: const Icon(Icons.mail_outline),
                            border: bordure,
                          ),
                          validator: (v) => v == null || !v.contains('@')
                              ? 'Saisissez un e-mail valide'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _motDePasse,
                          obscureText: _masque,
                          decoration: InputDecoration(
                            labelText: 'Mot de passe',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _masque
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () =>
                                  setState(() => _masque = !_masque),
                            ),
                            border: bordure,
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
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Se connecter'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const InscriptionScreen(),
                            ),
                          ),
                          child: const Text('Créer un compte'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
