import 'models.dart';

// Starting content from the mockups. Everything here is a DRAFT until the doctor
// has corrected and approved it.

List<Medicine> draftMedicines() => [
      Medicine(
          id: 'para', salt: 'Paracetamol 650 mg', brands: ['Dolo 650', 'Calpol 650'],
          doses: ['1-0-1', '1-1-1', 'SOS'], food: 'after food', allergyGroup: '',
          sosEn: '1 tablet only when needed, at least 6 hours apart',
          sosHi: '1 गोली ज़रूरत पड़ने पर, कम से कम 6 घंटे के अंतर से'),
      Medicine(
          id: 'ors', salt: 'Oral rehydration salts', brands: ['Electral'], form: 'other', allergyGroup: '',
          fixedEn: 'Mix 1 sachet in 1 litre of clean water and sip through the day',
          fixedHi: '1 पैकेट 1 लीटर साफ़ पानी में घोलकर दिन भर थोड़ा-थोड़ा पिएं'),
      Medicine(
          id: 'cet', salt: 'Cetirizine 10 mg', brands: ['Cetzine', 'Okacet'], doses: ['0-0-1', 'SOS'],
          allergyGroup: '',
          sosEn: '1 tablet only when needed, at most once a day',
          sosHi: '1 गोली ज़रूरत पड़ने पर, दिन में एक बार से ज़्यादा नहीं'),
      Medicine(
          id: 'pan', salt: 'Pantoprazole 40 mg', brands: ['Pan 40', 'Pantocid 40'], doses: ['1-0-0', '1-0-1'],
          food: 'before food', allergyGroup: ''),
      Medicine(
          id: 'azi', salt: 'Azithromycin 500 mg', brands: ['Azithral 500', 'Azee 500'], doses: ['1-0-0'],
          days: [3, 5], allergyGroup: ''),
      Medicine(
          id: 'amox', salt: 'Amoxicillin 500 mg', brands: ['Mox 500', 'Novamox 500'], form: 'capsule',
          doses: ['1-1-1'], days: [5, 7, 10], allergyGroup: 'Penicillin'),
      Medicine(
          id: 'aml', salt: 'Amlodipine 5 mg', brands: ['Amlong 5', 'Amlopres 5'], doses: ['1-0-0', '0-0-1'],
          days: [30, 60, 90], allergyGroup: ''),
      Medicine(
          id: 'met', salt: 'Metformin 500 mg', brands: ['Glycomet 500', 'Glyciphage 500'],
          doses: ['1-0-1', '1-0-0'], days: [30, 60, 90], food: 'after food', allergyGroup: ''),
      Medicine(
          id: 'levo', salt: 'Levothyroxine 50 mcg', brands: ['Thyronorm 50', 'Eltroxin 50'], doses: ['1-0-0'],
          days: [30, 60, 90], food: 'on an empty stomach', allergyGroup: ''),
      Medicine(
          id: 'ator', salt: 'Atorvastatin 10 mg', brands: ['Atorva 10', 'Lipvas 10'], doses: ['0-0-1'],
          days: [30, 60, 90], allergyGroup: ''),
      Medicine(
          id: 'nitro', salt: 'Nitrofurantoin 100 mg SR', brands: ['Niftran 100', 'Martifur 100'], form: 'capsule',
          doses: ['1-0-1'], days: [5, 7], food: 'after food', allergyGroup: ''),
      Medicine(
          id: 'isab', salt: 'Ispaghula husk', brands: ['Sat-Isabgol', 'Naturolax'], form: 'other', allergyGroup: '',
          fixedEn: '2 teaspoons in a full glass of water at night',
          fixedHi: '2 चम्मच एक गिलास पानी में मिलाकर रात को लें'),
      Medicine(
          id: 'vitd', salt: 'Vitamin D3 60,000 IU', brands: ['Uprise-D3 60K', 'D-Rise 60K'], form: 'other',
          allergyGroup: '',
          fixedEn: '1 capsule once a week after food, for 8 weeks',
          fixedHi: '1 कैप्सूल हफ़्ते में एक बार खाने के बाद, 8 हफ़्ते तक'),
      ...draftTonics(),
    ];

