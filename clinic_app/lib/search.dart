import 'rules.dart';

// Everyday words for finding a medicine, such as "liver tonic". They only help to find names.
// They do not say what a patient should take. DRAFT until the doctor has checked them.

/// The words a doctor might type, and how the names they mean begin. When two words fit, the earlier
/// line wins, so "kidney stone" is about stones and "blood sugar" is about sugar.
const everydayWords = <List<String>, List<String>>{
  ['stone', 'stones']: ['potassium citrate', 'citric acid', 'tamsulosin', 'allopurinol'],
  ['uti', 'urine', 'urinary', 'burning']: [
    'nitrofurantoin', 'fosfomycin', 'disodium hydrogen', 'potassium citrate', 'flavoxate', 'phenazopyridine',
    'norfloxacin', 'methenamine',
  ],
  ['prostat']: ['tamsulosin', 'alfuzosin', 'silodosin', 'dutasteride', 'finasteride'],
  ['kidney', 'renal', 'dialysis']: [
    'sevelamer', 'calcium acetate', 'lanthanum', 'sodium bicarbonate', 'ketoanal', 'alpha ketoanal', 'calcitriol',
    'cinacalcet', 'furosemide', 'torsemide', 'erythropoietin', 'epoetin', 'darbepoetin', 'finerenone', 'dapagliflozin',
    'potassium citrate',
  ],
  ['uric', 'gout']: ['febuxostat', 'allopurinol', 'colchicine', 'probenecid'],
  ['sugar', 'diabet']: [
    'metformin', 'glimepiride', 'gliclazide', 'glipizide', 'sitagliptin', 'vildagliptin', 'teneligliptin', 'linagliptin',
    'dapagliflozin', 'empagliflozin', 'pioglitazone', 'voglibose', 'acarbose', 'insulin',
  ],
  ['bp', 'pressure', 'hypertens']: [
    'amlodipine', 'cilnidipine', 'nifedipine', 'telmisartan', 'losartan', 'olmesartan', 'valsartan', 'ramipril',
    'enalapril', 'lisinopril', 'perindopril', 'atenolol', 'metoprolol', 'nebivolol', 'bisoprolol', 'hydrochlorothiazide',
    'chlorthalidone', 'indapamide', 'prazosin', 'clonidine',
  ],
  ['cholesterol', 'lipid']: ['atorvastatin', 'rosuvastatin', 'simvastatin', 'fenofibrate', 'ezetimibe'],
  ['thyroid']: ['thyroxine', 'levothyroxine', 'carbimazole', 'propylthiouracil', 'methimazole'],
  ['liver', 'hepat']: ['silymarin', 'ursodeoxycholic', 'ornithin', 'tricholine', 'metadoxine'],
  ['appetite', 'hunger']: ['cyproheptadine'],
  ['digest', 'indigest', 'enzyme']: ['diastase', 'pancreatin', 'pepsin', 'enzyme'],
  ['gas', 'bloating', 'flatulence']: ['simethicone', 'activated dimethicone', 'diastase'],
  ['acidity', 'antacid', 'heartburn']: [
    'pantoprazole', 'omeprazole', 'esomeprazole', 'rabeprazole', 'famotidine', 'magaldrate', 'megaldrate',
    'dried aluminium', 'sucralfate 1g', 'sucralfate suspension',
  ],
  ['parkinson', 'tremor']: ['levodopa', 'carbidopa', 'trihexyphenidyl', 'pramipexole', 'ropinirole', 'rasagiline', 'amantadine'],
  ['memory', 'dementia', 'alzheimer']: ['donepezil', 'memantine', 'rivastigmine', 'galantamine', 'piracetam', 'citicoline'],
  ['stroke', 'paralysis']: ['aspirin', 'clopidogrel', 'citicoline', 'atorvastatin', 'edaravone'],
  ['brain', 'neuro']: [
    'levetiracetam', 'phenytoin', 'sodium valproate', 'carbamazepine', 'citicoline', 'piracetam', 'donepezil', 'memantine',
    'levodopa', 'cinnarizine', 'flunarizine', 'betahistine', 'mannitol', 'edaravone',
  ],
  ['stomach', 'ulcer']: [
    'pantoprazole', 'omeprazole', 'esomeprazole', 'rabeprazole', 'famotidine', 'sucralfate', 'dicyclomine', 'drotaverine',
    'domperidone',
  ],
  ['lung', 'lungs', 'copd', 'bronch']: [
    'salbutamol', 'levosalbutamol', 'ipratropium', 'tiotropium', 'glycopyrronium', 'budesonide', 'formoterol',
    'acetylcysteine', 'theophylline', 'doxofylline', 'acebrophylline',
  ],
  ['period', 'menstru', 'bleeding']: ['tranexamic', 'norethisterone', 'norethindrone', 'medroxyprogesterone', 'mefenamic', 'ethamsylate'],
  ['swelling', 'oedema', 'edema']: ['furosemide', 'torsemide', 'spironolactone', 'serratiopeptidase', 'trypsin'],
  ['bladder']: ['oxybutynin', 'solifenacin', 'tolterodine', 'mirabegron', 'flavoxate', 'darifenacin'],
  ['hair', 'dandruff']: ['minoxidil', 'finasteride', 'ketoconazole', 'biotin'],
  ['scabies', 'lice']: ['permethrin', 'ivermectin', 'benzyl benzoate', 'gama benzene', 'crotamiton'],
  ['acne', 'pimple']: ['benzoyl peroxide', 'adapalene', 'clindamycin', 'tretinoin', 'isotretinoin', 'azelaic'],
  ['viral', 'herpes', 'chickenpox']: ['acyclovir', 'valacyclovir', 'famciclovir', 'oseltamivir'],
  ['muscle']: ['thiocolchicoside', 'chlorzoxazone', 'tizanidine', 'baclofen', 'methocarbamol', 'cyclobenzaprine'],
  ['heart', 'angina']: [
    'aspirin', 'clopidogrel', 'isosorbide', 'nitroglycerin', 'metoprolol', 'bisoprolol', 'carvedilol', 'nicorandil',
    'ranolazine', 'ivabradine', 'sacubitril', 'digoxin', 'atorvastatin',
  ],
  ['piles', 'haemorrhoid', 'hemorrhoid']: ['diosmin', 'calcium dobesilate', 'euphorbia'],
  ['constipation', 'laxative']: ['lactulose', 'bisacodyl', 'sodium picosulf', 'ispaghula', 'lactitol'],
  ['loose', 'diarrh', 'motions']: ['oral rehydration', 'racecadotril', 'loperamide', 'zinc sulfate dispersible'],
  ['vomiting', 'nausea']: ['ondansetron', 'domperidone', 'metoclopramide'],
  ['worm', 'deworm']: ['albendazole', 'mebendazole', 'ivermectin'],
  ['asthma', 'wheez', 'breath']: [
    'salbutamol', 'levosalbutamol', 'ipratropium', 'tiotropium', 'budesonide', 'formoterol', 'salmeterol', 'fluticasone',
    'montelukast', 'theophylline', 'etofylline', 'etophyllin', 'doxofylline', 'acebrophylline',
  ],
  ['cold', 'runny', 'sneez']: ['phenylephrine', 'chlorpheniramine', 'xylometazoline', 'oxymetazoline', 'cetirizine'],
  ['cough']: ['dextromethorphan', 'ambroxol', 'guaifenesin', 'bromhexine', 'levocloperastine'],
  ['allergy', 'itching']: ['cetirizine', 'levocetirizine', 'fexofenadine', 'loratadine', 'desloratadine'],
  ['malaria']: ['artemether', 'artesunate', 'arteether', 'chloroquine', 'hydroxychloroquine', 'primaquine', 'quinine', 'mefloquine'],
  ['tb', 'tubercul']: ['rifampicin', 'isoniazid', 'ethambutol', 'pyrazinamide'],
  ['fungal', 'fungus', 'ringworm']: [
    'fluconazole', 'itraconazole', 'ketoconazole', 'clotrimazole', 'terbinafine', 'luliconazole', 'miconazole', 'griseofulvin',
  ],
  ['eye', 'eyes']: ['eye', 'ophthalmic', 'opthalmic', 'ocular'],
  ['ear', 'ears']: ['ear drop', 'ear solution', 'ear suspension'],
  ['skin', 'rash']: ['cutaneous', 'cream', 'ointment', 'lotion'],
  ['infection', 'antibiotic']: [
    'amoxicillin', 'azithromycin', 'clarithromycin', 'cefixime', 'cefuroxime', 'cefpodoxime', 'cephalexin', 'cefadroxil',
    'doxycycline', 'ciprofloxacin', 'levofloxacin', 'ofloxacin', 'norfloxacin', 'metronidazole', 'linezolid', 'sulfamethoxazole',
  ],
  ['migraine']: ['sumatriptan', 'rizatriptan', 'zolmitriptan', 'naratriptan', 'flunarizine', 'propranolol', 'topiramate'],
  ['vertigo', 'giddi', 'dizz']: ['betahistine', 'cinnarizine', 'prochlorperazine', 'meclizine', 'dimenhydrinate'],
  ['sleep', 'insomnia']: ['zolpidem', 'melatonin', 'eszopiclone', 'zopiclone', 'nitrazepam'],
  ['anxiety']: ['clonazepam', 'alprazolam', 'lorazepam', 'diazepam', 'etizolam', 'buspirone', 'escitalopram', 'propranolol'],
  ['depress']: ['escitalopram', 'sertraline', 'fluoxetine', 'paroxetine', 'venlafaxine', 'duloxetine', 'mirtazapine', 'amitriptyline'],
  ['fits', 'epilep', 'seizure']: [
    'phenytoin', 'levetiracetam', 'valproate', 'sodium valproate', 'divalproex', 'carbamazepine', 'oxcarbazepine', 'lamotrigine', 'phenobarbital',
  ],
  ['nerve', 'neuropath', 'tingling']: ['pregabalin', 'gabapentin', 'methylcobalamin', 'duloxetine', 'amitriptyline'],
  ['cramp', 'spasm']: ['dicyclomine', 'drotaverine', 'hyoscine', 'mebeverine', 'mefenamic'],
  ['pain', 'joint', 'arthritis', 'headache']: [
    'paracetamol', 'ibuprofen', 'diclofenac', 'aceclofenac', 'naproxen', 'etoricoxib', 'nimesulide', 'mefenamic',
    'ketorolac', 'piroxicam', 'meloxicam', 'tramadol', 'tapentadol',
  ],
  ['fever']: ['paracetamol'],
  ['anaemia', 'anemia', 'blood', 'haemoglobin', 'hemoglobin']: ['iron', 'ferrous', 'haematinic', 'folic acid'],
  ['bone', 'bones']: ['calcium carbonate', 'calcium citrate', 'calcium 500', 'vitamin d3', 'cholecalciferol'],
  ['alkali', 'alkaly']: ['disodium hydrogen', 'potassium citrate'],
  ['weakness', 'energy', 'tonic']: ['multivitamin', 'multivitamins', 'vitamin b-complex', 'b-complex', 'haematinic'],
};

