import 'guide.dart';
import 'models.dart';
import 'regulatory.dart';
import 'rules.dart';

// Checks on the whole prescription: daily dose, the same ingredient twice, and a short list of interactions.
// They cover only what is written here. The doctor can keep any of them. DRAFT until the doctor has checked them.

class RxCheck {
  /// Changes when the facts change, so that a kept warning returns after a new dose or medicine.
  final String id, text;

  /// The salts on the prescription that it is about.
  final List<String> salts;

  /// Whether printing waits until the doctor changes something or keeps it.
  final bool decide;
  const RxCheck(this.id, this.text, this.salts, {this.decide = true});
}

/// Tablets or capsules a day in an instruction, or null when the words do not settle it.
double? unitsIn(String words) {
  var t = words.toLowerCase();
  const numbers = {'half': '0.5', 'one': '1', 'two': '2', 'three': '3', 'four': '4', 'thrice': '3 times', 'twice': '2 times', 'once': '1 times'};
  numbers.forEach((w, n) => t = t.replaceAll(RegExp('\\b$w\\b'), n));
  t = t.replaceAll(RegExp(r'\b(for|up to|maximum|max)\s+\d+\s+(days?|weeks?|months?)\b'), ' ');
  if (RegExp(r'\b(weeks?|weekly|months?|monthly|alternate|other day|then|first|or|ml|day \d)\b').hasMatch(t)) return null;
  if (RegExp(r'(?<![\d-])(\d)-(\d)-(\d)(?![\d-])').firstMatch(t) case final m?) {
    return double.parse(m[1]!) + double.parse(m[2]!) + double.parse(m[3]!);
  }
  final amounts = RegExp(r'(\d+(?:\.\d+)?)\s*(?:tablets?|tabs?|capsules?|caps?)\b').allMatches(t).toList();
  if (amounts.length != 1) return null;
  final each = double.parse(amounts.single[1]!);
  if (RegExp(r'(\d+)\s*(?:times|x)\b').firstMatch(t) case final m?) return each * int.parse(m[1]!);
  if (RegExp(r'(\d+)(?:\s*(?:-|to)\s*\d+)?\s*(?:hours?|hrs?|hourly)\b').firstMatch(t) case final m?) {
    final hours = int.parse(m[1]!);
    return hours == 0 ? null : each * (24 ~/ hours);
  }
  for (final (w, n) in const [('od', 1), ('bd', 2), ('bid', 2), ('tds', 3), ('tid', 3), ('qid', 4), ('qds', 4)]) {
    if (RegExp('\\b$w\\b').hasMatch(t)) return each * n;
  }
  final when = RegExp(r'\b(morning|noon|afternoon|evening|night|bedtime)\b').allMatches(t).map((m) => m[1]).toSet().length;
  if (when > 0) return each * when;
  return RegExp(r'\b(daily|a day|every day)\b').hasMatch(t) ? each : null;
}

/// The most tablets or capsules a day that this line allows.
double? unitsADay(RxItem r) {
  final m = r.medicine;
  if (m.form == 'other') return null;
  if (r.own) return unitsIn(r.ownEn);
  if (m.fixedEn.isNotEmpty) return unitsIn(m.fixedEn);
  return r.dose == 'SOS' ? unitsIn(m.sosEn) : unitsIn(r.dose);
}

String amountText(double mg) {
  final (n, unit) = mg < 1 ? (mg * 1000, 'mcg') : (mg, 'mg');
  final digits = n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(1);
  return '${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')} $unit';
}

/// What one line comes to in a day against the reference, in words for the medicine card. Null without a limit.
({String text, bool warn})? doseCheck(RxItem r) {
  final found = <String>[];
  var warn = false;
  for (final e in ingredientsOf(r.medicine.salt).entries) {
    final g = drugGuides[guideKey(e.key)];
    if (g == null || g.maxMg == 0 || e.key == 'trimethoprim') continue;
    final units = unitsADay(r), limit = 'The reference limit is ${amountText(g.maxMg)} a day${g.maxFor.isEmpty ? '' : ' ${g.maxFor}'}.';
    if (units == null || e.value == null) {
      warn = true;
      found.add('The app could not work out the daily dose of ${g.name}. $limit');
    } else {
      warn = warn || units * e.value! > g.maxMg + 0.0001;
      found.add('${g.name}: ${amountText(units * e.value!)} a day at most. $limit');
    }
  }
  return found.isEmpty ? null : (text: found.join(' '), warn: warn);
}

