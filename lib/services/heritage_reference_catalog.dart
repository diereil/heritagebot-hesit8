/// Source records checked against public museum, NHCP and Cebu references.
/// These entries are NOT injected into RAG until an administrator registers
/// them in Firestore with their Gemini embeddings.
class CuratedHeritageReference {
  final String id;
  final String siteId;
  final String title;
  final String sourceTitle;
  final String sourceUrl;
  final String content;

  const CuratedHeritageReference({
    required this.id,
    required this.siteId,
    required this.title,
    required this.sourceTitle,
    required this.sourceUrl,
    required this.content,
  });
}

class HeritageReferenceCatalog {
  static const List<CuratedHeritageReference> entries = [
    CuratedHeritageReference(
      id: 'casa_gorordo_museum',
      siteId: 'casa_gorordo',
      title: 'Casa Gorordo Museum: historical and cultural context',
      sourceTitle: 'Casa Gorordo Museum — About Us',
      sourceUrl:
          'https://www.casagorordomuseum.org/?elementor_library=about-hmag',
      content:
          'Casa Gorordo is a house museum in the historic Pari-an area '
          'of Cebu City. The museum preserves and interprets the heritage of '
          'a Cebuano household. Casa Gorordo was recognized as a National '
          'Historical Landmark in 1991.',
    ),
    CuratedHeritageReference(
      id: 'casa_gorordo_nhcp',
      siteId: 'casa_gorordo',
      title: 'Casa Gorordo: National Historical Landmark record',
      sourceTitle:
          'National Historical Commission of the Philippines — Casa Gorordo',
      sourceUrl:
          'https://philhistoricsites.nhcp.gov.ph/registry_database/casa-gorordo/',
      content:
          'The National Historical Commission of the Philippines registry '
          'identifies Casa Gorordo in Cebu as a National Historical Landmark. '
          'The landmark designation is documented by the national registry.',
    ),
    CuratedHeritageReference(
      id: 'fort_san_pedro_nhcp',
      siteId: 'fort_san_pedro',
      title: 'Fort San Pedro: documented historical marker',
      sourceTitle:
          'National Historical Commission of the Philippines — Fort San Pedro',
      sourceUrl:
          'https://philhistoricsites.nhcp.gov.ph/registry_database/fort-san-pedro/',
      content:
          'Fort San Pedro in Cebu City is a historic fortification. '
          'Its historical marker records that a 1739 official report '
          'described the fort as triangular in shape and made of stone '
          'and mortar.',
    ),
    CuratedHeritageReference(
      id: 'cebu_heritage_monument_gov',
      siteId: 'cebu_heritage_monument',
      title: 'Heritage of Cebu Monument in Pari-an',
      sourceTitle: 'Cebu Provincial Government — History of Cebu',
      sourceUrl: 'https://www.cebu.gov.ph/history/',
      content:
          'The Cebu Provincial Government heritage trail identifies '
          'the Heritage of Cebu Monument as a cultural heritage stop in '
          'the historic Pari-an district of Cebu City.',
    ),
    CuratedHeritageReference(
      id: 'cebu_heritage_monument_article',
      siteId: 'cebu_heritage_monument',
      title: 'Heritage of Cebu Monument and sculptural history',
      sourceTitle: 'MyCebu.ph — Heritage of Cebu Monument',
      sourceUrl: 'https://www.mycebu.ph/article/hertiage-of-cebu-monument/',
      content:
          'The Heritage of Cebu Monument is a sculptural work in '
          'Cebu City’s Pari-an district. The monument was designed by '
          'Filipino sculptor Eduardo Castrillo and depicts scenes '
          'associated with historical events in Cebu.',
    ),
  ];
}