/// Common vitamins and tonics, for adults.
List<Medicine> draftTonics() => [
      Medicine(
          id: 'bcom', salt: 'B-complex with vitamin C', brands: ['Becosules'], form: 'capsule', doses: ['1-0-0'],
          days: [10, 15, 30], food: 'after food', allergyGroup: ''),
      Medicine(
          id: 'b12', salt: 'Methylcobalamin (vitamin B12) 1500 mcg', brands: ['Nurokind-OD'], doses: ['1-0-0'],
          days: [30, 60, 90], food: 'after food', allergyGroup: ''),
      Medicine(
          id: 'iron', salt: 'Iron (ferrous ascorbate) 100 mg + folic acid 1.5 mg', brands: ['Orofer XT'],
          doses: ['1-0-0'], days: [30, 60, 90], food: 'after food', allergyGroup: ''),
      Medicine(
          id: 'folic', salt: 'Folic acid 5 mg', brands: ['Folvite'], doses: ['1-0-0'], days: [30, 60, 90],
          allergyGroup: ''),
      Medicine(
          id: 'calc', salt: 'Calcium 500 mg + vitamin D3 250 IU', brands: ['Shelcal 500'],
          doses: ['1-0-0', '1-0-1'], days: [30, 60, 90], food: 'after food', allergyGroup: ''),
      Medicine(
          id: 'vitc', salt: 'Vitamin C 500 mg', brands: ['Limcee', 'Celin 500'], doses: ['1-0-0'],
          days: [10, 15, 30], food: 'after food', allergyGroup: ''),
      Medicine(
          id: 'zinc', salt: 'Zinc 20 mg', doses: ['1-0-0'], days: [10, 14], food: 'after food', allergyGroup: ''),
      Medicine(
          id: 'multi', salt: 'Multivitamin with minerals', brands: ['Supradyn', 'Zincovit'], doses: ['1-0-0'],
          days: [15, 30], food: 'after food', allergyGroup: ''),
      Medicine(
          id: 'multisyr', salt: 'Multivitamin syrup', brands: ['Zincovit syrup'], form: 'other', allergyGroup: '',
          fixedEn: '2 teaspoons (10 ml) once a day after food, for 1 month',
          fixedHi: '2 चम्मच (10 ml) दिन में एक बार खाने के बाद, 1 महीने तक'),
      Medicine(
          id: 'ironsyr', salt: 'Iron tonic with folic acid and vitamin B12', brands: ['Dexorange'], form: 'other',
          allergyGroup: '',
          fixedEn: '3 teaspoons (15 ml) twice a day after food, for 1 month',
          fixedHi: '3 चम्मच (15 ml) दिन में दो बार खाने के बाद, 1 महीने तक'),
    ];

/// Fills in the usual first choice: generic, first dose, shortest course.
/// The list holds adult doses, so for a child the doctor writes the dose.
RxItem startItem(Medicine m, {bool child = false}) => RxItem(
      medicine: Medicine.fromJson(m.toJson()),
      dose: child || m.doses.isEmpty ? '' : m.doses.first,
      days: child || m.days.isEmpty ? 0 : m.days.first,
      own: child || (m.doses.isEmpty && m.fixedEn.isEmpty),
    );

