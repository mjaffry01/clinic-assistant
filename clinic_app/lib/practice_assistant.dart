import 'assistant.dart';
import 'seed.dart';

/// Stands in for Claude while there is no backend. The replies are fixed samples for
/// trying the screens. They are NOT medical advice and are labelled so everywhere.
class PracticeAssistant implements Assistant {
  const PracticeAssistant();

  @override
  bool get practice => true;

  @override
  Future<Map<String, dynamic>> ask(AssistantTask task, Map<String, dynamic> input) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return switch (task) {
      AssistantTask.diagnosis => _diagnosis(input),
      AssistantTask.prescription => _prescription(input),
      AssistantTask.paper => _paper(input),
      AssistantTask.ask => {
          'answer': 'In practice mode nobody answers "${input['question']}". Connect the server to ask Claude.',
          'changes': [],
        },
      AssistantTask.notes => _notes(input['notes'] as String),
      AssistantTask.summary => {'summary': _summary(input)},
    };
  }

  static Map<String, dynamic> _diagnosis(Map<String, dynamic> input) {
    final r = _sample(input), known = [...?input['answers'] as List?, ...?input['testResults'] as List?];
    final found = r['diagnoses'] as List;
    return {
      'redFlags': r['redFlags'],
      'next': (r['ask'] as List).isEmpty ? '' : 'Answer the questions, then update the diagnosis.',
      'ask': [
        for (final q in r['ask'] as List)
          if (!known.any((x) => x['question'] == q))
            {
              'kind': (q as String).endsWith('?') ? 'Ask' : 'Examine',
              'question': q,
              'options': ['Yes', 'No', 'Not known'],
              'separates': '',
            },
      ],
      'diagnoses': [
        for (final d in found)
          {
            'name': d['name'],
            'rank': d['rank'],
            'certainty': 'Clinical only',
            'supports': d['why'],
            'against': 'No test result has been used.',
          },
      ],
      'ruledOut': [],
      'tests': [
        for (final t in r['tests'] as List)
          {'name': t['name'], 'step': 'First', 'confirms': found.first['name'], 'meaning': t['why']},
      ],
      'basis': '${r['basis']}${known.isEmpty ? '' : ' Practice replies do not change with your answers and results.'}',
    };
  }

  static Map<String, dynamic> _sample(Map<String, dynamic> input) {
    final names = [for (final c in input['complaints'] as List) c['name'] as String];
    for (final (words, reply) in _samples) {
      final hit = names.where(words.contains).firstOrNull;
      if (hit == null) continue;
      final rest = names.where((x) => x != hit).join(', ');
      return {
        ...reply,
        'basis': 'This sample reply is only about: $hit.${rest.isEmpty ? '' : ' It ignores: $rest.'}',
      };
    }
    return {
      for (final k in ['redFlags', 'diagnoses', 'ask', 'tests', 'salts', 'diets', 'moves']) k: [],
      'basis': 'There is no sample reply for these complaints. Try Fever, Sore throat, Chest pain, Burning urine, '
          'Loose motions or Acidity.',
    };
  }

  static Map<String, dynamic> _prescription(Map<String, dynamic> input) {
    final r = _sample(input);
    return {
      'salts': [for (final s in r['salts'] as List) {...s as Map<String, dynamic>, 'for': 'Sample'}],
      'avoid': [],
      'cautions': [],
      'ask': [],
      'diets': r['diets'],
      'moves': r['moves'],
      'basis': r['basis'],
    };
  }

  /// Only puts together what the visit already says.
  static Map<String, dynamic> _paper(Map<String, dynamic> input) {
    String pair(Map x) => x.values.join(' ');
    return {
      'summary': [
        'Came with ${[for (final c in input['complaints'] as List) c['name']].join(', ').toLowerCase()}.',
        for (final a in input['answers'] as List) '${pair(a as Map)}.',
      ].join(' '),
      'suspected': '',
      'provedBy': '',
      'reasons': [],
      'followDays': 5,
      'checks': [for (final t in input['testsWaiting'] as List) '$t result'],
      'gaps': [],
    };
  }

  /// The allergies in words, however they were sent.
  static String _allergies(Object? x) => x is List ? x.map((a) => a['cause']).join(', ') : '$x';

  static Map<String, dynamic> _d(String name, String rank, String why) => {'name': name, 'rank': rank, 'why': why};
  static Map<String, dynamic> _t(String name, String why) => {'name': name, 'why': why};
  static Map<String, dynamic> _s(String salt, String dose, int days, String why) =>
      {'salt': salt, 'dose': dose, 'days': days, 'why': why};

  /// The most serious first, because the first match is used.
  static final _samples = <(List<String>, Map<String, dynamic>)>[
    (
      ['Chest pain'],
      {
        'redFlags': [
          'Rule out a heart attack first: ECG now. Refer urgently if it is abnormal, or for sweating, '
              'breathlessness or pain spreading to the arm or jaw.',
        ],
        'diagnoses': [
          _d('Angina or heart attack (I20.9)', 'Rule out first', 'Dangerous, and can feel like acidity.'),
          _d('Acid reflux, GERD (K21.9)', 'Possible', 'Burning pain after meals or when lying down.'),
          _d('Chest wall pain (R07.8)', 'Possible', 'Pain on pressing or moving.'),
        ],
        'ask': ['Does it come with effort and ease with rest?', 'Smoking, diabetes, BP or family heart disease?'],
        'tests': [_t('ECG', 'Looks for a heart attack. A normal one does not rule it out.')],
        'salts': [],
        'diets': [],
        'moves': [],
      }
    ),
    (
      ['Sore throat'],
      {
        'redFlags': ['Refer urgently for trouble breathing, drooling or being unable to open the mouth.'],
        'diagnoses': [
          _d('Upper respiratory infection (J06.9)', 'Most likely', 'Common, above all with a cold or cough.'),
          _d('Acute tonsillitis (J03.9)', 'Possible', 'More likely with fever, pus on the tonsils and no cough.'),
        ],
        'ask': ['Is there a cough or runny nose?', 'Look for pus on the tonsils and swollen neck glands.'],
        'tests': [_t('Throat swab', 'Helps decide whether an antibiotic is needed.')],
        'salts': [
          _s('Paracetamol 650 mg', '1-0-1', 3, 'For pain and fever.'),
          _s('Amoxicillin 500 mg', '1-1-1', 5, 'Only if a bacterial infection is likely.'),
        ],
        'diets': ['Throat pain'],
        'moves': ['Rest'],
      }
    ),
    (
      ['Burning urine'],
      {
        'redFlags': ['Fever with back or side pain may mean a kidney infection, which needs different treatment.'],
        'diagnoses': [
          _d('Urinary tract infection (N39.0)', 'Most likely', 'Burning urine is its usual sign.'),
          _d('Kidney stone (N20.0)', 'Possible', 'Think of it with strong side pain or blood in the urine.'),
        ],
        'ask': ['Any fever, vomiting or back pain?', 'Any known kidney disease?'],
        'tests': [
          _t('Urine routine', 'Shows signs of infection.'),
          _t('Urine culture', 'Finds the germ. Best taken before an antibiotic.'),
        ],
        'salts': [
          _s('Nitrofurantoin 100 mg SR', '1-0-1', 5, 'For a simple bladder infection. Not with poor kidney function.'),
          _s('Fosfomycin 3 g', '', 0, 'Another choice for a simple bladder infection.'),
        ],
        'diets': ['Urine infection'],
        'moves': [],
      }
    ),
    (
      ['Fever', 'Body ache', 'Chills'],
      {
        'redFlags': [
          'Rule out dengue. Avoid ibuprofen and aspirin until then. Refer urgently for bleeding, severe stomach '
              'pain or repeated vomiting.',
        ],
        'diagnoses': [
          _d('Viral fever (B34.9)', 'Most likely', 'A short fever with body ache.'),
          _d('Dengue (A97.9)', 'Possible', 'Starts the same way. More likely in and after the rains.'),
          _d('Malaria (B54)', 'Possible', 'Think of it with chills or travel.'),
        ],
        'ask': ['Any rash or bleeding?', 'Recent travel or mosquito bites?'],
        'tests': [
          _t('CBC', 'A low platelet count can point to dengue.'),
          _t('Dengue NS1', 'Most useful in the first 5 days.'),
          _t('Malaria test', 'Malaria is treatable and easy to miss.'),
        ],
        'salts': [
          _s('Paracetamol 650 mg', '1-1-1', 3, 'For fever and body ache.'),
          _s('Oral rehydration salts', '', 0, 'If the patient is drinking little.'),
        ],
        'diets': ['Fever'],
        'moves': ['Rest'],
      }
    ),
    (
      ['Loose motions'],
      {
        'redFlags': ['Refer for blood in the stool, drowsiness or almost no urine.'],
        'diagnoses': [
          _d('Gastroenteritis (A09)', 'Most likely', 'The usual cause of short-lived loose motions.'),
        ],
        'ask': ['How many motions a day, and any blood?', 'Check the pulse, BP and tongue for dehydration.'],
        'tests': [_t('Stool test', 'Only with blood, high fever or if it goes on.')],
        'salts': [_s('Oral rehydration salts', '', 0, 'Replaces lost water and salts. This is the main treatment.')],
        'diets': ['Loose motions'],
        'moves': ['Rest'],
      }
    ),
    (
      ['Acidity', 'Stomach pain'],
      {
        'redFlags': ['Black stools, vomiting blood, weight loss or severe pain need urgent care or an endoscopy.'],
        'diagnoses': [
          _d('Gastritis (K29.7)', 'Most likely', 'Burning in the upper abdomen.'),
          _d('Acid reflux, GERD (K21.9)', 'Possible', 'Burning that rises to the chest, worse on lying down.'),
        ],
        'ask': ['Any painkillers, alcohol or smoking?', 'If the pain comes with effort, think of the heart.'],
        'tests': [_t('H. pylori test', 'If it keeps coming back.')],
        'salts': [_s('Pantoprazole 40 mg', '1-0-0', 5, 'Reduces acid.')],
        'diets': ['Acidity'],
        'moves': [],
      }
    ),
  ];

  /// A simple word search, standing in for the real reading of notes.
  static Map<String, dynamic> _notes(String notes) {
    final complaints = <Map<String, dynamic>>[], exam = <String>{};
    final length = RegExp(r'\b(\d+)\s*(day|week|month)s?\b', caseSensitive: false);
    bool has(String part, String name) =>
        RegExp('\\b${RegExp.escape(name)}\\b', caseSensitive: false).hasMatch(part);
    for (final part in notes.split(RegExp(r'[,;\n]|\.(?!\d)|\band\b|\bbut\b', caseSensitive: false))) {
      if (RegExp(r'\b(no|not|without|denies|nil)\b', caseSensitive: false).hasMatch(part)) continue;
      final t = length.firstMatch(part);
      for (final c in [...complaintList, ...moreComplaints]) {
        if (has(part, c) && !complaints.any((x) => x['name'] == c)) {
          final n = t?[1], unit = t?[2]?.toLowerCase();
          complaints.add({'name': c, 'duration': t == null ? '' : '$n $unit${n == '1' ? '' : 's'}'});
        }
      }
      exam.addAll(examList.where((x) => has(part, x)));
    }
    String? after(String pattern) => RegExp(pattern, caseSensitive: false).firstMatch(notes)?[1];
    final found = {
      'BP': after(r'\bBP\D{0,5}(\d{2,3}\s*/\s*\d{2,3})\b')?.replaceAll(' ', ''),
      'Pulse': after(r'\bpulse\D{0,5}(\d{2,3})\b'),
      'Temp °F': after(r'\btemp(?:erature)?\D{0,5}(\d{2,3}(?:\.\d)?)\b'),
      'SpO2 %': after(r'\bspo2\D{0,5}(\d{2,3})\b'),
      'Height cm': after(r'\b(?:height|ht)\D{0,5}(\d{2,3}(?:\.\d)?)\b'),
      'Weight kg': after(r'\b(?:weight|wt)\D{0,5}(\d{2,3}(?:\.\d)?)\b'),
      'Waist cm': after(r'\bwaist\D{0,5}(\d{2,3}(?:\.\d)?)\b'),
      'Sugar mg/dL': after(r'\bsugar\D{0,5}(\d{2,3})\b'),
    }..removeWhere((_, v) => v == null);
    return {'complaints': complaints, 'vitals': found, 'examination': exam.toList()};
  }

  /// Puts the record itself into sentences, so nothing in it is invented.
  static String _summary(Map<String, dynamic> input) {
    String list(Object? x) => (x as List).join(', ');
    final past = input['pastVisits'] as List;
    String when(int days) => switch (days) { 0 => 'Today', 1 => 'Yesterday', _ => '$days days ago' };
    String visit(Map v) => [
          (v['diagnosis'] as String).isEmpty ? 'no diagnosis entered' : v['diagnosis'],
          if ((v['vitals'] as Map).containsKey('BP')) 'BP ${v['vitals']['BP']}',
          if ((v['medicines'] as List).isNotEmpty) 'given ${list(v['medicines'])}',
        ].join(', ');
    return [
      '${input['age']} years, ${(input['sex'] as String).toLowerCase()}. Allergy: ${_allergies(input['allergies'])}.',
      if ((input['longTermIllness'] as List).isNotEmpty) 'Long-term illness: ${list(input['longTermIllness'])}.',
      if ((input['regularMedicines'] as String).isNotEmpty) 'Regular medicines: ${input['regularMedicines']}.',
      if (past.isEmpty) 'No finished visits yet.',
      for (final v in past) '${when(v['daysAgo'] as int)}: ${visit(v as Map)}.',
    ].join('\n');
  }
}
