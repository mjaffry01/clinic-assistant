import 'models.dart';
import 'regulatory.dart';
import 'rx_checks.dart';

// Fixed safety rules. Nothing here uses AI or the internet.

/// Medicine groups, and the words in a name that give them away. Also a backstop for medicines added
/// without a group, or with the wrong one. DRAFT until the doctor has checked them.
final _groupWords = <String, RegExp>{
  'Penicillin': RegExp('cillin|co-?amoxiclav'),
  'Sulfa drugs': RegExp('sulfameth|sulfadiazine|sulfasalazine|sulfadoxine|sulfacetamide|co-?trimoxazole|sulfabenzamide|'
      'sulfaguanidine|sulfalene|sulfanilamide|sulfathiazole|sulfisoxazole'),
  'Painkillers (NSAIDs)': RegExp('diclofenac|aceclofenac|naproxen|ketorolac|aspirin|nimesulide|indomethacin|indometacin|'
      'etodolac|coxib|bromfenac|nepafenac|salicylate|salicylamide|profen|oxicam|fenamic|fenamate|flufenamide|acemetacin|'
      'sulindac|diflunisal|nabumetone|oxaprozin|phenylbutazone|tolmetin'),
  'Cephalosporins': RegExp(r'\bcef|\bceph'),
  'Macrolides': RegExp('azithromycin|clarithromycin|erythromycin|roxithromycin|spiramycin'),
  'Fluoroquinolones': RegExp('floxacin|ozenoxacin|nalidixic'),
  'Tetracyclines': RegExp('cycline'),
  'Opioids': RegExp(r'tramadol|tapentadol|\bmorphine|codeine|fentanil|fentanyl|codone|hydromorphone|pethidine|buprenorphine|'
      'methadone|pentazocine|butorphanol|nalbuphine|propoxyphene'),
  'Antiseizure (phenytoin type)': RegExp('carbamazepine|carbazepine|phenytoin|phenobarbital|lamotrigine|primidone'),
  'Local anaesthetics': RegExp(r'caine\b|oxethazaine'),
  'Iodinated contrast': RegExp('iohexol|iopamidol|iodixanol|iopromide|ioversol|iomeprol|iobitridol|diatrizo|iothalam'),
  'Gadolinium contrast': RegExp('gado'),
  'Iron injection': RegExp('iron sucrose|carboxymaltose|iron dextran|isomaltoside|ferumoxytol|ferric gluconate'),
};
final allergyGroups = [..._groupWords.keys];

/// Groups that can share an allergy with another. The doctor is warned, not stopped.
const _related = {
  'Penicillin': ['Cephalosporins'],
  'Cephalosporins': ['Penicillin'],
};

/// Two ways of writing the same salt. The left is turned into the right before names are compared.
const _sameSalt = {
  'sulph': 'sulf',
  'acetaminophen': 'paracetamol',
  'levalbuterol': 'levosalbutamol',
  'albuterol': 'salbutamol',
  'epinephrine': 'adrenaline',
  'glyburide': 'glibenclamide',
  'rifampin': 'rifampicin',
  'meperidine': 'pethidine',
  'isoproterenol': 'isoprenaline',
  'scopolamine': 'hyoscine',
  'ergonovine': 'ergometrine',
  'phytonadione': 'phytomenadione',
  'ursodiol': 'ursodeoxycholic',
  'amoxy': 'amoxi',
  'fruse': 'furose',
  'lignoc': 'lidoc',
  'torase': 'torse',
  'cephal': 'cefal',
  'cepha': 'cefa',
  'cyclospor': 'ciclospor',
  'aciclo': 'acyclo',
  'aluminium': 'aluminum',
  'mesalaz': 'mesalam',
  'guaiphen': 'guaifen',
  'beclometas': 'beclomethas',
  'methylcobalamin': 'mecobalamin',
  'phenobarbitone': 'phenobarbital',
  'nicoumalone': 'acenocoumarol',
  'etamsylate': 'ethamsylate',
  'dosulepin': 'dothiepin',
  'benzhexol': 'trihexyphenidyl',
  'glyceryl trinitrate': 'nitroglycerin',
  'acetylsalicylic': 'aspirin',
  'cotrimoxazole': 'sulfamethoxazole trimethoprim',
  'co-trimoxazole': 'sulfamethoxazole trimethoprim',
  'co-amoxiclav': 'amoxicillin clavulan',
  'coamoxiclav': 'amoxicillin clavulan',
};
final _sameSaltWords = RegExp(_sameSalt.keys.join('|'));