List<Template> draftTemplates() {
  final meds = {for (final m in draftMedicines()) m.id: m};
  Template t(String id, String name, List<String> rx,
          {List<String> tests = const [], List<String> diets = const [], List<String> moves = const []}) =>
      Template(
          id: id, name: name, rx: [for (final r in rx) startItem(meds[r]!)], tests: tests, diets: diets, moves: moves);
  return [
    t('t01', 'Viral fever', ['para', 'ors'], diets: ['Fever'], moves: ['Rest']),
    t('t02', 'Cold and allergy', ['para', 'cet']),
    t('t03', 'Throat infection', ['para', 'amox'], diets: ['Throat pain']),
    t('t04', 'Lung infection', ['para', 'azi'], tests: ['Chest X-ray']),
    t('t05', 'Urine infection', ['nitro'], tests: ['Urine routine', 'Urine culture'], diets: ['Urine infection']),
    t('t06', 'Acidity', ['pan'], diets: ['Acidity'], moves: ['Vajrasana']),
    t('t07', 'Piles', ['isab'], diets: ['Piles'], moves: ['Walking']),
    t('t08', 'Pain', ['para'], moves: ['Back stretches']),
    t('t09', 'Bone, low vitamin D', ['vitd'], tests: ['Vitamin D', 'Calcium'], diets: ['Bones']),
    t('t10', 'Leg veins', [], tests: ['Leg vein Doppler'], moves: ['Leg care']),
    t('t11', 'BP review', ['aml'], diets: ['High BP'], moves: ['Walking', 'Slow breathing']),
    t('t12', 'Diabetes review', ['met'], diets: ['Diabetes'], moves: ['Walking', 'Light strength']),
    t('t13', 'Thyroid review', ['levo'], tests: ['Thyroid (TSH, free T4)'], diets: ['Thyroid']),
    t('t14', 'Cholesterol review', ['ator'],
        tests: ['Lipid profile', 'Liver function'], diets: ['Cholesterol'], moves: ['Walking']),
    t('t15', 'Liver review', [], tests: ['Liver function', 'Hepatitis B and C'], diets: ['Liver']),
  ];
}

/// The starting buttons. The doctor can change them in Settings.
const complaintList = [
  'Fever', 'Body ache', 'Headache', 'Cough', 'Cold', 'Sore throat', 'Breathlessness', 'Vomiting', 'Loose motions',
  'Stomach pain', 'Bleeding with stools', 'Burning urine', 'Joint pain', 'Back pain', 'Leg swelling',
];

/// Found by typing. A draft for the doctor to check, like the rest of this file.
const moreComplaints = [
  'Weakness or tiredness', 'Dizziness', 'Fainting', 'Weight loss', 'Weight gain', 'Poor appetite', 'Poor sleep',
  'Night sweats', 'Chills', 'Chest pain', 'Palpitations', 'Wheezing', 'Coughing blood', 'Acidity', 'Constipation',
  'Nausea', 'Gas or bloating', 'Difficulty swallowing', 'Vomiting blood', 'Black stools', 'Yellow eyes or skin',
  'Itching', 'Skin rash', 'Boils', 'Hair loss', 'Swelling or lump', 'Ear pain', 'Ear discharge', 'Reduced hearing',
  'Blocked nose', 'Sneezing', 'Nose bleed', 'Red eyes', 'Watery eyes', 'Blurred vision', 'Toothache', 'Mouth ulcers',
  'Passing urine often', 'Blood in urine', 'Difficulty passing urine', 'Excessive thirst', 'Irregular periods',
  'Heavy periods', 'Painful periods', 'Missed period', 'White discharge', 'Neck pain', 'Shoulder pain', 'Knee pain',
  'Muscle cramps', 'Numbness or tingling', 'Weakness of an arm or leg', 'Fits', 'Trembling', 'Injury or wound',
  'Burn', 'Animal bite', 'Insect bite', 'Anxiety or stress', 'Low mood', 'BP check', 'Sugar check',
  'Showing reports', 'Medicine refill', 'Medical certificate',
];

/// Other words that find a complaint.
const complaintWords = {
  'Fever': 'temperature bukhar',
  'Body ache': 'body pain',
  'Headache': 'migraine sir dard',
  'Cough': 'khansi',
  'Cold': 'runny nose zukam',
  'Sore throat': 'throat pain',
  'Breathlessness': 'shortness of breath difficulty breathing',
  'Vomiting': 'ulti',
  'Loose motions': 'diarrhoea diarrhea dast',
  'Stomach pain': 'abdominal pain abdomen pet dard',
  'Bleeding with stools': 'piles blood in stool',
  'Burning urine': 'urine infection',
  'Weakness or tiredness': 'fatigue kamzori',
  'Dizziness': 'giddiness vertigo chakkar',
  'Acidity': 'heartburn reflux',
  'Constipation': 'kabz',
  'Yellow eyes or skin': 'jaundice',
  'Itching': 'khujli',
  'Passing urine often': 'frequent urine',
  'Fits': 'seizure convulsion',
  'Animal bite': 'dog bite cat monkey',
  'Low mood': 'depression sadness',
  'Poor sleep': 'insomnia',
  'Irregular periods': 'menstrual',
  'Sugar check': 'diabetes',
  'BP check': 'blood pressure',
};
const examList = ['Chest clear', 'Throat red', 'Abdomen soft', 'Abdomen tender', 'Rash', 'Neck stiff', 'Pale'];
const illnessList = [
  'Diabetes', 'High BP', 'Asthma', 'Heart disease', 'Kidney disease', 'Liver disease', 'Thyroid', 'High cholesterol',
];

