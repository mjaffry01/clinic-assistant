import 'models.dart';
import 'regulatory.dart';

// What the doctor is told about a medicine: benefit, trade-off, reference dose and where each comes from.
// Doses are for adults and were read on 19 December 2026 from the pages named in [sources]. Most are United States
// prescribing labels (DailyMed) or the NHS, not Indian labels. DRAFT until the doctor has checked them.

const guideCheckedOn = '2026-12-19';

typedef Source = ({String name, String url});

/// A dose from a reference. With [pattern], one tablet or capsule of [mg] gives it, so it can be used with one tap.
class Regimen {
  final String use, dose, pattern;
  final double mg;
  final int days;
  const Regimen(this.use, this.dose, {this.mg = 0, this.pattern = '', this.days = 0});
}

class DrugGuide {
  final String name, benefit, tradeOff, take, avoid;
  final List<Regimen> doses;

  /// The most in a day, in mg, and what that limit is for. 0 when the source gives none.
  final double maxMg;
  final String maxFor;

  /// What changes for people over 65, and in pregnancy.
  final String older, pregnancy;

  /// Words in a long-term illness, and what to do about it.
  final Map<String, String> illness;
  final List<Source> sources;
  const DrugGuide(this.name,
      {required this.benefit,
      required this.tradeOff,
      required this.take,
      required this.avoid,
      this.doses = const [],
      this.maxMg = 0,
      this.maxFor = '',
      this.older = '',
      this.pregnancy = '',
      this.illness = const {},
      required this.sources});
}

Source _label(String id) =>
    (name: 'US prescribing label, DailyMed', url: 'https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=$id');
Source _nhs(String page) => (name: 'NHS', url: 'https://www.nhs.uk/$page/');
Source _medline(String id) => (name: 'MedlinePlus', url: 'https://medlineplus.gov/druginfo/meds/$id.html');

const _nsaidIllness = {
  'kidney': 'Can worsen kidney disease. Avoid if it is moderate or severe.',
  'heart': 'Raises the risk of heart attack and stroke. Look for another painkiller.',
  'bp': 'Can raise BP and weaken BP medicines.',
  'asthma': 'Can set off asthma in people sensitive to aspirin or similar painkillers.',
  'liver': 'Can harm the liver. Use the lowest dose, if at all.',
  'ulcer': 'Can make an ulcer bleed.',
};
const _nsaidAvoid = 'Past allergy or asthma from aspirin or a similar painkiller, stomach ulcer or bleeding, serious kidney or '
    'heart disease. Do not give two of these painkillers together.';
const _nsaidOlder = 'Over 65, bleeding and kidney harm are more likely. Use the lowest dose for the shortest time.';
const _nsaidPregnancy = 'Avoid from 20 weeks of pregnancy, unless a specialist advises it.';

