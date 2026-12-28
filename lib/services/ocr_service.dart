import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  Future<String> lireTexte(String cheminImage) async {
    final lecteur = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final resultat = await lecteur.processImage(
        InputImage.fromFilePath(cheminImage),
      );

      // Toutes les lignes, triées de haut en bas
      final lignes = [for (final bloc in resultat.blocks) ...bloc.lines];
      lignes.sort((a, b) =>
          a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy));

      // Regrouper les morceaux situés à la même hauteur
      final rangees = <List<TextLine>>[];
      for (final ligne in lignes) {
        final memeHauteur = rangees.isNotEmpty &&
            (ligne.boundingBox.center.dy -
                        rangees.last.first.boundingBox.center.dy)
                    .abs() <
                ligne.boundingBox.height / 2;
        if (memeHauteur) {
          rangees.last.add(ligne);
        } else {
          rangees.add([ligne]);
        }
      }

      // Dans chaque rangée, lire de gauche à droite
      return rangees.map((rangee) {
        rangee.sort(
            (a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
        return rangee.map((l) => l.text).join(' ');
      }).join('\n');
    } finally {
      await lecteur.close();
    }
  }
}