const diagnosisList = [
  'Viral fever (B34.9)',
  'Upper respiratory infection (J06.9)',
  'Acute tonsillitis (J03.9)',
  'Lower respiratory infection (J22)',
  'Allergic rhinitis (J30.4)',
  'Gastroenteritis (A09)',
  'Gastritis (K29.7)',
  'Acid reflux, GERD (K21.9)',
  'Piles, haemorrhoids (K64.9)',
  'Urinary tract infection (N39.0)',
  'Type 2 diabetes (E11.9)',
  'High blood pressure, hypertension (I10)',
  'Hypothyroidism (E03.9)',
  'High cholesterol, hyperlipidaemia (E78.5)',
  'Iron deficiency anaemia (D50.9)',
  'Vitamin D deficiency (E55.9)',
  'Low back pain (M54.5)',
  'Varicose veins of legs (I83.9)',
  'Fungal skin infection, tinea (B35.9)',
  'Acne (L70.9)',
  'Dengue (A97.9)',
  'Malaria (B54)',
  'Typhoid (A01.0)',
];

const testGroups = {
  'Fever and infection': ['CBC', 'Dengue NS1', 'Malaria test', 'Typhoid test', 'Blood culture', 'Throat swab', 'ESR and CRP'],
  'Blood and anaemia': [
    'CBC', 'Peripheral smear', 'Iron studies (ferritin)', 'Vitamin B12 and folate', 'Haemoglobin electrophoresis (HPLC)',
    'Clotting test (PT, INR)',
  ],
  'Sugar, BP and thyroid': [
    'Blood sugar', 'HbA1c', 'Lipid profile', 'Thyroid (TSH, free T4)', 'Kidney function', 'Potassium',
    'Urine albumin', 'ECG',
  ],
  'Stomach and liver': [
    'Liver function', 'Hepatitis B and C', 'Stool test', 'Stool hidden blood', 'H. pylori test', 'Ultrasound abdomen',
    'Proctoscopy', 'Colonoscopy', 'Endoscopy',
  ],
  'Kidney and urine': ['Urine routine', 'Urine culture', 'Kidney function', 'PSA', 'Ultrasound abdomen'],
  'Bones and veins': ['Uric acid', 'Vitamin D', 'Calcium', 'Bone X-ray', 'Leg vein Doppler'],
  'Chest': ['Chest X-ray', 'Sputum test with TB', 'CBC', 'ECG'],
  'Scans and biopsy': ['CT scan', 'MRI scan', 'Biopsy or FNAC', 'Pap smear', 'Body fluid test and culture'],
};

