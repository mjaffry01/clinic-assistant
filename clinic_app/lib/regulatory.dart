import 'banned.dart';
import 'models.dart';
import 'rules.dart';

// The India drug regulatory alert. Fixed rules: nothing here uses AI or the internet.
// It covers legal prohibitions and restrictions only, not recalls or safety advisories.
// DRAFT until the doctor has checked it.

/// When the notifications on CDSCO's website were last read for these rules.
const rulesCheckedOn = '2026-12-19';

enum Ruling {
  /// Prohibited for everyone.
  prohibited,

  /// Must not be used in a patient of this age.
  notForPatient,

  /// The details on record are not enough to tell, or a court case leaves it open.
  verify,

  /// Lawful, but only under the conditions shown.
  conditions,
}

class RegAlert {
  final Ruling ruling;

  /// The product as the notification words it, and what the notification says about it.
  final String product, restriction;

  /// Such as "S.O. 3389(E)", and its date as year-month-day.
  final String notification, date;
  const RegAlert(this.ruling, this.product, this.restriction, this.notification, this.date);

  bool get blocks => ruling == Ruling.prohibited || ruling == Ruling.notForPatient;

  String get title => switch (ruling) {
        Ruling.prohibited => 'Prohibited in India',
        Ruling.notForPatient => "Not allowed at this patient's age",
        Ruling.verify => 'Regulatory status needs verification',
        Ruling.conditions => 'Allowed in India only with conditions',
      };

  String get dated => date.split('-').reversed.join('-');

  String get text => '$title. $restriction Notification: $notification, dated $dated. It names: $product.';
}

/// One prohibited combination, taken apart so that a product can be compared with it.
class _Combination {
  final String name, notification, date;

  /// Why it is not simply prohibited, or ''.
  final String open;
  final _Product made;
  _Combination(this.name, this.notification, this.date, [this.open = '']) : made = _Product(name);
}

const _quashed =
    'The Delhi High Court quashed this notification in 2019. The government appealed, and the outcome is not recorded here.';
const _underReview =
    'The Supreme Court left this one open in 2019, and an expert committee was still examining it in November 2021.';

/// Notifications of 2018 that are not settled, by S.O. number.
const _open = {
  4379: _quashed,
  4429: _quashed,
  4471: _quashed,
  4472: _quashed,
  4479: _quashed,
  4532: _underReview,
  4689: _underReview,
};

/// From CDSCO's list of the 14 combinations of 2 June 2023, its list of 22 November 2021, and S.O. 3284(E).
const _more = [
  ('Nimesulide + Paracetamol dispersible tablets', 'S.O. 2394(E)', '2023-06-02'),
  ('Amoxicillin + Bromhexine', 'S.O. 2395(E)', '2023-06-02'),
  ('Pholcodine + Promethazine', 'S.O. 2396(E)', '2023-06-02'),
  (
    'Chlorpheniramine maleate + Dextromethorphan + Guaifenesin + Ammonium Chloride + Menthol',
    'S.O. 2397(E)',
    '2023-06-02'
  ),
  ('Chlorpheniramine Maleate + Codeine Syrup', 'S.O. 2398(E)', '2023-06-02'),
  ('Ammonium Chloride + Bromhexine + Dextromethorphan', 'S.O. 2399(E)', '2023-06-02'),
  ('Bromhexine + Dextromethorphan + Ammonium Chloride + Menthol', 'S.O. 2400(E)', '2023-06-02'),
  ('Dextromethorphan + Chlorpheniramine + Guaifenesin + Ammonium Chloride', 'S.O. 2401(E)', '2023-06-02'),
  ('Paracetamol + Bromhexine + Phenylephrine + Chlorpheniramine + Guaifenesin', 'S.O. 2402(E)', '2023-06-02'),
  ('Salbutamol + Bromhexine', 'S.O. 2403(E)', '2023-06-02'),
  ('Chlorpheniramine + Codeine Phosphate + Menthol Syrup', 'S.O. 2404(E)', '2023-06-02'),
  ('Phenytoin + Phenobarbitone sodium', 'S.O. 2405(E)', '2023-06-02'),
  (
    'Ammonium Chloride 100/125/110/130 mg + Sodium Citrate 40/55/46/55 mg + Chlorpheniramine Maleate 2.5/4/3/3 mg + '
        'Menthol 0.9/1/0.9/0.5 mg syrup',
    'S.O. 2406(E)',
    '2023-06-02'
  ),
  ('Salbutamol + Etofylline + Bromhexine', 'S.O. 2407(E)', '2023-06-02'),
  ('S(+) Etodolac + Paracetamol', 'S.O. 3284(E)', '2024-08-12'),
  ('Nitrofurantoin + Trimethoprim', 'G.S.R. 170(E)', '2001-03-12'),
  ('Diazepam + Diphenhydramine Hydrochloride', 'G.S.R. 169(E)', '2001-03-12'),
  ('Loperamide Hydrochloride + Furazolidone', 'G.S.R. 170(E)', '2001-03-12'),
  ('Cyproheptadine + Lysine', 'G.S.R. 170(E)', '2001-03-12'),
  ('Cyproheptadine + Peptone', 'G.S.R. 170(E)', '2001-03-12'),
];