/// By ingredient, as [ingredientsOf] writes it.
final drugGuides = <String, DrugGuide>{
  'amoxicillin': DrugGuide('Amoxicillin',
      benefit: 'Treats infections caused by susceptible bacteria, such as some ear, throat and chest infections.',
      tradeOff: 'Diarrhoea and rash are common. It does nothing for a cold or other viral illness.',
      take: 'Space the doses evenly through the day. Continue for 2 to 3 days after symptoms settle, and for at least 10 days '
          'for a streptococcal infection.',
      avoid: 'Allergy to a penicillin, or a serious reaction to a cephalosporin.',
      doses: const [
        Regimen('Ear, nose, throat, skin or urine infection, mild or moderate', '500 mg every 12 hours, or 250 mg every 8 hours',
            mg: 500, pattern: '1-0-1'),
        Regimen('The same, severe, or a chest infection', '500 mg every 8 hours, or 875 mg every 12 hours', mg: 500, pattern: '1-1-1'),
      ],
      maxMg: 1750,
      maxFor: 'for most infections (H. pylori treatment uses more)',
      illness: const {'kidney': 'In severe kidney disease (GFR below 30), do not use the 875 mg dose, and give it less often.'},
      sources: [_label('156ef8e9-b6e4-4512-865f-7139c90c8f9b'), _nhs('medicines/amoxicillin')]),
  'ceftriaxone': DrugGuide('Ceftriaxone',
      benefit: 'Injection for serious bacterial infections, such as suspected bacterial meningitis, usually in hospital.',
      tradeOff: 'It must be injected, and a serious allergic reaction is possible.',
      take: 'Into a vein or muscle, given by a health professional. Never mix it with fluids that contain calcium.',
      avoid: 'Allergy to a cephalosporin. Newborns who are premature, jaundiced or need calcium into a vein.',
      doses: const [Regimen('Most infections', '1 to 2 g a day, once or split into two')],
      maxMg: 4000,
      illness: const {'kidney': 'With severe kidney and liver disease together, keep to 2 g a day at most.'},
      sources: [_label('85ce4f8b-77e0-48bf-9f57-93f1478befa2'), _medline('a685032')]),
  'sulfamethoxazole': DrugGuide('Co-trimoxazole (sulfamethoxazole + trimethoprim)',
      benefit: 'Treats urine and some other infections caused by susceptible bacteria.',
      tradeOff: 'Can raise potassium, strengthen warfarin and cause a serious rash.',
      take: 'Every 12 hours, with plenty of water. Check kidney function and potassium when there is a risk.',
      avoid: 'Reaction to a sulfa drug or trimethoprim, anaemia from lack of folate, and babies under 2 months.',
      doses: const [
        Regimen('Urine infection', '800 mg + 160 mg every 12 hours for 10 to 14 days', mg: 800, pattern: '1-0-1', days: 10),
      ],
      maxMg: 1600,
      maxFor: 'for a urine infection, counted as sulfamethoxazole',
      pregnancy: 'Avoid unless there is no better choice.',
      illness: const {'kidney': 'Halve the dose if creatinine clearance is 15 to 30. Do not use it below 15. Check potassium.'},
      sources: [_label('7f82e5e0-b627-a3f3-e053-2991aa0abaa5'), _medline('a684026')]),
  'azithromycin': DrugGuide('Azithromycin',
      benefit: 'Treats some chest, sinus, throat and skin infections, and can be used in most penicillin allergies.',
      tradeOff: 'Stomach upset is common. It can rarely cause a dangerous heart rhythm. Resistance is a growing problem.',
      take: 'Once a day at the same time. The NHS advises capsules and tablets 1 hour before or 2 hours after food.',
      avoid: 'Allergy to a macrolide, or jaundice or liver trouble from azithromycin before. Review a known long QT.',
      doses: const [
        Regimen('Bacterial sinusitis, or a flare of COPD', '500 mg once a day for 3 days', mg: 500, pattern: '1-0-0', days: 3),
        Regimen('Mild pneumonia, skin infection, or throat infection when first choices do not suit',
            '500 mg on day 1, then 250 mg once a day on days 2 to 5'),
      ],
      maxMg: 500,
      maxFor: 'for a daily course (some infections need a single 1 g or 2 g dose)',
      illness: const {'heart': 'Can disturb the heart rhythm. Check for a long QT and other medicines that lengthen it.'},
      sources: [
        _label('2a8010dc-700f-45d3-94ca-ebe4a51acc1b'),
        _nhs('medicines/azithromycin/how-and-when-to-take-azithromycin'),
      ]),
  'ciprofloxacin': DrugGuide('Ciprofloxacin',
      benefit: 'Treats some complicated urine, bowel and bone infections.',
      tradeOff: 'Can cause lasting harm to tendons, nerves and mood. Keep it for when a safer antibiotic will not do.',
      take: 'Every 12 hours. Keep it apart from antacids, iron, zinc and calcium, which block it.',
      avoid: 'Use with tizanidine, allergy to a quinolone, or myasthenia gravis.',
      doses: const [
        Regimen('Simple bladder infection', '250 mg every 12 hours for 3 days', mg: 250, pattern: '1-0-1', days: 3),
        Regimen('Other urine infection', '250 to 500 mg every 12 hours for 7 to 14 days', mg: 500, pattern: '1-0-1', days: 7),
        Regimen('Infectious diarrhoea, when an antibiotic is needed', '500 mg every 12 hours for 5 to 7 days',
            mg: 500, pattern: '1-0-1', days: 5),
      ],
      maxMg: 1500,
      older: 'Over 60, tendon rupture is more likely, above all with a steroid.',
      pregnancy: 'Usually avoided. Choose another antibiotic if one suits.',
      illness: const {
        'kidney': '250 to 500 mg every 12 hours if creatinine clearance is 30 to 50, and every 18 hours if it is 5 to 29.',
        'epilep': 'Can bring on a fit.',
        'diabet': 'Can upset blood sugar, above all with diabetes tablets.',
      },
      sources: [_label('acb03e72-ce94-58c5-e053-2a95a90a683a'), _nhs('medicines/ciprofloxacin')]),
  'doxycycline': DrugGuide('Doxycycline',
      benefit: 'Treats chlamydia, acne, and some chest and other infections.',
      tradeOff: 'Can burn the food pipe and makes skin burn more easily in the sun.',
      take: 'With a full glass of water, sitting or standing, and stay upright for 30 minutes. Keep it apart from antacids, iron '
          'and calcium.',
      avoid: 'Allergy to a tetracycline. Pregnancy, breastfeeding, and usually children under 8.',
      doses: const [
        Regimen('Most infections', '100 mg every 12 hours on day 1, then 100 mg once a day'),
        Regimen('More severe infection', '100 mg every 12 hours', mg: 100, pattern: '1-0-1'),
      ],
      maxMg: 200,
      pregnancy: 'Avoid. It can harm the baby’s teeth and bones.',
      sources: [_label('53deb73a-c828-46e8-994e-d84e3bf8dc98'), _nhs('medicines/doxycycline')]),
  'nitrofurantoin': DrugGuide('Nitrofurantoin',
      benefit: 'Treats a simple bladder infection.',
      tradeOff: 'Nausea is common. It does not treat a kidney infection, and rarely harms the lungs or nerves.',
      take: 'With food.',
      avoid: 'Serious kidney disease: the label says creatinine clearance below 60. Pregnancy near term.',
      doses: const [
        Regimen('Simple bladder infection, slow-release capsule', '100 mg every 12 hours for 7 days', mg: 100, pattern: '1-0-1', days: 7),
      ],
      maxMg: 200,
      maxFor: 'for the slow-release capsule',
      pregnancy: 'Not at term (38 to 42 weeks) or in labour.',
      illness: const {'kidney': 'Check kidney function first. The label says not to use it below a creatinine clearance of 60.'},
      sources: [_label('04b4189e-9b21-78ed-e063-6394a90ab8e0'), _nhs('medicines/nitrofurantoin')]),
  'paracetamol': DrugGuide('Paracetamol',
      benefit: 'Eases pain and fever, and is gentler on the stomach than anti-inflammatory painkillers.',
      tradeOff: 'Too much can destroy the liver. It is hidden in many cold and pain combinations.',
      take: 'With or without food, at least 4 hours between doses. Count it from every product the patient takes.',
      avoid: 'Another product containing paracetamol at the same time.',
      doses: const [
        Regimen('Pain or fever', '500 mg to 1 g, up to 4 times in 24 hours', mg: 500, pattern: '1-1-1', days: 3),
      ],
      maxMg: 4000,
      maxFor: 'from all products together',
      illness: const {'liver': 'Use a lower daily limit in liver disease or heavy drinking.'},
      sources: [_nhs('medicines/paracetamol-for-adults')]),
  'ibuprofen': DrugGuide('Ibuprofen',
      benefit: 'Eases pain and swelling, such as a sprain or period pain.',
      tradeOff: 'Can cause stomach bleeding, kidney harm and heart problems.',
      take: 'With or after food, the lowest dose for the shortest time.',
      avoid: _nsaidAvoid,
      doses: const [
        Regimen('Mild to moderate pain', '400 mg every 4 to 6 hours when needed. More than 400 mg works no better for pain.',
            mg: 400, pattern: '1-1-1', days: 3),
        Regimen('Arthritis', '1,200 to 3,200 mg a day, in 3 or 4 doses'),
      ],
      maxMg: 3200,
      maxFor: 'under a doctor’s care (the NHS limit without one is 1,200 mg)',
      older: _nsaidOlder,
      pregnancy: _nsaidPregnancy,
      illness: _nsaidIllness,
      sources: [_label('446e50f4-c662-4ce3-b976-033f68692689'), _nhs('medicines/ibuprofen-for-adults')]),
  'diclofenac': DrugGuide('Diclofenac',
      benefit: 'Eases pain and swelling. The gel can help one painful joint with less effect on the rest of the body.',
      tradeOff: 'By mouth it carries a clear risk to the heart, and can cause stomach bleeding and kidney harm.',
      take: 'Tablets with or after food, the lowest dose for the shortest time. Gel on unbroken skin only.',
      avoid: _nsaidAvoid,
      doses: const [
        Regimen('Osteoarthritis', '50 mg two or three times a day, or 75 mg twice a day', mg: 50, pattern: '1-0-1'),
        Regimen('Rheumatoid arthritis', '150 to 200 mg a day in divided doses'),
      ],
      maxMg: 150,
      maxFor: 'for osteoarthritis',
      older: _nsaidOlder,
      pregnancy: _nsaidPregnancy,
      illness: _nsaidIllness,
      sources: [_label('47793dca-5e9e-44ee-8e66-5e42e1831b1e'), _nhs('medicines/diclofenac')]),
  'naproxen': DrugGuide('Naproxen',
      benefit: 'Eases pain and swelling, such as period pain, arthritis or acute gout.',
      tradeOff: 'Can cause ulcers, bleeding, kidney harm and heart problems.',
      take: 'With or just after food, the lowest dose for the shortest time.',
      avoid: _nsaidAvoid,
      doses: const [
        Regimen('Arthritis', '250 to 500 mg twice a day', mg: 250, pattern: '1-0-1'),
        Regimen('Period pain or sudden pain', '500 mg at first, then 250 mg every 6 to 8 hours or 500 mg every 12 hours',
            mg: 500, pattern: '1-0-1', days: 3),
      ],
      maxMg: 1250,
      maxFor: 'on the first day for pain',
      older: _nsaidOlder,
      pregnancy: _nsaidPregnancy,
      illness: {..._nsaidIllness, 'kidney': 'Not recommended if creatinine clearance is below 30.'},
      sources: [_label('a9f9ce81-9d51-4167-9581-974866a8fe31'), _nhs('medicines/naproxen')]),
  'etodolac': DrugGuide('Etodolac',
      benefit: 'Eases pain and swelling, such as arthritis.',
      tradeOff: 'Can cause stomach bleeding, kidney harm and heart problems.',
      take: 'The lowest dose for the shortest time.',
      avoid: _nsaidAvoid,
      doses: const [
        Regimen('Sudden pain', '200 to 400 mg every 6 to 8 hours', mg: 200, pattern: '1-1-1', days: 3),
        Regimen('Arthritis', '300 mg two or three times a day, or 400 mg twice a day', mg: 400, pattern: '1-0-1'),
      ],
      maxMg: 1000,
      older: _nsaidOlder,
      pregnancy: _nsaidPregnancy,
      illness: _nsaidIllness,
      sources: [_label('2008a8f7-9806-438a-affe-89da389c271e'), _medline('a692015')]),
  'nimesulide': DrugGuide('Nimesulide',
      benefit: 'Eases sudden pain and swelling.',
      tradeOff: 'Can seriously harm the liver. There are safer painkillers for most people.',
      take: 'No adult dose was found in the references used here. See the Indian pack insert.',
      avoid: '$_nsaidAvoid Also liver disease, and any child under 12 (prohibited in India).',
      older: _nsaidOlder,
      pregnancy: 'Avoid.',
      illness: {..._nsaidIllness, 'liver': 'Avoid. It can cause liver failure.'},
      sources: const [(name: 'Gazette of India, S.O. 6091(E)', url: 'https://egazette.gov.in/WriteReadData/2025/268922.pdf')]),
  'aspirin': DrugGuide('Aspirin',
      benefit: 'A low dose helps prevent another heart attack or stroke.',
      tradeOff: 'Raises the risk of bleeding, including in the stomach.',
      take: 'Low dose once a day, with or just after food.',
      avoid: 'Stomach ulcer or bleeding, allergy to this kind of painkiller, and children under 16. Do not start it only as a '
          'precaution.',
      doses: const [Regimen('After a heart attack or stroke', '75 mg once a day', mg: 75, pattern: '1-0-0')],
      older: 'Over 65, bleeding is more likely.',
      pregnancy: 'Painkiller doses are avoided. A low dose is used only when a specialist advises it.',
      illness: const {
        'asthma': 'Can set off asthma in people sensitive to it.',
        'ulcer': 'Can make an ulcer bleed.',
        'kidney': 'Use with care in kidney disease.',
        'liver': 'Use with care in liver disease.',
      },
      sources: [_nhs('medicines/aspirin')]),
  'morphine': DrugGuide('Morphine',
      benefit: 'Controls severe pain, such as after major surgery or in cancer.',
      tradeOff: 'Causes constipation and drowsiness, can slow breathing, and can lead to dependence.',
      take: 'The exact formulation and times prescribed. Swallow slow-release tablets whole. Plan for constipation.',
      avoid: 'Slow breathing, severe asthma, a blocked bowel, or an MAOI in the last 14 days. No alcohol.',
      doses: const [
        Regimen('Severe pain, oral solution, first dose', '10 to 20 mg every 4 hours when needed, then adjusted to the patient'),
      ],
      older: 'Start lower. Breathing slows more easily.',
      pregnancy: 'Long use can cause withdrawal in the newborn.',
      illness: const {
        'kidney': 'Builds up in kidney disease. Start lower.',
        'liver': 'Start lower in liver disease.',
        'asthma': 'Can slow breathing.',
      },
      sources: [_label('67f0ee8d-696e-4c08-9007-3df0e3988bad'), _nhs('medicines/morphine')]),
  'carbamazepine': DrugGuide('Carbamazepine',
      benefit: 'Controls some kinds of seizure and nerve pain, such as trigeminal neuralgia.',
      tradeOff: 'Can cause dizziness, a life-threatening rash and many interactions, and weakens hormonal contraceptives.',
      take: 'With meals, every day. Raise the dose slowly, and never stop it suddenly.',
      avoid: 'Past bone marrow failure, reaction to a tricyclic antidepressant, or an MAOI. The label advises testing for '
          'HLA-B*1502 first in people of Asian ancestry.',
      doses: const [
        Regimen('Epilepsy, starting', '200 mg twice a day, raised by up to 200 mg a day each week. Usual 800 to 1,200 mg a day.',
            mg: 200, pattern: '1-0-1'),
        Regimen('Trigeminal neuralgia, starting', '100 mg twice a day, raised as needed. Usual 400 to 800 mg a day.',
            mg: 100, pattern: '1-0-1'),
      ],
      maxMg: 1200,
      pregnancy: 'Raises the risk of birth defects. Do not stop it suddenly; refer.',
      illness: const {
        'heart': 'Can slow the heart rhythm.',
        'liver': 'Check liver tests before and during treatment.',
      },
      sources: [_label('c5e4a25a-0137-4327-96f5-15735891ad5c'), _nhs('medicines/carbamazepine')]),
  'lamotrigine': DrugGuide('Lamotrigine',
      benefit: 'Helps control seizures, and steadies mood in bipolar disorder.',
      tradeOff: 'Can cause a life-threatening rash, above all if the dose rises too fast or with valproate.',
      take: 'Raise it slowly, exactly as scheduled. After several missed days, start again from the first dose.',
      avoid: 'Earlier rash or reaction to it. Any new rash needs urgent review.',
      doses: const [
        Regimen('Weeks 1 and 2, if not taking valproate, carbamazepine, phenytoin, phenobarbital or primidone',
            '25 mg once a day, then 50 mg a day in weeks 3 and 4',
            mg: 25, pattern: '1-0-0', days: 14),
        Regimen('Weeks 1 and 2, with valproate', '25 mg every other day'),
        Regimen('Weeks 1 and 2, with carbamazepine, phenytoin, phenobarbital or primidone and no valproate', '50 mg a day'),
      ],
      maxMg: 500,
      maxFor: 'with medicines that speed its removal (most people need less)',
      pregnancy: 'Levels can fall in pregnancy. Do not stop it suddenly; refer.',
      illness: const {'liver': 'Use a lower dose in liver disease.', 'kidney': 'Use a lower dose in serious kidney disease.'},
      sources: [_label('50fcf452-2d21-493e-a1dd-0c6ea9ac6184'), _nhs('medicines/lamotrigine')]),
  'phenytoin': DrugGuide('Phenytoin',
      benefit: 'Controls some kinds of seizure.',
      tradeOff: 'A small dose change can cause poisoning (unsteadiness, double vision). It has many interactions.',
      take: 'Every day at the same times. Keep the same brand and form. Use blood levels to guide changes.',
      avoid: 'Reaction to phenytoin or a similar medicine, or liver harm from it before.',
      doses: const [
        Regimen('Epilepsy, starting, slow-release capsule', '100 mg three times a day. Usual 300 to 400 mg a day.',
            mg: 100, pattern: '1-1-1'),
      ],
      maxMg: 600,
      older: 'May need less.',
      pregnancy: 'Raises the risk of birth defects. Do not stop it suddenly; refer.',
      illness: const {'liver': 'Builds up in liver disease.', 'kidney': 'Total blood levels can mislead in kidney disease.'},
      sources: [_label('bf5f32e4-a721-43e5-9ac9-13ee267ceaa9'), _medline('a682022')]),
  'allopurinol': DrugGuide('Allopurinol',
      benefit: 'Lowers uric acid over months, which prevents gout attacks.',
      tradeOff: 'Attacks can become more frequent at first. Rarely, it causes a dangerous rash.',
      take: 'Every day, with plenty of water. Give cover against attacks when starting. It does not treat the attack itself.',
      avoid: 'Earlier reaction to it. Stop it at the first sign of a rash.',
      doses: const [
        Regimen('Gout, starting', '100 mg once a day, raised by 100 mg each week until uric acid is 6 mg/dL or less',
            mg: 100, pattern: '1-0-0'),
      ],
      maxMg: 800,
      illness: const {'kidney': 'Start at 50 mg a day and raise it slowly.', 'liver': 'Check liver tests.'},
      sources: [_label('7f9ad8db-ae68-4a0c-b858-1e727bc98130'), _nhs('medicines/allopurinol')]),
  'chlorpheniramine': DrugGuide('Chlorpheniramine',
      benefit: 'Eases sneezing, itching and a runny nose.',
      tradeOff: 'Causes drowsiness, dry mouth and blurred vision.',
      take: 'No driving if drowsy, and no alcohol. Check other cold medicines for the same kind of ingredient.',
      avoid: 'Glaucoma, trouble passing urine, or another sedating medicine.',
      doses: const [Regimen('Allergy', '4 mg every 4 to 6 hours', mg: 4, pattern: '1-1-1', days: 3)],
      maxMg: 24,
      older: 'In frail older people, 4 mg every 6 to 8 hours and at most 12 mg a day. Falls and confusion are more likely.',
      illness: const {'epilep': 'Use with care in epilepsy.', 'liver': 'Use with care in liver disease.'},
      sources: [_nhs('medicines/chlorphenamine-including-piriton/how-and-when-to-take-chlorphenamine')]),
  'levocetirizine': DrugGuide('Levocetirizine',
      benefit: 'Eases nasal allergy and hives.',
      tradeOff: 'Less sedating than older antihistamines, but can still cause drowsiness.',
      take: 'Once a day in the evening, with or without food.',
      avoid: 'Creatinine clearance below 10, or dialysis. Another antihistamine at the same time.',
      doses: const [Regimen('Hives', '5 mg once a day in the evening', mg: 5, pattern: '0-0-1')],
      maxMg: 5,
      illness: const {
        'kidney': 'Reduce it: 2.5 mg a day if creatinine clearance is 50 to 80, every other day if 30 to 50, and twice a week '
            'if 10 to 30.',
      },
      sources: [_label('50ccc700-72cf-4d1e-92f6-6dc98c20928a'), _medline('a607056')]),
  'cetirizine': DrugGuide('Cetirizine',
      benefit: 'Eases nasal allergy and hives.',
      tradeOff: 'Can cause drowsiness, dry mouth and headache.',
      take: 'Once a day, with or without food.',
      avoid: 'Serious kidney disease, unless the dose is reduced. Another antihistamine at the same time.',
      doses: const [Regimen('Allergy', '10 mg once a day', mg: 10, pattern: '0-0-1')],
      maxMg: 10,
      older: 'Drowsiness is more likely. A lower dose may do.',
      illness: const {'kidney': 'A lower dose is needed in kidney disease.'},
      sources: [_nhs('medicines/cetirizine'), _label('7b34ece0-7e51-46ee-8621-3eec40652ae6')]),
  'lidocaine': DrugGuide('Lidocaine',
      benefit: 'Numbs one area for a short time, such as the gum before dental work.',
      tradeOff: 'Too much reaches the heart and brain, causing fits or a dangerous heart rhythm.',
      take: 'Injected by a trained clinician with resuscitation equipment at hand. Use a gel or cream only on the area and in the '
          'amount its pack says.',
      avoid: 'Allergy to this kind of anaesthetic. Never swap one formulation for another.',
      doses: const [
        Regimen('Injection without adrenaline', 'No more than 4.5 mg for each kg of weight, and in general no more than 300 mg in all'),
      ],
      illness: const {'heart': 'Use with care in heart block.', 'liver': 'Builds up in liver disease.'},
      sources: [
        _label('3b2dd84e-cee8-4e58-d494-395a65a353a0'),
        _nhs('tests-and-treatments/local-anaesthesia'),
      ]),
  'chlorhexidine': DrugGuide('Chlorhexidine',
      benefit: 'Kills germs on the skin or in the mouth.',
      tradeOff: 'Can irritate and stain teeth. Rarely, it causes a severe allergic reaction.',
      take: 'Use only the product made for that part of the body. Spit out the mouthwash.',
      avoid: 'Allergy to it. Never put a skin product in the mouth, or any of it in the eyes or ears.',
      doses: const [Regimen('Mouthwash', 'Rinse with 10 ml for about 1 minute, twice a day')],
      sources: [_nhs('medicines/chlorhexidine/how-and-when-to-use-chlorhexidine')]),
  'pantoprazole': DrugGuide('Pantoprazole',
      benefit: 'Heals and prevents acid damage to the food pipe and stomach.',
      tradeOff: 'Long use is linked to low magnesium and vitamin B12, fractures and bowel infection.',
      take: 'Swallow whole, once a day. Review the need after 8 weeks.',
      avoid: 'Allergy to this kind of medicine. Look for warning signs first: weight loss, bleeding, trouble swallowing.',
      doses: const [Regimen('Acid reflux with damage to the food pipe', '40 mg once a day for up to 8 weeks', mg: 40, pattern: '1-0-0')],
      maxMg: 40,
      maxFor: 'for acid reflux',
      sources: [_label('fbd035d0-529c-6033-e053-6294a90abf07')]),
  'amlodipine': DrugGuide('Amlodipine',
      benefit: 'Lowers BP and prevents angina.',
      tradeOff: 'Ankle swelling, flushing and headache are common.',
      take: 'Once a day at the same time. Wait 1 to 2 weeks before raising the dose.',
      avoid: 'Allergy to it. Take care with severe narrowing of the aortic valve.',
      doses: const [Regimen('High BP, starting', '5 mg once a day', mg: 5, pattern: '1-0-0')],
      maxMg: 10,
      older: 'Start at 2.5 mg if small, frail or elderly.',
      illness: const {'liver': 'Start at 2.5 mg a day.'},
      sources: [_label('d889c656-f024-4e18-b83c-68a7707945d8')]),
  'metformin': DrugGuide('Metformin',
      benefit: 'Lowers blood sugar in type 2 diabetes without weight gain, and rarely causes low sugar by itself.',
      tradeOff: 'Nausea and loose motions are common at first. Rarely, acid builds up in the blood. Long use can lower vitamin B12.',
      take: 'With meals. Raise it by 500 mg a week.',
      avoid: 'eGFR below 30, or acidosis. Pause it around a scan with iodine contrast when advised, and in severe illness.',
      doses: const [Regimen('Type 2 diabetes, starting', '500 mg twice a day with meals', mg: 500, pattern: '1-0-1')],
      maxMg: 2550,
      illness: const {
        'kidney': 'Check eGFR first. Do not use it below 30, and do not start it between 30 and 45.',
        'liver': 'Avoid in serious liver disease.',
        'heart': 'Stop it if heart failure becomes unstable.',
      },
      sources: [_label('59743092-bae1-4725-ac4b-c8a8b0a81c1e')]),
  'levothyroxine': DrugGuide('Levothyroxine',
      benefit: 'Replaces missing thyroid hormone.',
      tradeOff: 'Too much causes palpitations, bone loss and an irregular heartbeat.',
      take: 'On an empty stomach, 30 to 60 minutes before breakfast, and 4 hours apart from calcium, iron and antacids. Check TSH '
          'after 6 to 8 weeks.',
      avoid: 'Untreated adrenal failure. Never for weight loss.',
      doses: const [
        Regimen('Hypothyroidism, full dose', 'About 1.6 mcg for each kg a day (100 to 125 mcg for 70 kg), changed by 12.5 to 25 mcg '
            'every 4 to 6 weeks'),
        Regimen('Elderly, or with heart disease', 'Start at 12.5 to 25 mcg a day'),
      ],
      maxMg: 0.2,
      maxFor: 'for most people',
      older: 'Start at 12.5 to 25 mcg a day.',
      pregnancy: 'The need usually rises. Check TSH early.',
      illness: const {'heart': 'Start at 12.5 to 25 mcg a day and raise it every 6 to 8 weeks.'},
      sources: [_label('d28d7202-1278-0486-e053-2995a90af286')]),
  'atorvastatin': DrugGuide('Atorvastatin',
      benefit: 'Lowers cholesterol and the risk of heart attack and stroke.',
      tradeOff: 'Can cause muscle pain and, rarely, muscle breakdown or liver harm. Blood sugar can rise slightly.',
      take: 'Once a day at any time. Check cholesterol after about 4 weeks.',
      avoid: 'Acute liver failure or advanced liver disease. Ask about unexplained muscle pain.',
      doses: const [
        Regimen('High cholesterol, starting', '10 to 20 mg once a day, or 40 mg when a large fall is needed', mg: 10, pattern: '0-0-1'),
        Regimen('High cholesterol, starting', '20 mg once a day', mg: 20, pattern: '0-0-1'),
      ],
      maxMg: 80,
      pregnancy: 'Usually stopped in pregnancy.',
      illness: const {'liver': 'Check liver tests first. Not in acute or advanced liver disease.'},
      sources: [_label('694a6a7f-9d46-46b0-9329-ad8c2bd5e403')]),
  'oral rehydration salts': DrugGuide('Oral rehydration salts',
      benefit: 'Replaces the water and salts lost in diarrhoea, which prevents dehydration.',
      tradeOff: 'It does not stop the diarrhoea. Mixed too strong, it can be harmful.',
      take: 'Mix the whole sachet in the exact amount of clean water on the pack, as some sachets are for 200 ml and others for 1 '
          'litre. Sip often.',
      avoid: 'Relying on it alone when the patient cannot drink, is drowsy or is very dehydrated. Refer for fluid into a vein.',
      illness: const {'kidney': 'Contains potassium and sodium.', 'heart': 'Watch the total fluid in heart failure.'},
      sources: const [
        (name: 'WHO, diarrhoeal disease', url: 'https://www.who.int/news-room/fact-sheets/detail/diarrhoeal-disease'),
      ]),
  'ispaghula husk': DrugGuide('Ispaghula husk (Isabgol)',
      benefit: 'Softens stools and eases constipation.',
      tradeOff: 'Wind and bloating are common. Without enough water, it can block the gut.',
      take: 'In at least 150 ml of water, drunk at once, with plenty of fluid through the day. The NHS says not to take it close to '
          'bedtime.',
      avoid: 'Blocked bowel, or trouble swallowing.',
      sources: [_nhs('medicines/ispaghula-husk')]),
  'vitamin d3': DrugGuide('Vitamin D3 (colecalciferol)',
      benefit: 'Corrects low vitamin D, which protects bones and muscles.',
      tradeOff: 'Too much raises calcium, causing thirst, vomiting, weakness and confusion.',
      take: 'A high dose is taken once a week for several weeks, then a lower dose. Make sure it is not taken every day by mistake.',
      avoid: 'High calcium, serious kidney disease, and other products containing vitamin D.',
      illness: const {'kidney': 'May not suit serious kidney disease.'},
      sources: [_nhs('medicines/colecalciferol')]),
  'iron': DrugGuide('Iron',
      benefit: 'Corrects anaemia caused by lack of iron.',
      tradeOff: 'Constipation, stomach upset and black stools are common.',
      take: 'Once a day, or every other day if it upsets the stomach. Best on an empty stomach, or with food if that is easier. Keep '
          'it apart from tea, calcium, antacids, levothyroxine and some antibiotics.',
      avoid: 'Anaemia from another cause. Look for the source of blood loss.',
      illness: const {'ulcer': 'May not suit a stomach ulcer.'},
      sources: [
        _nhs('medicines/ferrous-fumarate'),
        (name: 'WHO, anaemia', url: 'https://www.who.int/news-room/fact-sheets/detail/anaemia'),
      ]),
  'folic acid': DrugGuide('Folic acid',
      benefit: 'Corrects anaemia caused by lack of folate.',
      tradeOff: 'Can hide a lack of vitamin B12 while nerve damage goes on.',
      take: 'With water, with or without food.',
      avoid: 'Untreated lack of vitamin B12. Check it first.',
      sources: [_nhs('medicines/folic-acid')]),
  'calcium': DrugGuide('Calcium',
      benefit: 'Adds to a diet that is low in calcium.',
      tradeOff: 'More than 1,500 mg a day can cause stomach pain and diarrhoea.',
      take: 'Keep it apart from levothyroxine, iron and some antibiotics.',
      avoid: 'High blood calcium, or calcium kidney stones.',
      maxMg: 1500,
      maxFor: 'from supplements',
      illness: const {'kidney': 'Check calcium and phosphate in kidney disease.'},
      sources: [_nhs('conditions/vitamins-and-minerals/calcium')]),
  'vitamin c': DrugGuide('Vitamin C',
      benefit: 'Corrects a lack of vitamin C. Adults need only 40 mg a day, which food usually gives.',
      tradeOff: 'More than 1,000 mg a day can cause stomach pain, diarrhoea and wind.',
      take: 'With food.',
      avoid: 'Large doses in someone with kidney stones.',
      maxMg: 1000,
      illness: const {'kidney': 'Avoid large doses.'},
      sources: [_nhs('conditions/vitamins-and-minerals/vitamin-c')]),
};