/// label: (English, Hindi)
const dietText = {
  'Fever': (
    'Light food such as khichdi, dal, curd and fruit. Drink plenty of fluids.',
    'खिचड़ी, दाल, दही और फल जैसा हल्का खाना लें। खूब तरल पिएं।'
  ),
  'Throat pain': (
    'Soft, warm food such as dal and soup. Avoid spicy and fried food.',
    'दाल और सूप जैसा नरम, गुनगुना खाना लें। तीखा और तला खाना न लें।'
  ),
  'Loose motions': (
    'Khichdi, curd rice and banana. Sip ORS after every loose motion.',
    'खिचड़ी, दही-चावल और केला लें। हर दस्त के बाद ORS पिएं।'
  ),
  'Acidity': (
    'Small meals on time. Less spicy and fried food, tea and coffee. Finish dinner 2 to 3 hours before bed.',
    'समय पर थोड़ा-थोड़ा खाएं। तीखा, तला खाना, चाय और कॉफ़ी कम लें। रात का खाना सोने से 2-3 घंटे पहले खाएं।'
  ),
  'Diabetes': (
    'No sugar, sweets or sweet drinks. Less rice and roti, more vegetables and dal. Do not skip meals.',
    'चीनी, मिठाई और मीठे पेय न लें। चावल और रोटी कम, सब्ज़ी और दाल ज़्यादा लें। खाना न छोड़ें।'
  ),
  'High BP': (
    'Less salt. Avoid pickle, papad, namkeen and packet food.',
    'नमक कम लें। अचार, पापड़, नमकीन और पैकेट वाला खाना न लें।'
  ),
  'Cholesterol': (
    'Less ghee, butter, vanaspati and fried food. More dal, vegetables, fruit and oats.',
    'घी, मक्खन, वनस्पति और तला खाना कम लें। दाल, सब्ज़ी, फल और ओट्स ज़्यादा लें।'
  ),
  'Thyroid': (
    'Normal balanced diet with iodised salt. Wait 30 to 60 minutes after the tablet before food or tea.',
    'आयोडीन वाले नमक के साथ सामान्य संतुलित खाना लें। गोली के 30-60 मिनट बाद ही खाना या चाय लें।'
  ),
  'Piles': (
    'More vegetables, fruit, dal and whole grains. Drink plenty of water. Less spicy food.',
    'सब्ज़ी, फल, दाल और साबुत अनाज ज़्यादा लें। खूब पानी पिएं। तीखा कम खाएं।'
  ),
  'Liver': (
    'No alcohol. Less fried and sweet food. Eat regular meals.',
    'शराब बिल्कुल न लें। तला और मीठा कम खाएं। समय पर खाना खाएं।'
  ),
  'Kidney disease': (
    'Less salt. No salt substitutes. Protein, fruit and fluids only as the doctor advises.',
    'नमक कम लें। नमक का विकल्प न लें। प्रोटीन, फल और तरल डॉक्टर की सलाह के अनुसार ही लें।'
  ),
  'Urine infection': ('Drink plenty of water through the day.', 'दिन भर खूब पानी पिएं।'),
  'Uric acid': (
    'No alcohol or sweet drinks. Less red meat and no liver or kidney meat. Drink plenty of water.',
    'शराब और मीठे पेय न लें। लाल मांस कम लें, कलेजी और गुर्दा न खाएं। खूब पानी पिएं।'
  ),
  'Bones': ('Milk, curd, paneer, ragi and til every day.', 'रोज़ दूध, दही, पनीर, रागी और तिल लें।'),
};