const _fillers = {
  'tonic', 'medicine', 'medicines', 'med', 'meds', 'drug', 'drugs', 'for', 'problem', 'problems', 'care', 'disease', 'failure',
  'patient', 'low', 'high',
};

bool _means(List<String> key, String word) => key.any((k) => k.length > 3 ? word.startsWith(k) : word == k);

/// How [query] finds medicines: by name, and by an everyday word when it has one.
class MedicineSearch {
  final List<String> words;

  /// The everyday word that was understood, or null.
  final String? everyday;
  final RegExp? _meant;
  final List<String> _rest;

  MedicineSearch._(this.words, this.everyday, this._meant, this._rest);

  factory MedicineSearch(String query) {
    final words = plainName(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    // "Tonic" is on the last line, so "liver tonic" is about the liver.
    for (final MapEntry(:key, :value) in everydayWords.entries) {
      for (final w in words) {
        if (!_means(key, w)) continue;
        bool understood(String x) => _fillers.contains(x) || everydayWords.keys.any((k) => _means(k, x));
        return MedicineSearch._(words, w, RegExp('\\b(${value.map((v) => RegExp.escape(plainName(v))).join('|')})'),
            [for (final x in words) if (!understood(x)) x]);
      }
    }
    return MedicineSearch._(words, null, null, const []);
  }

  bool _named(String plain) => words.isNotEmpty && words.every(plain.contains);

  bool matches(String name) => matchesPlain(plainName(name));

  /// The same for a name that has already been through [plainName].
  bool matchesPlain(String plain) =>
      _named(plain) || _rest.every(plain.contains) && (_meant?.hasMatch(plain) ?? false);
}