/// Lower case, with each salt written one way, so "Acetaminophen" and "Paracetamol" compare as equal.
String plainName(String name) =>
    name.toLowerCase().replaceAllMapped(_sameSaltWords, (m) => _sameSalt[m[0]]!);

/// The kind of medicine that [name] gives away: tablet, capsule or other. Only the first two get
/// ready doses, so anything that is not swallowed must be "other".
String formInName(String name) {
  final n = name.toLowerCase();
  final tablet = RegExp(r'\btab').hasMatch(n), capsule = RegExp(r'\bcap(s\b|su|ul|\b)').hasMatch(n);
  if (RegExp(r'vaginal|\bkit\b|combikit|inhal|rotacap|cutaneous').hasMatch(n) || tablet && capsule) return 'other';
  if (tablet) return 'tablet';
  if (capsule) return 'capsule';
  final other = RegExp(r'injection|syrup|suspension|cream|ointment|\bgel\b|drop|powder|solution|lotion|respul|'
      r'spray|sachet|granules|liquid|soap|shampoo|infusion|vaccine|insulin|tonic|strip|lozenge|wash|w/w|w/v|'
      r'suppositor|pessary|patch|film|foam|emulsion|paste|implant|elixir|lyophilisate|chewing gum|stick|\boil\b|'
      r'\bring\b|delivery system|nebuli|bathing');
  return other.hasMatch(n) ? 'other' : 'tablet';
}

/// The allergy group that the name itself gives away, or null if the doctor must say.
String? groupInName(String name) {
  final text = plainName(name);
  return _groupWords.entries.where((g) => g.value.hasMatch(text)).firstOrNull?.key;
}

/// Words in "what caused it?" that do not name a substance.
const _notNames = {
  'acid', 'allergy', 'allergic', 'after', 'capsule', 'capsules', 'cream', 'drops', 'drug', 'from', 'hydrochloride',
  'injection', 'medicine', 'medicines', 'oral', 'ointment', 'potassium', 'rash', 'reaction', 'severe', 'sodium', 'syrup',
  'tablet', 'tablets', 'taking', 'with',
};

/// The group this allergy rules out, or null when only the exact substance is avoided.
String? avoidedGroup(Allergy a) => !a.wholeGroup && a.substance.trim().isNotEmpty
    ? null
    : a.group.isNotEmpty
        ? a.group
        : groupInName(a.substance);

bool _inGroup(Medicine m, String text, String? group) =>
    group != null && (m.allergyGroup == group || (_groupWords[group]?.hasMatch(text) ?? false));

bool _hits(Allergy a, Medicine m, String text) =>
    _inGroup(m, text, avoidedGroup(a)) ||
    plainName(a.substance)
        .split(RegExp(r'[^a-z0-9-]+'))
        .any((w) => w.length >= 4 && !_notNames.contains(w) && text.contains(w));

String _names(Medicine m) => plainName('${m.salt} ${m.brands.join(' ')}');

/// A food only matters if the product contains it, and a side effect is not an allergy: these warn.
bool _warnsOnly(Allergy a) => a.kind == 'Food' || a.reaction == sideEffectOnly;

/// The recorded allergy that [m] clashes with, or null. It shows the reaction and how sure we are.
String? allergyClash(Medicine m, Patient p) {
  final text = _names(m);
  return p.activeAllergies.where((a) => !_warnsOnly(a) && _hits(a, m, text)).firstOrNull?.label;
}