const moveText = {
  'Rest': (
    'Rest: sit with your back supported, or lie down comfortably. Relax your shoulders and breathe normally. '
        'Take short breaks between activities, then start again at a comfortable pace.',
    'आराम: पीठ को सहारा देकर बैठें या आराम से लेट जाएं। कंधे ढीले छोड़ें और सामान्य सांस लें। '
        'काम के बीच थोड़ा-थोड़ा आराम करें, फिर आराम की गति से दोबारा शुरू करें।'
  ),
  'Walking': (
    'Walking: start with 5 minutes on a flat, clear surface. Walk at a pace that lets you speak in full sentences. '
        'Add time slowly as it becomes easier.',
    'पैदल चलना: समतल और साफ़ जगह पर 5 मिनट से शुरू करें। इतनी गति से चलें कि पूरे वाक्य बोल सकें। '
        'आसान लगने लगे तो धीरे-धीरे समय बढ़ाएं।'
  ),
  'Light strength': (
    'Sit to stand: use a strong chair that cannot slide. Keep both feet flat, lean a little forward, stand up slowly, '
        'then sit down slowly. Use your hands for support if needed. Start with 3 to 5 times.',
    'कुर्सी से उठना-बैठना: मज़बूत कुर्सी लें जो फिसले नहीं। दोनों पैर ज़मीन पर रखें, थोड़ा आगे झुकें, धीरे से उठें, '
        'फिर धीरे से बैठें। ज़रूरत हो तो हाथों का सहारा लें। 3 से 5 बार से शुरू करें।'
  ),
  'Slow breathing': (
    'Slow breathing: sit comfortably with your feet flat. Breathe in gently through the nose and out through the mouth, '
        'counting slowly up to 5 each way if comfortable. Do not force or hold the breath.',
    'धीमी सांस: पैर ज़मीन पर रखकर आराम से बैठें। नाक से धीरे सांस लें और मुंह से छोड़ें। '
        'आराम से हो सके तो हर बार धीरे-धीरे 5 तक गिनें। ज़ोर न लगाएं और सांस न रोकें।'
  ),
  'Shavasana': (
    'Shavasana: lie on your back with your arms relaxed by your sides. If the lower back feels uncomfortable, put a '
        'pillow under the knees. Breathe normally for 1 to 3 minutes, then roll to one side and sit up slowly.',
    'शवासन: पीठ के बल लेटें, हाथ शरीर के पास ढीले रखें। कमर में तकलीफ़ हो तो घुटनों के नीचे तकिया रखें। '
        '1 से 3 मिनट सामान्य सांस लें, फिर करवट लेकर धीरे से बैठें।'
  ),
  'Vajrasana': (
    'Vajrasana: kneel on a mat and gently sit back towards your heels, hands on your thighs. Breathe normally for 10 to '
        '20 seconds if comfortable. If the knees or ankles hurt, stop and sit upright on a chair instead.',
    'वज्रासन: चटाई पर घुटनों के बल बैठें और धीरे से एड़ियों की ओर बैठें, हाथ जांघों पर रखें। आराम हो तो 10 से 20 सेकंड '
        'सामान्य सांस लें। घुटने या टखने में दर्द हो तो रुकें और कुर्सी पर सीधे बैठें।'
  ),
  'Back stretches': (
    'Pelvic tilt: lie on your back with the knees bent and feet flat. Gently press the lower back towards the floor, '
        'then let go. Start with 3 to 5 slow times.',
    'कमर का व्यायाम: पीठ के बल लेटें, घुटने मोड़ें और पैर ज़मीन पर रखें। कमर के निचले हिस्से को धीरे से ज़मीन की ओर '
        'दबाएं, फिर ढीला छोड़ें। धीरे-धीरे 3 से 5 बार से शुरू करें।'
  ),
  'Knee exercise': (
    'Knee straightening: sit on a steady chair. Slowly straighten one knee as far as is comfortable, then lower the foot. '
        'Start with 5 times for each leg, without weights.',
    'घुटने का व्यायाम: स्थिर कुर्सी पर बैठें। एक घुटना धीरे-धीरे उतना सीधा करें जितना आराम से हो, फिर पैर नीचे रखें। '
        'हर पैर से 5 बार से शुरू करें, बिना वज़न के।'
  ),
  'Leg care': (
    'Ankle pumps: sit with your heels supported. Pull your toes towards you, then point them away. Start with 10 slow '
        'times. If one leg has new swelling and pain, see a doctor urgently.',
    'टखने का व्यायाम: एड़ियों को सहारा देकर बैठें। पंजे अपनी ओर खींचें, फिर आगे की ओर करें। धीरे-धीरे 10 बार से शुरू करें। '
        'एक पैर में नई सूजन और दर्द हो तो तुरंत डॉक्टर को दिखाएं।'
  ),
};

/// A YouTube video for each exercise: its address ending, and who made it. All are in English.
/// The address is printed, and opens the video when tapped in the PDF.
const moveVideos = {
  'Rest': ('e9QavZvEF34', "St George's, Epsom and St Helier hospitals, UK"),
  'Walking': ('PwgdaxkY-Tk', 'Justin Agustin'),
  'Light strength': ('Dg20pIkkzh8', 'University Hospitals Plymouth NHS, UK'),
  'Slow breathing': ('IYTZwBzjNC0', 'NHS inform, Scotland'),
  'Shavasana': ('clk_xP1S9ZE', 'Sikana'),
  'Vajrasana': ('fSKBk9u9tP8', 'Ministry of Ayush, India'),
  'Back stretches': ('xbyk3ebdwRI', 'NHS inform, Scotland'),
  'Knee exercise': ('XvueUfN-LVw', 'NHS inform, Scotland'),
  'Leg care': ('IGCuvcG0fM0', 'Alexandra Hospital'),
};