/// Single medicines prohibited for human use in any form, from CDSCO's list of 22 November 2021.
const _single = [
  (['amidopyrine', 'aminopyrine'], 'G.S.R. 578(E)', '1983-07-23'),
  (['phenacetin'], 'G.S.R. 578(E)', '1983-07-23'),
  (['nialamide'], 'G.S.R. 578(E)', '1983-07-23'),
  (['practolol'], 'G.S.R. 578(E)', '1983-07-23'),
  (['methapyrilene'], 'G.S.R. 578(E)', '1983-07-23'),
  (['methaqualone'], 'G.S.R. 49(E)', '1984-01-31'),
  (['chloral hydrate', 'chloral'], 'G.S.R. 304(E)', '1991-06-07'),
  (['fenfluramine', 'dexfenfluramine'], 'G.S.R. 499(E)', '1998-08-14'),
  (['astemizole'], 'G.S.R. 191(E)', '2003-03-05'),
  (['terfenadine'], 'G.S.R. 191(E)', '2003-03-05'),
  (['phenformin'], 'G.S.R. 780(E)', '2003-10-01'),
  (['rofecoxib'], 'G.S.R. 810(E)', '2004-12-13'),
  (['valdecoxib'], 'G.S.R. 510(E)', '2005-07-28'),
  (['rimonabant'], 'G.S.R. 884(E)', '2009-12-11'),
  (['rosiglitazone'], 'G.S.R. 910(E)', '2010-11-12'),
  (['cisapride'], 'G.S.R. 82(E)', '2011-02-10'),
  (['sibutramine', 'r-sibutramine'], 'G.S.R. 82(E)', '2011-02-10'),
  (['tegaserod'], 'G.S.R. 218(E)', '2011-03-16'),
];

final _combinations = [
  for (final MapEntry(key: date, value: list) in bannedCombinations.entries)
    for (final MapEntry(key: no, value: name) in list.entries)
      _Combination(name, 'S.O. $no(E)', date, date == '2018-09-07' ? _open[no] ?? '' : ''),
  for (final (name, no, date) in _more) _Combination(name, no, date),
  _Combination('Vitamin B1 + Vitamin B6 + Vitamin B12', 'G.S.R. 702(E)', '1999-10-14',
      "It is prohibited in CDSCO's list of November 2021, yet the government's Jan Aushadhi list sells such an injection."),
];

Map<String, List<_Combination>> _by(String Function(_Product) key) {
  final map = <String, List<_Combination>>{};
  for (final c in _combinations) {
    map.putIfAbsent(key(c.made), () => []).add(c);
  }
  return map;
}

final _byIngredients = _by((p) => p.key), _byLooseIngredients = _by((p) => p.looseKey);

