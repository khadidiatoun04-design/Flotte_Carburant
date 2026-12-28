import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import 'accueil_screen.dart';

class InscriptionScreen extends StatefulWidget {
  const InscriptionScreen({super.key});

  @override
  State<InscriptionScreen> createState() => _InscriptionScreenState();
}

class _InscriptionScreenState extends State<InscriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _adresse = TextEditingController();
  final _telephone = TextEditingController();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _chargement = false;

  @override
  void dispose() {
    for (final c in [
      _nom,
      _prenom,
      _adresse,
      _telephone,
      _email,
      _motDePasse,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _afficher(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _inscrire() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _chargement = true);

    try {
      final utilisateur = await AuthService().inscrire(
        nom: _nom.text,
        prenom: _prenom.text,
        adresse: _adresse.text,
        telephone: _telephone.text,
        email: _email.text,
        motDePasse: _motDePasse.text,
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => AccueilScreen(utilisateur: utilisateur),
        ),
        (route) => false,
      );
      // _afficher('Compte créé avec succès');
      // Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _afficher(switch (e.code) {
        'email-already-in-use' => 'Cet e-mail est déjà utilisé',
        'weak-password' => 'Mot de passe trop faible',
        'invalid-email' => 'E-mail invalide',
        'network-request-failed' => 'Pas de connexion Internet',
        _ => 'Inscription impossible (${e.code})',
      });
    } catch (e) {
      debugPrint('Erreur inscription : $e');
      if (!mounted) return;
      _afficher('Le service est indisponible, réessayez');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Widget _champ(
    String libelle,
    TextEditingController controleur, {
    TextInputType? clavier,
    bool cache = false,
    String? Function(String)? controle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controleur,
        keyboardType: clavier,
        obscureText: cache,
        decoration: InputDecoration(
          labelText: libelle,
          border: const OutlineInputBorder(),
        ),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return 'Champ obligatoire';
          return controle?.call(v);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un compte')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _champ('Nom', _nom),
              _champ('Prénom', _prenom),
              _champ('Adresse', _adresse),
              _champ('Téléphone', _telephone, clavier: TextInputType.phone),
              _champ(
                'E-mail',
                _email,
                clavier: TextInputType.emailAddress,
                controle: (v) => v.contains('@') ? null : 'E-mail invalide',
              ),
              _champ(
                'Mot de passe',
                _motDePasse,
                cache: true,
                controle: (v) => v.length >= 6 ? null : '6 caractères minimum',
              ),
              FilledButton(
                onPressed: _chargement ? null : _inscrire,
                child: _chargement
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text("S'inscrire"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
