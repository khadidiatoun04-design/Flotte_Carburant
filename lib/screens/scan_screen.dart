import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/ocr_service.dart';
import '../services/ticket_parser.dart';
import 'bon_form_screen.dart';
import '../services/sync_service.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _picker = ImagePicker();
  File? _image;
  String _texte = '';
  DonneesTicket? _donnees;
  bool _enCours = false;

  @override
  void initState() {
    super.initState();
    SyncService().synchroniser();
  }

  Future<void> _choisir(ImageSource source) async {
    try {
      final fichier = await _picker.pickImage(source: source);
      if (fichier == null || !mounted) return; // annulé
      setState(() {
        _image = File(fichier.path);
        _texte = '';
        _enCours = true;
        _donnees = null;
      });

      final texte = await OcrService().lireTexte(fichier.path);
      if (!mounted) return;
      final donnees = TicketParser().analyser(texte);
      setState(() {
        _texte = donnees.toString();
        _donnees = donnees;
      });
    } catch (e) {
      debugPrint('Erreur scan : $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de lire le ticket')),
      );
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  Future<void> _verifier() async {
    final enregistre = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BonFormScreen(donnees: _donnees!, cheminImage: _image!.path),
      ),
    );
    if (enregistre == true && mounted) {
      setState(() {
        _image = null;
        _donnees = null;
        _texte = '';
      });
    }
  }

  Widget _carte(Widget enfant) => Card(
    elevation: 0,
    color: Colors.white,
    child: Padding(padding: const EdgeInsets.all(16), child: enfant),
  );

  @override
  Widget build(BuildContext context) {
    const orange = Color(0xFFE86F24);

    return Scaffold(
      appBar: AppBar(title: const Text('Scanner un ticket')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Ajoutez la photo du reçu puis vérifiez les informations.',
          ),
          const SizedBox(height: 12),
          _carte(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Photo du reçu',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 260,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7F8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF0B4F5C)),
                  ),
                  child: _image == null
                      ? InkWell(
                          onTap: () => _choisir(ImageSource.camera),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: Color(0xFFFDECE1),
                                child: Icon(Icons.photo_camera, color: orange),
                              ),
                              SizedBox(height: 12),
                              Text('Prendre en photo ou importer'),
                            ],
                          ),
                        )
                      : InteractiveViewer(child: Image.file(_image!)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _enCours
                            ? null
                            : () => _choisir(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Caméra'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _enCours
                            ? null
                            : () => _choisir(ImageSource.gallery),
                        icon: const Icon(Icons.photo),
                        label: const Text('Galerie'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_enCours) const LinearProgressIndicator(),
          if (_donnees != null) ...[
            _carte(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Informations lues',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(_texte),
                ],
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: orange),
              onPressed: _verifier,
              icon: const Icon(Icons.check),
              label: const Text('Vérifier et enregistrer'),
            ),
          ],
        ],
      ),
    );
  }
}
