import 'package:material_ui/material_ui.dart';

import '../database/station_dao.dart';
import '../models/station.dart';

class StationFormScreen extends StatefulWidget {
  final Station? station; // null = ajout

  const StationFormScreen({super.key, this.station});

  @override
  State<StationFormScreen> createState() => _StationFormScreenState();
}

class _StationFormScreenState extends State<StationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.station?.nom);
  late final _ville = TextEditingController(text: widget.station?.ville);
  late final _adresse = TextEditingController(text: widget.station?.adresse);
  late final _contact = TextEditingController(text: widget.station?.contact);
  bool _enregistrement = false;

  @override
  void dispose() {
    _nom.dispose();
    _ville.dispose();
    _adresse.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _enregistrement = true);

    final station = Station(
      id: widget.station?.id,
      nom: _nom.text.trim(),
      ville: _ville.text.trim(),
      adresse: _adresse.text.trim(),
      contact: _contact.text.trim(),
      actif: widget.station?.actif ?? true,
    );

    try {
      final dao = StationDao();
      if (station.id == null) {
        await dao.ajouter(station);
      } else {
        await dao.modifier(station);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Erreur station : $e');
      if (!mounted) return;
      setState(() => _enregistrement = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enregistrement impossible')),
      );
    }
  }

  Widget _champ(
    String libelle,
    TextEditingController controleur, {
    bool obligatoire = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controleur,
        decoration: InputDecoration(
          labelText: libelle,
          border: const OutlineInputBorder(),
        ),
        validator: (v) => obligatoire && (v == null || v.trim().isEmpty)
            ? 'Champ obligatoire'
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.station == null ? 'Nouvelle station' : 'Modifier la station',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _champ('Nom', _nom),
              _champ('Ville', _ville),
              _champ('Adresse', _adresse),
              _champ('Contact', _contact, obligatoire: false),
              FilledButton(
                onPressed: _enregistrement ? null : _enregistrer,
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}