/// Printed with any exercise other than rest.
const stopLine = (
  'Stop if you get sharp or worse pain, or dizziness, and contact the doctor. For chest pain or breathlessness, go to a hospital at once.',
  'तेज़ या बढ़ता दर्द हो या चक्कर आए तो रुकें और डॉक्टर से संपर्क करें। सीने में दर्द हो या सांस फूले तो तुरंत अस्पताल जाएं।',
);

/// Made-up people for trying the app.
(List<Patient>, List<Visit>) samplePeople(DateTime now) {
  final meds = {for (final m in draftMedicines()) m.id: m};
  Patient p(String id, String name, int age, String sex, String phone,
          {List<String> allergies = const [noneKnown],
          List<String> illnesses = const [],
          String guardian = ''}) =>
      Patient(
          id: 'sample-$id',
          name: '$name (sample)',
          phone: phone,
          age: age,
          ageOn: now,
          sex: sex,
          guardian: guardian,
          allergies: allergies,
          illnesses: illnesses,
          consentOn: now);
  final people = [
    p('1', 'Meena Joshi', 58, 'Female', '9800000001', illnesses: ['Diabetes', 'High BP']),
    p('2', 'Imran Sheikh', 41, 'Male', '9800000002'),
    p('3', 'Rahul Verma', 34, 'Male', '9800000003', allergies: ['Penicillin']),
    p('4', 'Arjun Das', 7, 'Male', '9800000005', allergies: ['Sulfa drugs'], guardian: 'Sunil Das'),
  ];
  Visit past(String id, int daysAgo, String dx, String med, String brand, String complaint, String bp, String kg,
          String advice) =>
      Visit(
        id: 'sample-v$id',
        patientId: 'sample-3',
        date: now.subtract(Duration(days: daysAgo)),
        status: VisitStatus.done,
        diagnosis: dx,
        note: complaint,
        vitals: {'BP': bp, 'Weight kg': kg},
        advice: advice,
        rx: [startItem(meds[med]!)..brand = brand],
      );
  return (
    people,
    [
      past('1', 290, 'Gastritis (K29.7)', 'pan', 'Pan 40', 'Burning in the upper abdomen for 1 week', '124/80', '69',
          'Avoid spicy food and late meals.'),
      past('2', 400, 'Acute tonsillitis (J03.9)', 'azi', 'Azithral 500', 'Sore throat and fever for 2 days', '118/76',
          '70', 'Drink warm fluids.'),
      for (final x in people) Visit(id: 'sample-t${x.id}', patientId: x.id, date: now),
    ],
  );
}

/// Common causes to tap, besides medicines.
const allergyExamples = <String, List<String>>{
  'Ingredient': ['Gelatin', 'Polyethylene glycol (PEG)', 'Polysorbate', 'Preservative', 'Lactose'],
  'Food': ['Milk protein', 'Egg', 'Peanut', 'Tree nuts', 'Soy', 'Wheat', 'Sesame', 'Fish', 'Shellfish', 'Red meat (alpha-gal)'],
  'Material or antiseptic': ['Latex', 'Chlorhexidine', 'Povidone iodine', 'Adhesive tape'],
  'Surroundings or insects': ['Pollen', 'Dust mites', 'Mould', 'Animal hair', 'Bee or wasp sting'],
};

const reactionSymptoms = [
  'Hives', 'Swelling of lips, tongue or face', 'Wheezing', 'Trouble breathing', 'Throat tightness', 'Fainting or low BP',
  'Rash', 'Fever with rash', 'Blisters or peeling skin', 'Mouth or eye sores', 'Itching', 'Vomiting', 'Loose motions',
  'Constipation',
];

/// The wording of a diet or exercise ([kind] is "diet" or "move"): a template's own if it has one, or the ready text.
(String, String)? adviceText(Wording texts, String kind, String name) => switch (texts['$kind:$name']) {
      [final en, final hi] => (en, hi),
      _ => kind == 'diet' ? dietText[name] : moveText[name],
    };
