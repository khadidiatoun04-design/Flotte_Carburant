import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../database/vehicule_dao.dart';
import '../models/vehicule.dart';

class VehiculeFormScreen extends StatefulWidget {
  final Vehicule? vehicule; // null = ajout

  const VehiculeFormScreen({super.key, this.vehicule});

  @override
  State<VehiculeFormScreen> createState() => _VehiculeFormScreenState();
}

class _VehiculeFormScreenState extends State<VehiculeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _immatriculation =
      TextEditingController(text: widget.vehicule?.immatriculation);
  late final _marque =
      TextEditingController(text: widget.vehicule?.marqueModele);
  late final _capacite = TextEditingController(
      text: widget.vehicule?.capaciteReservoir.toString());
  late final _kilometrage =
      TextEditingController(text: widget.vehicule?.kilometrage.toString());
  late String _type = widget.vehicule?.type ?? 'voiture';
  late String _carburant = widget.vehicule?.carburant ?? 'Gasoil';
  late EtatVehicule _etat = widget.vehicule?.etat ?? EtatVehicule.actif;

  @override
  void dispose() {
    _immatriculation.dispose();
    _marque.dispose();
    _capacite.dispose();
    _kilometrage.dispose();
    super.dispose();
  }

  double? _lireDecimal(String texte) =>
      double.tryParse(texte.trim().replaceAll(',', '.'));

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;

    final vehicule = Vehicule(
      id: widget.vehicule?.id,
      immatriculation: _immatriculation.text.trim().toUpperCase(),
      marqueModele: _marque.text.trim(),
      type: _type,
      carburant: _carburant,
      capaciteReservoir: _lireDecimal(_capacite.text)!,
      kilometrage: int.parse(_kilometrage.text.trim()),
      etat: _etat,
      conducteurId: widget.vehicule?.conducteurId,
    );

    try {
      final dao = VehiculeDao();
      if (vehicule.id == null) {
        await dao.ajouter(vehicule);
      } else {
        await dao.modifier(vehicule);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on DatabaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.isUniqueConstraintError()
            ? 'Cette immatriculation existe déjà'
            : 'Enregistrement impossible'),
      ));
    }
  }

  Widget _champ(
    String libelle,
    TextEditingController controleur, {
    TextInputType? clavier,
    String? Function(String)? controle,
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
          if (v == null || v.trim().isEmpty) return 'Champ obligatoire';
          return controle?.call(v);
        },
      ),
    );
  }

  Widget _liste<T>(
    String libelle,
    T valeur,
    List<T> choix,
    String Function(T) texte,
    void Function(T) surChoix,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<T>(
        initialValue: valeur,
        decoration: InputDecoration(
          labelText: libelle,
          border: const OutlineInputBorder(),
        ),
        items: [
          for (final c in choix)
            DropdownMenuItem(value: c, child: Text(texte(c))),
        ],
        onChanged: (v) {
          if (v != null) surChoix(v);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.vehicule == null
            ? 'Nouveau véhicule'
            : 'Modifier le véhicule'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _champ('Immatriculation', _immatriculation),
              _champ('Marque et modèle', _marque),
              _liste<String>('Type', _type,
                  ['voiture', 'camionnette', 'camion'], (v) => v,
                  (v) => _type = v),
              _liste<String>('Carburant', _carburant, ['Gasoil', 'Super'],
                  (v) => v, (v) => _carburant = v),
              _champ(
                'Capacité du réservoir (L)',
                _capacite,
                clavier:
                    const TextInputType.numberWithOptions(decimal: true),
                controle: (v) => (_lireDecimal(v) ?? 0) > 0
                    ? null
                    : 'Nombre positif attendu',
              ),
              _champ(
                'Kilométrage',
                _kilometrage,
                clavier: TextInputType.number,
                controle: (v) => (int.tryParse(v.trim()) ?? -1) >= 0
                    ? null
                    : 'Nombre entier attendu',
              ),
              _liste<EtatVehicule>('État', _etat, EtatVehicule.values,
                  (v) => v.name, (v) => _etat = v),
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