/// What the doctor should weigh up about [m], although the app does not stop it.
List<String> allergyCautions(Medicine m, Patient p) {
  final text = _names(m);
  return [
    for (final a in p.activeAllergies)
      if (_warnsOnly(a) && _hits(a, m, text))
        a.kind == 'Food' ? 'Recorded food allergy: ${a.label}.' : 'It gave a side effect before: ${a.label}.'
      else if (_related[avoidedGroup(a)]?.where((g) => _inGroup(m, text, g)).firstOrNull case final g?)
        '${g == 'Penicillin' ? 'Penicillins' : g} can cross-react with the recorded allergy: ${a.label}.'
      else if (avoidedGroup(a) == 'Penicillin' && text.contains('penem'))
        'Carbapenems can cross-react with the recorded allergy: ${a.label}.',
  ];
}

/// What the app could and could not check, in words for the medicine card.
({String text, bool warn}) checkSummary(Medicine m, Patient p) {
  const rest = 'Only a short list of interactions is checked, so look up the rest.';
  if (p.allergyStatus == '') {
    return (text: 'No allergy answer is recorded for this patient. $rest', warn: true);
  }
  if (p.allergyStatus == allergyUnsure && !p.hasAllergy) {
    return (text: "The patient's allergies could not be confirmed, so ask again. $rest", warn: true);
  }
  final cautions = allergyCautions(m, p);
  if (cautions.isNotEmpty) return (text: '${cautions.join(' ')} $rest', warn: true);
  // Typed words can be a brand, an ingredient or a misspelling, which a name check can miss.
  final typed = p.activeAllergies.where((a) => a.substance.trim().isNotEmpty && a.kind != 'Surroundings or insects');
  if (typed.isNotEmpty) {
    final pack = typed.any((a) => a.kind != 'Medicine') ? ' The app does not know what is in each brand, so read the pack.' : '';
    return (text: 'Check it yourself against the allergy to ${typed.map((a) => a.name).join(', ')}.$pack $rest', warn: true);
  }
  if (p.activeAllergies.any((a) => a.kind == 'Medicine') && m.allergyGroup == null) {
    return (text: 'Its allergy group is not set, so check it yourself. $rest', warn: true);
  }
  return (text: p.hasAllergy ? 'No clash with the recorded allergy. $rest' : 'No known allergy. $rest', warn: false);
}

/// What to ask when the patient's word for the allergy is too vague to act on.
String? allergyQuestion(Allergy a) {
  final t = plainName(a.substance);
  if (RegExp(r'^\s*sul(f|ph)a?( drugs?)?\s*$').hasMatch(t) || a.group == 'Sulfa drugs' && t.trim().isEmpty) {
    return 'Ask which sulfa medicine caused it.';
  }
  if (t.contains('iodine')) return 'Ask whether it followed a scan injection, a skin antiseptic or something else.';
  if (RegExp('shellfish|prawn|shrimp|crab').hasMatch(t)) {
    return 'A shellfish allergy alone is not a reason to avoid iodinated contrast.';
  }
  return null;
}

const vitalLabels = ['BP', 'Pulse', 'Temp °F', 'SpO2 %', 'Height cm', 'Weight kg', 'Waist cm', 'Sugar mg/dL'];

/// Sample adult limits, kept wide to catch typing mistakes. The doctor must confirm them.
const _adultLimits = <String, (num, num)>{
  'Pulse': (30, 220),
  'Temp °F': (93, 107),
  'SpO2 %': (60, 100),
  'Height cm': (100, 230),
  'Weight kg': (25, 250),
  'Waist cm': (50, 200),
  'Sugar mg/dL': (30, 600),
};