final _thinners = RegExp(r'warfarin|acenocoumarol|clopidogrel|prasugrel|ticagrelor|apixaban|rivaroxaban|dabigatran|heparin|enoxaparin');
final _nsaid = RegExp(r'diclofenac|aceclofenac|naproxen|ketorolac|aspirin|nimesulide|indomethacin|etodolac|coxib|profen\b|oxicam|mefenamic');
final _minerals = RegExp(r'calcium|iron\b|ferrous|ferric|zinc|magnesium|aluminum|antacid');

/// One medicine, another, what to do, and whether the doctor must decide before printing.
final _pairs = <(RegExp, RegExp, String, bool)>[
  (RegExp('ciprofloxacin'), RegExp('tizanidine'), 'Never together: tizanidine rises to dangerous levels. Change one of them.', true),
  (RegExp('sulfamethoxazole'), RegExp('warfarin|acenocoumarol'), 'Bleeding risk: it strengthens this blood thinner. Choose another antibiotic or check INR.', true),
  (_nsaid, _thinners, 'Bleeding risk: this painkiller with a medicine that prevents clots.', true),
  (
    RegExp(r'morphine|tramadol|codeine|tapentadol|fentanyl|buprenorphine'),
    RegExp(r'zepam\b|zolam\b|zolpidem|clobazam|chlordiazepoxide|pregabalin|gabapentin'),
    'Together they can slow or stop breathing.',
    true
  ),
  (RegExp('lamotrigine'), RegExp('valpro'), 'Valproate doubles lamotrigine levels and the risk of a severe rash. Start at 25 mg every other day.', true),
  (RegExp('allopurinol'), RegExp('azathioprine|mercaptopurine'), 'Allopurinol makes this medicine dangerously strong.', true),
  (RegExp('atorvastatin|simvastatin'), RegExp('clarithromycin|itraconazole|ciclosporin'), 'Raises the risk of muscle breakdown.', true),
  (
    RegExp('azithromycin|ciprofloxacin'),
    RegExp(r'amiodarone|sotalol|haloperidol|citalopram|domperidone|ondansetron|hydroxychloroquine|clarithromycin|levofloxacin|moxifloxacin'),
    'Both can lengthen the QT interval and disturb the heart rhythm.',
    true
  ),
  (
    RegExp('carbamazepine|phenytoin'),
    RegExp(r'estradiol|norgestrel|norethisterone|desogestrel|contracepti'),
    'It makes hormonal contraception unreliable.',
    true
  ),
  (_nsaid, RegExp(r'sartan\b|[a-z]{3}pril\b|furosemide|torsemide|hydrochlorothiazide|chlorthalidone|spironolactone'), 'Can harm the kidneys and weaken this BP or water tablet.', false),
  (RegExp('ciprofloxacin|doxycycline|levothyroxine'), _minerals, 'The mineral blocks its absorption. Tell the patient to keep them hours apart.', false),
];

final _antihistamine = RegExp(r'cetirizine|chlorpheniramine|fexofenadine|loratadine|hydroxyzine|diphenhydramine|promethazine|bilastine|cyproheptadine');