final _ironName = RegExp(r'^(ferrous|ferric|iron)\b'), _calciumName = RegExp(r'^calcium\b');

/// The name a guide is filed under for an ingredient.
String guideKey(String ingredient) => switch (ingredient) {
      _ when ingredient.startsWith('sulfamethoxazole') || ingredient == 'trimethoprim' => 'sulfamethoxazole',
      _ when _ironName.hasMatch(ingredient) => 'iron',
      _ when _calciumName.hasMatch(ingredient) => 'calcium',
      _ when ingredient.startsWith('chlorhexidine') => 'chlorhexidine',
      _ when ingredient.contains('ispaghula') || ingredient.contains('psyllium') => 'ispaghula husk',
      _ when ingredient.contains('rehydration') => 'oral rehydration salts',
      _ => ingredient,
    };

/// The guides for what is in [m], one for each ingredient that has one.
List<DrugGuide> guidesFor(Medicine m) =>
    {for (final x in ingredientsOf(m.salt).keys) guideKey(x)}.map((x) => drugGuides[x]).nonNulls.toList();

/// Whether every ingredient has a guide, so that nothing is left unsaid.
bool guideIsWhole(Medicine m) =>
    ingredientsOf(m.salt).isNotEmpty && ingredientsOf(m.salt).keys.every((x) => drugGuides.containsKey(guideKey(x)));

/// Reference doses that one tablet or capsule of [m] gives. None for a combination, except co-trimoxazole.
List<Regimen> readyDoses(Medicine m) {
  if (m.form == 'other') return const [];
  final amounts = ingredientsOf(m.salt), keys = {for (final x in amounts.keys) guideKey(x)};
  if (keys.length != 1) return const [];
  final mg = amounts[amounts.keys.where((x) => x.startsWith('sulfamethoxazole')).firstOrNull ?? amounts.keys.first];
  return [
    for (final r in drugGuides[keys.single]?.doses ?? const <Regimen>[])
      if (r.pattern.isNotEmpty && r.mg == mg) r,
  ];
}