/// Why a reading looks like a typing mistake, or null. Children's limits are not
/// set yet, so for a child only the format is checked.
String? vitalProblem(String label, String raw, {required bool child}) {
  final v = raw.trim();
  if (v.isEmpty) return null;
  const outside = 'This is outside the usual limits.';
  if (label == 'BP') {
    final m = RegExp(r'^(\d{1,4})\s*/\s*(\d{1,4})$').firstMatch(v);
    if (m == null) return 'Write it as two numbers, such as 120/80.';
    final hi = int.parse(m[1]!), lo = int.parse(m[2]!);
    if (lo >= hi) return 'The lower number should be smaller than the upper one.';
    return !child && (hi < 60 || hi > 260 || lo < 30 || lo > 160) ? outside : null;
  }
  final n = num.tryParse(v);
  if (n == null || !n.isFinite || n < 0) return 'This is not a number.';
  if (label == 'Temp °F' && n >= 34 && n <= 43) return 'This looks like °C. The app records °F.';
  if (label == 'Height cm' && n >= 3 && n < 8) return 'This looks like feet. The app records cm.';
  if (label == 'SpO2 %' && n > 100) return 'This cannot be more than 100.';
  if (child) return null;
  if (label == 'Waist cm' && n >= 20 && n < 50) return 'This looks like inches. The app records cm.';
  final (low, high) = _adultLimits[label]!;
  return n < low || n > high ? outside : null;
}

/// Body mass index of an adult from this visit's height and weight. '' for a child, whose BMI needs growth charts,
/// and when a reading is missing or looks like a typing mistake.
String bmiText(Visit v, Patient p) {
  final cm = num.tryParse(v.vital('Height cm')), kg = num.tryParse(v.vital('Weight kg'));
  if (p.isChildAt(v.date) || cm == null || kg == null || cm <= 0 || kg <= 0) return '';
  for (final x in ['Height cm', 'Weight kg']) {
    if (vitalProblem(x, v.vital(x), child: false) != null && v.vitalsKept[x] != v.vital(x)) return '';
  }
  return (kg * 10000 / (cm * cm)).toStringAsFixed(1);
}

/// What an adult's BMI and waist mean, for the doctor's screen only. Never printed.
/// Limits for Indian adults: Misra A et al., J Assoc Physicians India 2009;57:163-170, with the WHO limit of 18.5 for
/// underweight.
List<({String text, bool high})> bodyNotes(Visit v, Patient p) {
  final shown = bmiText(v, p), bmi = num.tryParse(shown), raw = v.vital('Waist cm'), waist = num.tryParse(raw);
  final waistSure = vitalProblem('Waist cm', raw, child: false) == null || v.vitalsKept['Waist cm'] == raw;
  final limit = switch (p.sex) { 'Male' => 90, 'Female' => 80, _ => null };
  return [
    if (bmi != null)
      (
        text: 'BMI $shown: ${switch (bmi) { < 18.5 => 'Underweight', < 23 => 'Normal', < 25 => 'Overweight', _ => 'Obese' }}',
        high: bmi < 18.5 || bmi >= 23,
      ),
    if (waist != null && limit != null && waistSure && !p.isChildAt(v.date))
      (
        text: waist >= limit
            ? 'Waist $raw cm: High ($limit cm or more for a ${p.sex == 'Male' ? 'man' : 'woman'})'
            : 'Waist $raw cm: Normal',
        high: waist >= limit,
      ),
  ];
}

const _foodHi = {
  'before food': 'खाने से पहले',
  'after food': 'खाने के बाद',
  'on an empty stomach': 'खाली पेट',
};

