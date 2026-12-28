import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../database/conducteur_dao.dart';
import '../models/conducteur.dart';

class ConducteurFormScreen extends StatefulWidget {
  final Conducteur? conducteur; // null = ajout

  const ConducteurFormScreen({super.key, this.conducteur});

  @override
  State<ConducteurFormScreen> createState() => _ConducteurFormScreenState();
}

class _ConducteurFormScreenState extends State<ConducteurFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.conducteur?.nom);
  late final _prenom = TextEditingController(text: widget.conducteur?.prenom);
  late final _telephone =
      TextEditingController(text: widget.conducteur?.telephone);
  late final _email = TextEditingController(text: widget.conducteur?.email);
  late final _permis =
      TextEditingController(text: widget.conducteur?.numeroPermis);

  @override
  void dispose() {
    _nom.dispose();
    _prenom.dispose();
    _telephone.dispose();
    _email.dispose();
    _permis.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    final permis = _permis.text.trim();

    final conducteur = Conducteur(
      id: widget.conducteur?.id,
      utilisateurId: widget.conducteur?.utilisateurId,
      nom: _nom.text.trim(),
      prenom: _prenom.text.trim(),
      telephone: _telephone.text.trim(),
      email: _email.text.trim().toLowerCase(),
      numeroPermis: permis.isEmpty ? null : permis,
    );

    try {
      final dao = ConducteurDao();
      if (conducteur.id == null) {
        await dao.ajouter(conducteur);
      } else {
        await dao.modifier(conducteur);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on DatabaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.isUniqueConstraintError()
            ? 'Cet e-mail est déjà utilisé'
            : 'Enregistrement impossible'),
      ));
    }
  }

  Widget _champ(
    String libelle,
    TextEditingController controleur, {
    TextInputType? clavier,
    bool obligatoire = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controleur,
        keyboardType: clavier,
        decoration: InputDecoration(
          labelText: libelle,
          border: const OutlineInputBorder(),
        ),
        validator: (v) {
          final texte = v?.trim() ?? '';
          if (obligatoire && texte.isEmpty) return 'Champ obligatoire';
          if (clavier == TextInputType.emailAddress && !texte.contains('@')) {
            return 'E-mail invalide';
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.conducteur == null
            ? 'Nouveau conducteur'
            : 'Modifier le conducteur'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _champ('Nom', _nom),
              _champ('Prénom', _prenom),
              _champ('Téléphone', _telephone, clavier: TextInputType.phone),
              _champ('E-mail', _email,
                  clavier: TextInputType.emailAddress),
              _champ('N° de permis (facultatif)', _permis,
                  obligatoire: false),
              FilledButton(
                onPressed: _enregistrer,
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}