/// Everything to weigh up about the prescription as a whole.
List<RxCheck> rxChecks(Visit v, Patient p) {
  final found = <RxCheck>[], names = [for (final r in v.rx) plainName(r.medicine.salt)];
  final salts = [for (final r in v.rx) r.medicine.salt], parts = [for (final s in salts) ingredientsOf(s)];
  final regular = plainName(p.regularMedicines);

  // The same ingredient in two products, and the day's total of each.
  final holders = <String, List<int>>{};
  for (final (i, x) in parts.indexed) {
    for (final name in x.keys) {
      (holders[name] ??= []).add(i);
    }
  }
  holders.forEach((name, at) {
    final g = drugGuides[guideKey(name)], these = [for (final i in at) salts[i]], shown = g?.name ?? name;
    final vitamin = RegExp(r'vitamin|folic|zinc|calcium|ferr|iron|nicotinamide').hasMatch(name);
    if (at.length > 1) {
      found.add(RxCheck('dup:$name:${these.join('|')}', '$shown is in ${at.length} medicines: ${these.join(' and ')}.', these, decide: !vitamin));
    } else if (name.length > 4 && regular.contains(name)) {
      found.add(RxCheck('regular:$name', 'The patient already takes $shown as a regular medicine. Check that it is not taken twice.', these, decide: false));
    }
    if (g == null || g.maxMg == 0 || name == 'trimethoprim' || p.isChildAt(v.date)) return;
    var total = 0.0;
    for (final i in at) {
      total += (unitsADay(v.rx[i]) ?? 0) * (parts[i][name] ?? 0);
    }
    if (total > g.maxMg + 0.0001) {
      found.add(RxCheck('max:$name:${amountText(total)}',
          '$shown comes to ${amountText(total)} a day. The reference limit is ${amountText(g.maxMg)}${g.maxFor.isEmpty ? '' : ' ${g.maxFor}'}.', these));
    }
  });

  for (final (what, words, decide) in [
    ('anti-inflammatory painkillers (NSAIDs)', _nsaid, true),
    ('antihistamines', _antihistamine, false),
  ]) {
    final kinds = {
      for (final x in holders.keys) if (words.hasMatch(x)) x,
      for (final m in words.allMatches(regular)) RegExp('\\S*${RegExp.escape(m[0]!)}\\S*').firstMatch(regular)![0]!.replaceAll(RegExp(r'[^a-z-]'), ''),
    };
    final mine = [for (final (i, n) in names.indexed) if (words.hasMatch(n)) salts[i]];
    if (kinds.length > 1 && mine.isNotEmpty) {
      found.add(RxCheck('kind:$what:${(kinds.toList()..sort()).join('|')}', 'Two $what together: ${kinds.join(' and ')}.', mine, decide: decide));
    }
  }

  for (final (a, b, why, decide) in _pairs) {
    for (final (i, one) in names.indexed) {
      for (final (x, y) in [(a, b), (b, a)]) {
        if (!x.hasMatch(one)) continue;
        if (y.firstMatch(regular) != null) {
          final word = RegExp('\\S*(?:${y.pattern})\\S*').firstMatch(regular)?[0] ?? '';
          found.add(RxCheck('pair:${salts[i]}:regular $word', '${salts[i]} with the regular medicine $word. $why', [salts[i]], decide: decide));
        }
        if (x != a) continue;
        for (final (j, other) in names.indexed) {
          if (j != i && y.hasMatch(other)) {
            found.add(RxCheck('pair:${salts[i]}:${salts[j]}', '${salts[i]} with ${salts[j]}. $why', [salts[i], salts[j]], decide: decide));
          }
        }
      }
    }
  }
  return found;
}

/// Warnings that still wait for the doctor's decision.
List<RxCheck> openChecks(Visit v, Patient p) => [
      for (final c in rxChecks(v, p))
        if (c.decide && !v.checksKept.contains(c.id)) c,
    ];

/// What the guide says about [m] for this patient's age, sex and illnesses.
List<String> patientNotes(Medicine m, Patient p, DateTime day) {
  final age = p.ageAt(day), illness = p.illnesses.join(', ').toLowerCase();
  return [
    for (final g in guidesFor(m)) ...[
      for (final e in g.illness.entries)
        if (illness.contains(e.key)) '${p.illnesses.firstWhere((x) => x.toLowerCase().contains(e.key))}: ${e.value}',
      if (age >= 65 && g.older.isNotEmpty) g.older,
      if (p.sex == 'Female' && age >= 12 && age <= 55 && g.pregnancy.isNotEmpty) 'If she could be pregnant: ${g.pregnancy}',
    ],
  ];
}