/// The line printed for the patient. Both are empty while the dose is incomplete.
({String en, String hi}) doseText(RxItem r) {
  const none = (en: '', hi: '');
  final m = r.medicine;
  if (r.own) return (en: r.ownEn.trim(), hi: r.ownHi.trim());
  if (m.fixedEn.isNotEmpty) return (en: m.fixedEn, hi: m.fixedHi);
  if (r.dose.isEmpty || r.days <= 0) return none;
  final span = '${r.days} ${r.days == 1 ? 'day' : 'days'}';
  if (r.dose == 'SOS') {
    if (m.sosEn.isEmpty) return none;
    return (en: '${m.sosEn}, up to $span', hi: m.sosHi.isEmpty ? '' : '${m.sosHi}, अधिकतम ${r.days} दिन');
  }
  final parts = r.dose.split('-');
  if (parts.length != 3 || parts.any((x) => x != '0' && x != '1')) return none;
  List<String> pick(List<String> names) => [
        for (var i = 0; i < 3; i++)
          if (parts[i] == '1') names[i],
      ];
  final en = pick(['morning', 'afternoon', 'night']), hi = pick(['सुबह', 'दोपहर', 'रात']);
  if (en.isEmpty) return none;
  String join(List<String> w, String and) =>
      w.length == 1 ? w[0] : '${w.sublist(0, w.length - 1).join(', ')} $and ${w.last}';
  final when = en.length > 1
      ? join(en, 'and')
      : en[0] == 'night'
          ? 'at night'
          : 'in the ${en[0]}';
  final whenHi = hi.length == 1 && hi[0] == 'रात' ? 'रात को' : join(hi, 'और');
  final (unit, unitHi) = m.form == 'capsule' ? ('capsule', 'कैप्सूल') : ('tablet', 'गोली');
  final food = m.food.isEmpty ? '' : ', ${m.food}';
  final foodHi = m.food.isEmpty ? '' : ', ${_foodHi[m.food]}';
  return (en: '1 $unit $when$food, for $span', hi: '1 $unitHi $whenHi$foodHi, ${r.days} दिन तक');
}

/// What to look at once more before signing: medicines that the India drug rules do not clearly allow or ban.
List<String> regulatoryNotes(Visit v, Patient p) => [
      for (final r in v.rx)
        if (overridden(r, p, v.date))
          '${r.medicine.salt}: ${r.overrideFor} You prescribe it anyway: ${r.overrideWhy.trim()}',
      for (final r in v.rx)
        for (final a in regAlerts(r.medicine, age: p.ageAt(v.date)))
          if (!a.blocks) '${r.medicine.salt}: ${a.text}',
      for (final c in rxChecks(v, p))
        if (!c.decide || v.checksKept.contains(c.id)) '${c.text}${c.decide ? ' You chose to keep it.' : ''}',
    ];

/// Why the app will not add or print a medicine until the doctor decides. Null if nothing stops it.
String? stopFor(Medicine m, Patient p, DateTime day) => switch ([
      if (allergyClash(m, p) case final a?) 'It clashes with the allergy to $a.',
      if (regAlert(m, age: p.ageAt(day)) case final a? when a.blocks) a.text,
    ]) {
      [] => null,
      final all => all.join(' '),
    };

/// Whether the doctor wrote a reason for exactly the stop that applies now.
bool overridden(RxItem r, Patient p, DateTime day) =>
    r.overrideWhy.trim().isNotEmpty && r.overrideFor == stopFor(r.medicine, p, day);

/// Everything that must be fixed before a prescription can be printed or shared.
List<String> prescriptionBlocks(Visit v, Patient p, DoctorProfile d) => [
      if (d.missing.isNotEmpty) 'Add the ${d.missing.join(', ')} in Settings.',
      if (v.diagnosis.trim().isEmpty && v.suspected.trim().isEmpty) 'Enter the diagnosis, or what you suspect.',
      if (v.proved && v.proof.trim().isEmpty) 'Write which report proves the diagnosis, or choose "Clinical".',
      for (final r in v.rx)
        if (stopFor(r.medicine, p, v.date) case final x? when !overridden(r, p, v.date))
          'Remove ${r.medicine.salt}, or go back and write why you prescribe it anyway. $x'
        else if (doseText(r).en.isEmpty)
          'Complete the dose for ${r.medicine.salt}.',
      // A finished prescription can always be printed again.
      if (v.status != VisitStatus.done)
        for (final c in openChecks(v, p)) 'Go back and change this, or tap "Keep it": ${c.text}',
    ];
