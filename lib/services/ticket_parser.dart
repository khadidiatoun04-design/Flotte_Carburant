class DonneesTicket {
  String? station, numeroBon, plaque, conducteur, carburant;
  DateTime? dateHeure;
  int? kilometrage;
  double? litres, prixUnitaire, montant;

  @override
  String toString() =>
      'Station : $station\n'
      'Bon : $numeroBon\n'
      'Date : $dateHeure\n'
      'Plaque : $plaque\n'
      'Conducteur : $conducteur\n'
      'Carburant : $carburant\n'
      'Kilométrage : $kilometrage\n'
      'Litres : $litres\n'
      'Prix unitaire : $prixUnitaire\n'
      'Montant : $montant';
}

class TicketParser {
  DonneesTicket analyser(String texte) {
    RegExpMatch? chercher(String motif) =>
        RegExp(motif, caseSensitive: false).firstMatch(texte);

    String? valeur(String motif) => chercher(motif)?.group(1)?.trim();

    // "64 175" -> 64175 ; "85,00" -> 85.0
    double? nombre(String? s) => s == null
        ? null
        : double.tryParse(s.replaceAll(' ', '').replaceAll(',', '.'));

    final donnees = DonneesTicket()
      ..station = chercher(r'STATION[ \t]+.+')?.group(0)?.trim()
      ..conducteur = valeur(r'Conducteur[ \t]*:?[ \t]*(.+)')
      ..carburant = valeur(r'Produit[ \t]*:?[ \t]*(.+)')?.toUpperCase()
      ..kilometrage = nombre(
        valeur(r'Kilom\S*[ \t]*:?[ \t]*(\d[\d ]*)[ \t]*km'),
      )?.toInt()
      ..litres = nombre(valeur(r'Quantit\S*[ \t]*:?[ \t]*(\d+(?:[.,]\d+)?)'))
      ..prixUnitaire = nombre(
        valeur(r'Prix[ \t]*unit[a-z]*\.?[ \t]*:?[ \t]*(\d[\d ]*)'),
      )
      ..montant = nombre(valeur(r'TOTAL[ \t]*:?[ \t]*(\d[\d ]*)'));

    final bon = chercher(r'BC[ \t]*-[ \t]*(\d{4})[ \t]*-[ \t]*(\d+)');
    if (bon != null) donnees.numeroBon = 'BC-${bon[1]}-${bon[2]}';

    final plaque = chercher(
      r'\b([A-Z]{2})[ \t]*-[ \t]*(\d{4})[ \t]*-[ \t]*([A-Z]{2})\b',
    );
    if (plaque != null) {
      donnees.plaque = '${plaque[1]}-${plaque[2]}-${plaque[3]}'.toUpperCase();
    }

    final date = chercher(
      r'(\d{2})/(\d{2})/(\d{4})[ \t]+(\d{2})[ \t]*:[ \t]*(\d{2})',
    );
    if (date != null) {
      donnees.dateHeure = DateTime(
        int.parse(date[3]!),
        int.parse(date[2]!),
        int.parse(date[1]!),
        int.parse(date[4]!),
        int.parse(date[5]!),
      );
    }

    return donnees;
  }
}