/// Other names for one ingredient, after [plainName] and once the salt is left out.
const _aliases = {
  'aspirin acid': 'aspirin',
  'acetyl salicylic acid': 'aspirin',
  'ascorbic acid': 'vitamin c',
  'cholecalciferol': 'vitamin d3',
  'colecalciferol': 'vitamin d3',
  'vit d3': 'vitamin d3',
  'alpha tocopherol': 'vitamin e',
  'alpha-tocopherol': 'vitamin e',
  'alphatocopherol': 'vitamin e',
  'tocopherol': 'vitamin e',
  'tocopheryl': 'vitamin e',
  'vit e': 'vitamin e',
  'thiamine': 'vitamin b1',
  'thiamin': 'vitamin b1',
  'riboflavine': 'vitamin b2',
  'riboflavin': 'vitamin b2',
  'pyridoxine': 'vitamin b6',
  'cyanocobalamin': 'vitamin b12',
  'vitamin b 12': 'vitamin b12',
  'niacinamide': 'nicotinamide',
  'dicycloverine': 'dicyclomine',
  'thyroxine': 'levothyroxine',
  'simeticone': 'simethicone',
  'activated dimethicone': 'simethicone',
  'dimethylpolysiloxane': 'simethicone',
  'clavulanic acid': 'clavulan',
  'clavulanic': 'clavulan',
  'clavulanate': 'clavulan',
  'clavulanate diluted': 'clavulan',
  'clomifene': 'clomiphene',
  'hydroxyethyltheophylline': 'etofylline',
  'hydroxyethyl theophylline': 'etofylline',
  'diethyl carbamazine': 'diethylcarbamazine',
  'coenzyme q10': 'ubidecarenone',
  'divalproex': 'valproate',
  'valproic acid': 'valproate',
  'oxytacaine': 'oxethazaine',
  'oxetacaine': 'oxethazaine',
  'flupenthixol': 'flupentixol',
  'frusemide': 'furosemide',
  'acetyl cysteine': 'acetylcysteine',
  'n-acetyl cysteine': 'acetylcysteine',
  'n-acetylcysteine': 'acetylcysteine',
  'n-acetyl l- cysteine': 'acetylcysteine',
  's-etodolac': 'etodolac',
  'gamma benzene hexachloride': 'lindane',
  'gama benzene hexachloride': 'lindane',
  'phenyl propanolamine': 'phenylpropanolamine',
  'methyl sulfonyl methane': 'msm',
  'methylsulfonylmethane': 'msm',
  'methylsulfonyl methane': 'msm',
  'dimethyl sulfone': 'msm',
  'terpine': 'terpin',
  'aloes': 'aloe',
  'aloe vera': 'aloe',
  'glycerine': 'glycerin',
  'glycerol': 'glycerin',
  'povidone-iodine': 'povidone iodine',
  'lactic acid bacillus': 'lactobacillus',
  'lactobacillus sporogenes': 'lactobacillus',
  'dried aluminum hydroxide': 'aluminum hydroxide',
  'sulfacetamide': 'sulfacetamide',
};

/// Minerals are sold as several salts that are not the same product, so their salt is kept.
final _mineral = RegExp(r'^(?:light |heavy |dried |elemental )?(zinc|calcium|magnesium|ferrous|ferric|iron|manganese|copper|'
    r'cupric|sodium|potassium|ammonium|aluminum|boric|bismuth|chromium|selenium|silver)\b');
final _saltWords = RegExp(r'\b(hydrochloride|hcl|dihydrochloride|hydrobromide|maleate|fumarate|besylate|besilate|mesylate|'
    r'sodium|potassium|magnesium|calcium|citrate|sulfate|phosphate|acetate|succinate|tartrate|nitrate|stearate|trihydrate|'
    r'dihydrate|monohydrate|hydrate|anhydrous|tromethamine|proxetil|axetil|dipropionate|valerate|propionate|gluconate|'
    r'chloride|mononitrate|bromide|bitartrate|furoate|pamoate|lactate|medoxomil|olamine)\b');

