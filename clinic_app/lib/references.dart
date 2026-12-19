import 'guide.dart';

// Where the doctor can read about a diagnosis, its tests and treatment. ICMR's Standard Treatment Workflows come first
// because they are India's own. Every address was opened on 19 December 2026.

final _topics = <(RegExp, List<Source>)>[
  (
    RegExp(r'upper respiratory|common cold|\burti\b|bronchitis|lower respiratory'),
    const [
      (name: 'ICMR treatment workflow: Acute respiratory infections', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725963734_pulmonology_acute_respiratory_infections.pdf'),
    ]
  ),
  (
    RegExp(r'tonsil|pharyng|sore throat'),
    const [
      (name: 'ICMR treatment workflow: Pharyngitis and Sore Throat', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952349_ent_pharyngitis_and_sore_throat.pdf'),
      (name: 'NHS (UK): Tonsillitis', url: 'https://www.nhs.uk/conditions/tonsillitis/'),
    ]
  ),
  (
    RegExp(r'sinusitis'),
    const [
      (name: 'ICMR treatment workflow: Acute Rhinosinusitis', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952292_ent_acute_rhinosinusitis.pdf'),
    ]
  ),
  (
    RegExp(r'lower respiratory|pneumonia'),
    const [
      (name: 'ICMR treatment workflow: Severe pneumonia (children)', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952336_paediatrics_severe_pneumonia.pdf'),
      (name: 'MedlinePlus (US): Pneumonia', url: 'https://medlineplus.gov/pneumonia.html'),
    ]
  ),
  (
    RegExp(r'viral fever'),
    const [
      (name: 'MedlinePlus (US): Fever', url: 'https://medlineplus.gov/fever.html'),
      (name: 'MedlinePlus (US): Viral infections', url: 'https://medlineplus.gov/viralinfections.html'),
    ]
  ),
  (
    RegExp(r'allergic rhinitis'),
    const [
      (name: 'NHS (UK): Allergic rhinitis', url: 'https://www.nhs.uk/conditions/allergic-rhinitis/'),
    ]
  ),
  (
    RegExp(r'asthma'),
    const [
      (name: 'ICMR treatment workflow: Asthma', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952329_pulmonology_asthma.pdf'),
    ]
  ),
  (
    RegExp(r'copd|obstructive pulmonary'),
    const [
      (name: 'ICMR treatment workflow: COPD', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952329_pulmonology_chronic_obstructive_pulmonary_disease.pdf'),
    ]
  ),
  (
    RegExp(r'gastroenteritis|diarrh|loose motion'),
    const [
      (name: 'ICMR treatment workflow: Diarrhoea (children)', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952338_paediatrics_diarrhea.pdf'),
      (name: 'WHO: Diarrhoeal disease', url: 'https://www.who.int/news-room/fact-sheets/detail/diarrhoeal-disease'),
    ]
  ),
  (
    RegExp(r'gastritis'),
    const [
      (name: 'NIDDK (US): Gastritis and gastropathy', url: 'https://www.niddk.nih.gov/health-information/digestive-diseases/gastritis-gastropathy'),
    ]
  ),
  (
    RegExp(r'reflux|gerd'),
    const [
      (name: 'NIDDK (US): Acid reflux in adults', url: 'https://www.niddk.nih.gov/health-information/digestive-diseases/acid-reflux-ger-gerd-adults'),
    ]
  ),
  (
    RegExp(r'piles|haemorrhoid|hemorrhoid'),
    const [
      (name: 'NIDDK (US): Haemorrhoids', url: 'https://www.niddk.nih.gov/health-information/digestive-diseases/hemorrhoids'),
    ]
  ),
  (
    RegExp(r'urinary tract infection|cystitis|\buti\b'),
    const [
      (name: 'ICMR treatment workflow: Urinary tract infection', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1784807340_uti.pdf'),
    ]
  ),
  (
    RegExp(r'kidney stone|ureteric|renal colic|renal stone'),
    const [
      (name: 'ICMR treatment workflow: Renal & Ureteric Stones', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1768800256_renalanduretericstones3.pdf'),
    ]
  ),
  (
    RegExp(r'type 2 diabetes|diabetes mellitus type 2'),
    const [
      (name: 'ICMR treatment workflow: Type 2 diabetes', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1726567245_diabetes_mellitus_type_2.pdf'),
    ]
  ),
  (
    RegExp(r'hypertension|high blood pressure'),
    const [
      (name: 'WHO: Hypertension', url: 'https://www.who.int/news-room/fact-sheets/detail/hypertension'),
    ]
  ),
  (
    RegExp(r'hypothyroid'),
    const [
      (name: 'ICMR treatment workflow: Hypothyroidism', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1726567243_hypothyroidism.pdf'),
    ]
  ),
  (
    RegExp(r'cholesterol|lipidaemia|lipidemia'),
    const [
      (name: 'NHLBI (US): Blood cholesterol', url: 'https://www.nhlbi.nih.gov/health/blood-cholesterol'),
    ]
  ),
  (
    RegExp(r'anaemia|anemia'),
    const [
      (name: 'WHO: Anaemia', url: 'https://www.who.int/news-room/fact-sheets/detail/anaemia'),
    ]
  ),
  (
    RegExp(r'vitamin d deficiency'),
    const [
      (name: 'MedlinePlus (US): Vitamin D deficiency', url: 'https://medlineplus.gov/vitaminddeficiency.html'),
    ]
  ),
  (
    RegExp(r'back pain'),
    const [
      (name: 'ICMR treatment workflow: Lower Back Pain', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1726645314_7_low_back_pain.pdf'),
      (name: 'WHO: Low back pain', url: 'https://www.who.int/news-room/fact-sheets/detail/low-back-pain'),
    ]
  ),
  (
    RegExp(r'neck pain|cervical spondyl'),
    const [
      (name: 'ICMR treatment workflow: Neck Pain', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1726645314_8_neck_pain.pdf'),
    ]
  ),
  (
    RegExp(r'osteoarthritis|knee pain'),
    const [
      (name: 'ICMR treatment workflow: Osteoarthritis of Knee Joint', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1726645313_10_osteoarthritis.pdf'),
    ]
  ),
  (
    RegExp(r'gout'),
    const [
      (name: 'NHS (UK): Gout', url: 'https://www.nhs.uk/conditions/gout/'),
    ]
  ),
  (
    RegExp(r'varicose'),
    const [
      (name: 'ICMR treatment workflow: Varicose veins', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1726644017_7_image_guided_management_of_varicose_veins.pdf'),
    ]
  ),
  (
    RegExp(r'tinea|ringworm|fungal skin|dermatophyt'),
    const [
      (name: 'ICMR treatment workflow: Fungal skin infection (dermatophytosis)', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725967367_dermatophytoses.pdf'),
    ]
  ),
  (
    RegExp(r'acne'),
    const [
      (name: 'ICMR treatment workflow: Acne and rosacea', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725967368_acne_roseacea.pdf'),
    ]
  ),
  (
    RegExp(r'scabies'),
    const [
      (name: 'ICMR treatment workflow: Scabies', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725967365_scabies.pdf'),
    ]
  ),
  (
    RegExp(r'urticaria|hives'),
    const [
      (name: 'ICMR treatment workflow: Urticaria', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725967365_urticaria_and_angioedema.pdf'),
    ]
  ),
  (
    RegExp(r'eczema|dermatitis'),
    const [
      (name: 'ICMR treatment workflow: Eczema/Dermatitis', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725967367_eczema.pdf'),
    ]
  ),
  (
    RegExp(r'impetigo|cellulitis|boil|furuncle'),
    const [
      (name: 'ICMR treatment workflow: Bacterial skin infections', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725967368_bacterial_skin_infections.pdf'),
    ]
  ),
  (
    RegExp(r'dengue'),
    const [
      (name: 'ICMR treatment workflow: Dengue (children)', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952338_paediatrics_dengue_fever.pdf'),
      (name: 'WHO: Dengue', url: 'https://www.who.int/news-room/fact-sheets/detail/dengue-and-severe-dengue'),
    ]
  ),
  (
    RegExp(r'malaria'),
    const [
      (name: 'WHO: Guidelines for malaria', url: 'https://www.who.int/publications/i/item/guidelines-for-malaria'),
      (name: 'NCVBDC, Government of India', url: 'https://ncvbdc.mohfw.gov.in/'),
    ]
  ),
  (
    RegExp(r'typhoid|enteric fever'),
    const [
      (name: 'WHO: Typhoid', url: 'https://www.who.int/news-room/fact-sheets/detail/typhoid'),
    ]
  ),
  (
    RegExp(r'epilep|seizure'),
    const [
      (name: 'ICMR treatment workflow: Epilepsy', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952345_neurology_epilepsy.pdf'),
    ]
  ),
  (
    RegExp(r'headache|migraine'),
    const [
      (name: 'ICMR treatment workflow: Headache', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952344_neurology_headache.pdf'),
    ]
  ),
  (
    RegExp(r'stroke'),
    const [
      (name: 'ICMR treatment workflow: Stroke', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952342_neurology_stroke.pdf'),
    ]
  ),
  (
    RegExp(r'chronic kidney disease'),
    const [
      (name: 'ICMR treatment workflow: Chronic kidney disease', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1784807344_chronickidneydisease-updated.pdf'),
    ]
  ),
  (
    RegExp(r'heart failure'),
    const [
      (name: 'ICMR treatment workflow: Heart failure', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1768823345_cardiology_1-3.pdf'),
    ]
  ),
  (
    RegExp(r'angina|heart attack|coronary'),
    const [
      (name: 'ICMR treatment workflow: Stable angina', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1768823342_cardiology_1-6.pdf'),
      (name: 'ICMR treatment workflow: Heart attack (STEMI)', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1768823342_cardiology_1-5.pdf'),
    ]
  ),
  (
    RegExp(r'atrial fibrillation'),
    const [
      (name: 'ICMR treatment workflow: Atrial Fibrillation', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1768823343_cardiology_1-1.pdf'),
    ]
  ),
  (
    RegExp(r'jaundice|hepatitis'),
    const [
      (name: 'ICMR treatment workflow: Jaundice', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1726567564_jaundice.pdf'),
    ]
  ),
  (
    RegExp(r'anxiety'),
    const [
      (name: 'ICMR treatment workflow: Anxiety and OCD', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952333_psychiatry_anxiety_disorder.pdf'),
    ]
  ),
  (
    RegExp(r'depressi'),
    const [
      (name: 'ICMR treatment workflow: Depression', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952332_psychiatry_depression.pdf'),
    ]
  ),
  (
    RegExp(r'heavy menstrual|menorrhagia|heavy periods'),
    const [
      (name: 'ICMR treatment workflow: Heavy menstrual bleeding', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1768382529_updatedheavymenstrualbleeding.pdf'),
    ]
  ),
  (
    RegExp(r'otitis|ear discharge|otorrh'),
    const [
      (name: 'ICMR treatment workflow: Ear discharge', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952350_ent_otorrhoea.pdf'),
    ]
  ),
  (
    RegExp(r'epistaxis|nose bleed'),
    const [
      (name: 'ICMR treatment workflow: Nose bleed', url: 'https://www.icmr.gov.in/icmrobject/uploads/STWs/1725952351_ent_epistaxis.pdf'),
    ]
  ),
];

/// Pages about [diagnosis], or none when the app has no page for it.
List<Source> referencesFor(String diagnosis) {
  final d = diagnosis.toLowerCase();
  if (d.trim().length < 3) return const [];
  return {
    for (final (words, pages) in _topics)
      if (words.hasMatch(d)) ...pages,
  }.toList();
}