/// A product name taken apart: its ingredients, how much of each, and how it is given.
class _Product {
  static final _split = RegExp(r'\s*\+(?!\))\s*|\s+and\s+|\s+with\s+|\s*&\s*|,(?!\d)\s*|;\s*');
  static final _amount =
      RegExp(r'((?:\d+(?:\.\d+)?\s*(?:mg|mcg|g)?\s*/\s*)*\d+(?:\.\d+)?)\s*(mg|mcg|microgram|gm|g)\b(?:/\d*\s*(?:ml|each|g)\b)?');
  static final _notNames = RegExp(r'\b\d+(\.\d+)?\b|\bw/[wv]\b|%|\b(ip|bp|usp|nf|tablets?|capsules?|injections?|suspension|syrup|'
      r'oral|liquid|dispersible|topical|spray|cream|ointment|gel|lotion|drops?|solution|powder|soap|eye|ear|nasal|film|coated|'
      r'enteric|gastro-?resistant|sustained|extended|prolonged|modified|controlled|immediate|released?|sr|er|xr|pr|mr|for|'
      r'combikit|kit|combipack|of|the|in|vial|ampoule|sachet|chewable|hard|soft|gelatin|effervescent|mouth|dissolving|'
      r'ophthalmic|cutaneous|each|mg|mcg|ml|gm|g|iu|units?|per|drug)\b');
  static final _vitamin = RegExp(r'\bvit(amin)? ?[a-k] ?\d{0,2}\b|\bq10\b');
  static String _tidy(String s) =>
      s.replaceAll(RegExp(r'[.:]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'^[\s/-]+|[\s/-]+$'), '');

  final String plain;
  final ingredients = <String>[];

  /// Milligrams of each ingredient. Several numbers are the several strengths a notification lists.
  final amounts = <String, List<double>>{};

  _Product(String name) : plain = plainName(name) {
    // "S(+)" and "(SR)" are read from [plain]; other brackets only repeat the salt or the source.
    final text = plain.replaceAll(RegExp(r's\(\+\)[ -]*'), '').replaceAll(RegExp(r'\([^)]*\)'), ' ').replaceAll(
        RegExp(r'\beq\.? ?to .*?(?=\+|$)'), ' ');
    final parts = <(String bare, String full, String part)>[];
    for (final part in text.split(_split)) {
      final vitamin = _vitamin.firstMatch(part)?[0] ?? '';
      final full = _tidy(part
          .replaceAll(_amount, ' ')
          .replaceFirst(vitamin.isEmpty ? '#' : vitamin, '#')
          .replaceAll(_notNames, ' ')
          .replaceAll('#', vitamin));
      if (full.isEmpty) continue;
      var bare = _aliases[full] ?? full;
      if (bare == full && (!_mineral.hasMatch(full) || full.contains('clavulan'))) {
        final cut = _tidy(full.replaceAll(_saltWords, ' '));
        if (cut.isNotEmpty) bare = _aliases[cut] ?? cut;
      }
      parts.add((bare, full, part));
    }
    for (final (bare, full, part) in parts) {
      // Two salts of one medicine, such as metoprolol succinate and tartrate, are two ingredients.
      final name = parts.where((x) => x.$1 == bare).length > 1 ? full : bare;
      if (ingredients.contains(name)) continue;
      ingredients.add(name);
      if (_amount.firstMatch(part) case final m?) {
        final scale = switch (m[2]) { 'mg' => 1.0, 'g' || 'gm' => 1000.0, _ => 0.001 };
        amounts[name] = [
          for (final x in m[1]!.split('/')) double.parse(RegExp(r'\d+(\.\d+)?').firstMatch(x)![0]!) * scale,
        ];
      }
    }
    ingredients.sort();
  }

  late final key = ingredients.join('+');

  /// The same list with only the mineral's name, so that "zinc" meets "zinc gluconate".
  late final looseKey = (ingredients.map((x) => _mineral.firstMatch(x)?[1] ?? x).toList()..sort()).join('+');

  bool says(String words) => RegExp('\\b($words)\\b').hasMatch(plain);
  late final slow = says('sr|er|xr|pr|mr|sustained|extended|prolonged|modified|controlled');
  late final kit = says('combikit|kit|combipack');

  /// How it is given, or '' when the name does not say.
  late final form = says('injections?|infusion|vial|ampoule|intramuscular|intravenous|parenteral')
      ? 'injection'
      : says('eye|ophthalmic')
          ? 'eye'
          : says('ear|otic')
              ? 'ear'
              : says('soap')
                  ? 'soap'
                  : says('spray')
                      ? 'spray'
                      : says('cream|ointment|gel|lotion|shampoo|cutaneous|topical')
                          ? 'skin'
                          : says('suspension|syrup|liquid|solution|drops?|elixir|linctus')
                              ? 'liquid'
                              : says('dispersible|mouth dissolving|orodispersible')
                                  ? 'dispersible'
                                  : says('tablets?|tabs?')
                                      ? 'tablet'
                                      : says('capsules?|caps?')
                                          ? 'capsule'
                                          : '';
  late final oral = const ['', 'tablet', 'capsule', 'liquid', 'dispersible'].contains(form);
}

const _prohibits = 'The manufacture, sale and distribution of this combination for human use is prohibited.';

/// How [p] stands against a combination with the same ingredients, or null when it is outside the notification.
(Ruling, String)? _compare(_Product p, _Combination c, {required bool exact}) {
  final rule = c.made;
  final unsure = [
    if (c.open.isNotEmpty) c.open,
    if (!exact) 'The name or the notification does not say which salt of the mineral it is.',
    if (rule.kit && !p.kit) 'The notification is for a kit of separate tablets.',
    if (c.name.startsWith('S(+)') && !p.plain.contains('s(+)') && !p.plain.contains('s-etodolac'))
      'The notification is for S(+)-etodolac, and the name does not say which etodolac this is.',
  ];
  // Brackets such as "(as enteric coated tablet)" describe one ingredient, not the product.
  if (!rule.kit && rule.form.isNotEmpty && rule.form != p.form && !c.name.contains('(as ')) {
    if (p.form.isNotEmpty) return null;
    unsure.add('The notification is only for this form: ${rule.form}.');
  }
  if (rule.slow && !p.slow) {
    if (p.form.isNotEmpty && p.amounts.isNotEmpty) return null;
    unsure.add('The notification is only for a slow-release product.');
  }
  final strengths = rule.amounts;
  if (strengths.isNotEmpty) {
    if (strengths.keys.any((x) => p.amounts[x]?.length != 1)) {
      unsure.add('The notification is only for certain strengths, and the name does not give them all.');
    } else {
      final count = strengths.values.fold(1, (n, x) => x.length > n ? x.length : n);
      bool fits(int i) => strengths.entries.every((e) {
            final want = e.value.length == 1 ? e.value.single : e.value.elementAtOrNull(i);
            return want != null && (p.amounts[e.key]!.single - want).abs() < 0.001;
          });
      if (!Iterable<int>.generate(count).any(fits)) return null;
    }
  }
  return unsure.isEmpty ? (Ruling.prohibited, _prohibits) : (Ruling.verify, unsure.join(' '));
}

final _read = <String, _Product>{};
_Product _product(String name) {
  if (_read.length > 2000) _read.clear();
  return _read.putIfAbsent(name, () => _Product(name));
}

/// What is in a product, and the milligrams of each when the name gives one strength.
Map<String, double?> ingredientsOf(String name) {
  // "60,000 IU" is one amount, not two parts.
  final p = _product(name.replaceAll(RegExp(r'(?<=\d),(?=\d{3}\b)'), ''));
  return {for (final x in p.ingredients) x: p.amounts[x]?.length == 1 ? p.amounts[x]!.single : null};
}

final _steroid = RegExp(r'betamethasone|dexamethasone|prednisolone|prednisone|deflazacort|hydrocortisone');

/// Everything the rules say about [m], the most serious first. [age] is the patient's age in years, or
/// null when there is no patient, as in the medicine list.
List<RegAlert> regAlerts(Medicine m, {int? age}) {
  final name = m.salt.trim();
  if (name.isEmpty) return const [];
  var p = _product(name);
  // The form the doctor chose fills in for a name that does not say.
  if (p.form.isEmpty && m.form == 'capsule') p = _product('$name capsule');
  final several = p.ingredients.length > 1;
  final found = <RegAlert>[];
  void add(Ruling r, String product, String text, String no, String date) =>
      found.add(RegAlert(r, product, text, no, date));
  bool has(String x) => p.ingredients.contains(x);
  bool hasAny(List<String> x) => p.ingredients.any(x.contains);

  if (several) {
    final exact = _byIngredients[p.key];
    for (final c in exact ?? _byLooseIngredients[p.looseKey] ?? const <_Combination>[]) {
      // Two different named salts of a mineral are two products; only an unnamed salt leaves doubt.
      if (exact == null && ![...p.ingredients, ...c.made.ingredients].any((x) => _mineral.firstMatch(x)?[0] == x)) continue;
      if (_compare(p, c, exact: exact != null) case (final r, final text)?) add(r, c.name, text, c.notification, c.date);
    }
  }

  for (final (names, no, date) in _single) {
    if (hasAny(names)) {
      add(Ruling.prohibited, '${names.first} and its formulations', 'This medicine is prohibited for human use.', no, date);
    }
  }
  if (has('phenylpropanolamine')) {
    add(
        Ruling.verify,
        'Phenylpropanolamine and its formulations',
        "Prohibited for human use, but stayed by the Madras High Court in CDSCO's list of November 2021.",
        'G.S.R. 82(E)',
        '2011-02-10');
  }
  if (has('gatifloxacin') && !const ['eye', 'ear', 'skin'].contains(p.form)) {
    final sure = const ['tablet', 'capsule', 'dispersible', 'injection'].contains(p.form);
    add(
        sure ? Ruling.prohibited : Ruling.verify,
        'Gatifloxacin formulation for systemic use by any route, including oral and injectable',
        sure
            ? 'It is prohibited by mouth and by injection.'
            : 'It is prohibited by mouth and by injection, not as eye drops. The name does not say which this is.',
        'G.S.R. 218(E)',
        '2011-03-16');
  }
  for (final (x, no, date) in const [
    ('tetracycline', 'G.S.R. 578(E)', '1983-07-23'),
    ('oxytetracycline', 'G.S.R. 322(E)', '1984-05-03'),
    ('demeclocycline', 'G.S.R. 322(E)', '1984-05-03'),
  ]) {
    if (has(x) && p.form == 'liquid') {
      add(Ruling.prohibited, '$x liquid oral preparations', 'Liquid preparations by mouth are prohibited.', no, date);
    }
  }
  if (hasAny(const ['dextropropoxyphene', 'propoxyphene'])) {
    add(Ruling.conditions, 'Dextropropoxyphene', 'For cancer pain only, and not more than 300 mg a day.', 'G.S.R. 367(E)',
        '2017-04-13');
  }
  if (hasAny(const ['analgin', 'metamizole', 'dipyrone'])) {
    several
        ? add(Ruling.prohibited, 'Analgin with any other drug',
            'A fixed-dose combination of analgin with any other drug is prohibited.', 'G.S.R. 405(E)', '1996-06-03')
        : add(Ruling.conditions, 'Analgin', 'Allowed again in 2014 under conditions that are not recorded here.',
            'G.S.R. 86(E)', '2014-02-13');
  }
  if (hasAny(const ['flupentixol']) && has('melitracen') && p.ingredients.length == 2) {
    add(Ruling.verify, 'Flupentixol + Melitracen', 'Prohibited in 2013. Later orders on it are not recorded here.',
        'G.S.R. 377(E)', '2013-06-18');
  }
  if (has('letrozole')) {
    add(
        Ruling.verify,
        'Letrozole for induction of ovulation in anovulatory infertility',
        "Prohibited for this use in CDSCO's list of November 2021. Other uses are not affected.",
        'G.S.R. 752(E)',
        '2011-10-12');
  }
  if (has('buclizine')) {
    add(Ruling.conditions, 'Buclizine', 'Not to be used as an appetite stimulant.', 'S.O. 6161(E)', '2018-12-13');
  }

  if (has('nimesulide')) {
    if (age == null || age < 12) {
      add(age == null ? Ruling.conditions : Ruling.notForPatient, 'Nimesulide formulations for human use in children',
          'Nimesulide is prohibited in children below 12 years.', 'G.S.R. 82(E)', '2011-02-10');
    }
    final mg = p.amounts['nimesulide']?.firstOrNull;
    if (p.oral && !p.slow && (mg == null || mg > 100)) {
      final sure = mg != null && (p.says('immediate') || p.form == 'dispersible' || p.form == 'liquid');
      add(
          sure ? Ruling.prohibited : Ruling.verify,
          'All oral formulations containing Nimesulide above 100 mg in immediate release dosage form',
          'Products by mouth above 100 mg in immediate release form are prohibited.'
              '${sure ? '' : mg == null ? ' The name does not give the strength.' : ' The name does not say whether this is slow release.'}',
          'S.O. 6091(E)',
          '2025-12-29');
    }
  }
  if (has('chlorpheniramine') && has('phenylephrine') && (age == null || age < 4)) {
    add(
        age == null ? Ruling.conditions : Ruling.notForPatient,
        'All formulations of fixed dose combinations containing Chlorpheniramine Maleate and Phenylephrine Hydrochloride',
        'It shall not be used in children below four years of age.',
        'S.O. 4595(E)',
        '2026-08-18');
  }

  // Combinations allowed only as the notification describes.
  bool mg(String x, List<double> ok) => p.amounts[x]?.length == 1 && ok.contains(p.amounts[x]!.single);
  void allowed(List<String> all, String text, String no, String date, {required bool fits, bool adults = false}) {
    if (p.ingredients.length != all.length || !all.every(has)) return;
    final product = all.map((x) => x[0].toUpperCase() + x.substring(1)).join(' + ');
    if (adults && age != null && age < 18) {
      add(Ruling.notForPatient, product, 'It is allowed in adults only.', no, date);
    } else {
      add(fits ? Ruling.conditions : Ruling.verify, product,
          fits ? text : 'The name does not show that it meets the conditions. $text', no, date);
    }
  }

  allowed(
      ['paracetamol', 'prochlorperazine'],
      'Only as paracetamol 500 or 650 mg with prochlorperazine 5 mg, for acute migraine with nausea or vomiting, in adults.',
      'S.O. 4710(E)',
      '2018-09-07',
      fits: mg('paracetamol', [500, 650]) && mg('prochlorperazine', [5]),
      adults: true);
  allowed(
      ['glimepiride', 'pioglitazone', 'metformin'],
      'Only as glimepiride 1 or 2 mg, pioglitazone 15 mg and metformin 500 mg tablets, for type 2 diabetes when diet, '
          'exercise and treatment with one or two medicines are not enough.',
      'S.O. 4711(E)',
      '2018-09-07',
      fits: mg('glimepiride', [1, 2]) && mg('pioglitazone', [15]) && mg('metformin', [500]));
  allowed(
      ['glibenclamide', 'metformin', 'pioglitazone'],
      'Only as glibenclamide 5 mg, slow-release metformin 500 mg and pioglitazone 15 mg, for type 2 diabetes when diet, '
          'exercise and treatment with one or two medicines are not enough.',
      'S.O. 4712(E)',
      '2018-09-07',
      fits: mg('glibenclamide', [5]) && mg('pioglitazone', [15]) && mg('metformin', [500]) && p.slow);
  for (final (other, strengths, no) in const [
    ('esomeprazole', [375.0], 'S.O. 3266(E)'),
    ('pantoprazole', [250.0, 500.0], 'S.O. 3267(E)'),
  ]) {
    allowed(['naproxen', other],
        'Only with enteric-coated naproxen, for arthritis in adults at risk of a stomach ulcer from painkillers.', no, '2024-08-12',
        fits: mg('naproxen', strengths) && mg(other, const [20]), adults: true);
  }
  if (p.ingredients.length == 2 && mg('amoxicillin', [250]) && mg('clavulan', [62.5]) && p.form != 'liquid') {
    add(Ruling.verify, 'Amoxicillin 250 mg + Potassium Clavulanate Diluted 62.5 mg', 'This strength is allowed as a suspension only.',
        'S.O. 4709(E)', '2018-09-07');
  }
  // A rule about a whole class depends on what counts as a member, so it asks for a check.
  if (several && p.oral && p.ingredients.any(_steroid.hasMatch)) {
    add(
        Ruling.verify,
        'Fixed dose combinations of Corticosteroids with any other drug for internal use',
        'Such combinations are prohibited, apart from inhalers and one combination of deflazacort with tamsulosin.',
        'G.S.R. 255(E)',
        '2021-04-07');
  }

  // Several notifications can name the same product: the most serious comes first, then the newest.
  return found..sort((a, b) => a.ruling != b.ruling ? a.ruling.index - b.ruling.index : b.date.compareTo(a.date));
}

RegAlert? regAlert(Medicine m, {int? age}) => regAlerts(m, age: age).firstOrNull;
