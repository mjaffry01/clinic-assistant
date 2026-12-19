import 'dart:math';

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${Random().nextInt(1 << 20).toRadixString(36)}';

List<String> _strings(Object? v) => [for (final x in (v as List? ?? [])) x as String];

const noneKnown = 'None known';
const otherAllergyLabel = 'Other';

/// Answers to "any allergy?" besides a list of them. Empty means nobody has asked yet.
const allergyRecorded = 'Recorded', allergyUnsure = 'Could not find out';

const allergyKinds = ['Medicine', 'Ingredient', 'Food', 'Material or antiseptic', 'Surroundings or insects'];
const sideEffectOnly = 'Side effect only';
const reactionTypes = [
  'Immediate reaction', 'Delayed rash', 'Severe skin reaction', 'Skin contact reaction', sideEffectOnly, 'Not known',
];
const saidByPatient = 'Patient says so', allergyConfirmed = 'Confirmed by a doctor', allergyRuledOut = 'Ruled out';

/// One allergy or bad reaction: what caused it, what happened and how sure we are.
class Allergy {
  String kind;

  /// The exact medicine or substance, or the patient's own words.
  String substance;

  /// A medicine group in rules.dart, when a group was recorded.
  String group;

  /// Whether the whole medicine group is avoided, or only [substance].
  bool wholeGroup;
  String reaction, details, when, soon, route, certainty, checkedBy, tolerated;
  List<String> symptoms;
  DateTime? checkedOn;

  Allergy({
    this.kind = 'Medicine',
    this.substance = '',
    this.group = '',
    this.wholeGroup = true,
    this.reaction = '',
    List<String>? symptoms,
    this.details = '',
    this.when = '',
    this.soon = '',
    this.route = '',
    this.certainty = '',
    this.checkedBy = '',
    this.checkedOn,
    this.tolerated = '',
  }) : symptoms = symptoms ?? [];

  bool get active => certainty != allergyRuledOut;
  String get name => substance.trim().isEmpty ? group : substance.trim();

  /// Such as: Amoxicillin (Immediate reaction, Patient says so)
  String get label {
    final more = [reaction, certainty].where((x) => x.isNotEmpty).join(', ');
    return more.isEmpty ? name : '$name ($more)';
  }

  Allergy copy() => Allergy.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'kind': kind,
        'substance': substance,
        'group': group,
        'wholeGroup': wholeGroup,
        'reaction': reaction,
        'symptoms': symptoms,
        'details': details,
        'when': when,
        'soon': soon,
        'route': route,
        'certainty': certainty,
        'checkedBy': checkedBy,
        'checkedOn': checkedOn?.toIso8601String(),
        'tolerated': tolerated,
      };
  factory Allergy.fromJson(Map<String, dynamic> j) => Allergy(
        kind: j['kind'] ?? 'Medicine',
        substance: j['substance'] ?? '',
        group: j['group'] ?? '',
        wholeGroup: j['wholeGroup'] ?? true,
        reaction: j['reaction'] ?? '',
        symptoms: _strings(j['symptoms']),
        details: j['details'] ?? '',
        when: j['when'] ?? '',
        soon: j['soon'] ?? '',
        route: j['route'] ?? '',
        certainty: j['certainty'] ?? '',
        checkedBy: j['checkedBy'] ?? '',
        checkedOn: j['checkedOn'] == null ? null : DateTime.parse(j['checkedOn']),
        tolerated: j['tolerated'] ?? '',
      );
}

class DoctorProfile {
  String name, qualifications, registration, clinic, address, phone, timings;
  DoctorProfile({
    this.name = '',
    this.qualifications = '',
    this.registration = '',
    this.clinic = '',
    this.address = '',
    this.phone = '',
    this.timings = '',
  });

  /// What an NMC-format prescription cannot go out without.
  List<String> get missing => [
        if (name.trim().isEmpty) "doctor's name",
        if (qualifications.trim().isEmpty) 'qualifications',
        if (registration.trim().isEmpty) 'registration number',
      ];

  Map<String, dynamic> toJson() => {
        'name': name,
        'qualifications': qualifications,
        'registration': registration,
        'clinic': clinic,
        'address': address,
        'phone': phone,
        'timings': timings,
      };
  factory DoctorProfile.fromJson(Map<String, dynamic> j) => DoctorProfile(
        name: j['name'] ?? '',
        qualifications: j['qualifications'] ?? '',
        registration: j['registration'] ?? '',
        clinic: j['clinic'] ?? '',
        address: j['address'] ?? '',
        phone: j['phone'] ?? '',
        timings: j['timings'] ?? '',
      );
}

String dobText(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}${d.month.toString().padLeft(2, '0')}${d.year}';

/// Reads DDMMYYYY. Null if it is not a real day, is in the future or is over 120 years ago.
DateTime? readDob(String s) {
  if (!RegExp(r'^\d{8}$').hasMatch(s)) return null;
  final d = DateTime(int.parse(s.substring(4)), int.parse(s.substring(2, 4)), int.parse(s.substring(0, 2)));
  final now = DateTime.now();
  return dobText(d) == s && !d.isAfter(now) && now.year - d.year <= 120 ? d : null;
}

class Patient {
  final String id;
  String name, phone, sex, guardian, language, regularMedicines, food;

  /// A short summary the doctor has checked and saved, and when.
  String summary;
  DateTime? summaryOn;
  int age;
  DateTime ageOn;
  DateTime? consentOn;

  /// Opens the prescriptions sent to this patient. Older records may not have it.
  DateTime? dob;
  List<String> illnesses;
  List<Allergy> allergyList;

  /// '' if nobody has asked, [noneKnown], [allergyRecorded] or [allergyUnsure].
  String allergyStatus;

  /// [allergies] and [otherAllergy] are the short form that older records use: group names,
  /// "None known" and "Other". They become entries in [allergyList].
  Patient({
    required this.id,
    required this.name,
    required this.phone,
    required this.age,
    required this.ageOn,
    required this.sex,
    this.guardian = '',
    this.language = 'Hindi',
    List<String> allergies = const [],
    String otherAllergy = '',
    List<Allergy>? allergyList,
    String? allergyStatus,
    this.illnesses = const [],
    this.regularMedicines = '',
    this.food = '',
    this.summary = '',
    this.summaryOn,
    this.consentOn,
    this.dob,
  })  : allergyList = allergyList ??
            [
              for (final a in allergies)
                if (a == otherAllergyLabel) Allergy(substance: otherAllergy.trim()) else if (a != noneKnown) Allergy(group: a),
            ],
        allergyStatus = allergyStatus ??
            (allergies.any((a) => a != noneKnown) ? allergyRecorded : allergies.isEmpty ? '' : noneKnown);

  /// From here on the age is counted from the birthday.
  void setDob(DateTime d) {
    dob = ageOn = d;
    age = 0;
  }

  /// DDMMYYYY, the password of the PDFs.
  String get dobDigits => dob == null ? '' : dobText(dob!);

  int ageAt(DateTime day) {
    var years = day.year - ageOn.year;
    if (day.month < ageOn.month || (day.month == ageOn.month && day.day < ageOn.day)) years--;
    return age + max(0, years);
  }

  bool isChildAt(DateTime day) => ageAt(day) < 18;
  Iterable<Allergy> get activeAllergies => allergyList.where((a) => a.active);
  bool get hasAllergy => activeAllergies.isNotEmpty;

  String get allergyText => [
        for (final a in activeAllergies) a.name,
      ].join(', ');

  /// For the record and the prescription, where "nothing recorded" must not read as "no allergy".
  String get allergyLine => hasAllergy
      ? allergyText
      : switch (allergyStatus) { '' => 'not recorded', allergyUnsure => 'could not be confirmed', _ => noneKnown };

  String aboutAt(DateTime day) => '${ageAt(day)} years, ${sex.toLowerCase()}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'age': age,
        'ageOn': ageOn.toIso8601String(),
        'sex': sex,
        'guardian': guardian,
        'language': language,
        'allergyStatus': allergyStatus,
        'allergyList': [for (final a in allergyList) a.toJson()],
        'illnesses': illnesses,
        'regularMedicines': regularMedicines,
        'food': food,
        'summary': summary,
        'summaryOn': summaryOn?.toIso8601String(),
        'consentOn': consentOn?.toIso8601String(),
        'dob': dob?.toIso8601String(),
      };
  factory Patient.fromJson(Map<String, dynamic> j) => Patient(
        id: j['id'],
        name: j['name'],
        phone: j['phone'],
        age: j['age'],
        ageOn: DateTime.parse(j['ageOn']),
        sex: j['sex'],
        guardian: j['guardian'] ?? '',
        language: j['language'] ?? 'Hindi',
        allergies: _strings(j['allergies']),
        otherAllergy: j['otherAllergy'] ?? '',
        allergyStatus: j['allergyStatus'],
        allergyList: j['allergyList'] == null
            ? null
            : [for (final a in j['allergyList'] as List) Allergy.fromJson(Map<String, dynamic>.from(a))],
        illnesses: _strings(j['illnesses']),
        regularMedicines: j['regularMedicines'] ?? '',
        food: j['food'] ?? '',
        summary: j['summary'] ?? '',
        summaryOn: j['summaryOn'] == null ? null : DateTime.parse(j['summaryOn']),
        consentOn: j['consentOn'] == null ? null : DateTime.parse(j['consentOn']),
        dob: j['dob'] == null ? null : DateTime.parse(j['dob']),
      );
}

class Medicine {
  final String id;

  /// Salt with strength, such as "Paracetamol 650 mg". Printed in capitals.
  String salt;
  List<String> brands;

  /// tablet, capsule or other.
  String form;
  List<String> doses;
  List<int> days;

  /// '', 'before food', 'after food' or 'on an empty stomach'.
  String food;

  /// One of the allergy groups in rules.dart, '' for none of them, null if not set.
  String? allergyGroup;
  String sosEn, sosHi;

  /// A fixed instruction, used instead of a dose pattern.
  String fixedEn, fixedHi;

  Medicine({
    required this.id,
    required this.salt,
    this.brands = const [],
    this.form = 'tablet',
    this.doses = const [],
    this.days = const [3, 5, 7],
    this.food = '',
    this.allergyGroup,
    this.sosEn = '',
    this.sosHi = '',
    this.fixedEn = '',
    this.fixedHi = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'salt': salt,
        'brands': brands,
        'form': form,
        'doses': doses,
        'days': days,
        'food': food,
        'allergyGroup': allergyGroup,
        'sosEn': sosEn,
        'sosHi': sosHi,
        'fixedEn': fixedEn,
        'fixedHi': fixedHi,
      };
  factory Medicine.fromJson(Map<String, dynamic> j) => Medicine(
        id: j['id'],
        salt: j['salt'],
        brands: _strings(j['brands']),
        form: j['form'] ?? 'tablet',
        doses: _strings(j['doses']),
        days: [for (final d in (j['days'] as List? ?? [3, 5, 7])) d as int],
        food: j['food'] ?? '',
        allergyGroup: j['allergyGroup'],
        sosEn: j['sosEn'] ?? '',
        sosHi: j['sosHi'] ?? '',
        fixedEn: j['fixedEn'] ?? '',
        fixedHi: j['fixedHi'] ?? '',
      );
}

/// One prescribed medicine. It keeps its own copy of the medicine, so a later
/// change to the medicine list never alters an old prescription.
class RxItem {
  final Medicine medicine;

  /// Empty means generic.
  String brand;
  String dose;
  int days;

  /// When true, the doctor's own words replace the dose text.
  bool own;
  String ownEn, ownHi;

  /// What this patient takes it for, printed under the medicine.
  String reason;

  /// Why the doctor prescribes it although the app stopped it, and the stop this answers. A new stop needs a new reason.
  String overrideWhy, overrideFor;

  RxItem({
    required this.medicine,
    this.brand = '',
    this.dose = '',
    this.days = 0,
    this.own = false,
    this.ownEn = '',
    this.ownHi = '',
    this.reason = '',
    this.overrideWhy = '',
    this.overrideFor = '',
  });

  RxItem copy() => RxItem.fromJson(toJson());

  /// For another visit: the reason and any override belong to this one.
  RxItem fresh() => copy()
    ..reason = ''
    ..overrideWhy = ''
    ..overrideFor = '';

  Map<String, dynamic> toJson() => {
        'medicine': medicine.toJson(),
        'brand': brand,
        'dose': dose,
        'days': days,
        'own': own,
        'ownEn': ownEn,
        'ownHi': ownHi,
        'reason': reason,
        'overrideWhy': overrideWhy,
        'overrideFor': overrideFor,
      };
  factory RxItem.fromJson(Map<String, dynamic> j) => RxItem(
        medicine: Medicine.fromJson(Map<String, dynamic>.from(j['medicine'])),
        brand: j['brand'] ?? '',
        dose: j['dose'] ?? '',
        days: j['days'] ?? 0,
        own: j['own'] ?? false,
        ownEn: j['ownEn'] ?? '',
        ownHi: j['ownHi'] ?? '',
        reason: j['reason'] ?? '',
        overrideWhy: j['overrideWhy'] ?? '',
        overrideFor: j['overrideFor'] ?? '',
      );
}

List<RxItem> _items(Object? v) =>
    [for (final x in (v as List? ?? [])) RxItem.fromJson(Map<String, dynamic>.from(x))];

/// Diet and exercise wording that a template changed: "diet:Fever" to its English and Hindi.
typedef Wording = Map<String, List<String>>;
Wording _wording(Object? v) => {for (final e in (v as Map? ?? {}).entries) e.key as String: _strings(e.value)};

enum VisitStatus { waiting, inRoom, done }

class Visit {
  final String id, patientId;
  final DateTime date;
  VisitStatus status;
  List<String> complaints, exam, tests, diets, moves;

  /// [vitalsKept] holds readings the doctor confirmed after a warning.
  Map<String, String> vitals, vitalsKept;

  /// Prescription warnings the doctor chose to keep, by their id in rx_checks.dart.
  List<String> checksKept;
  Wording texts;

  /// The assistant's questions and what the doctor found, and each test's result in the doctor's words.
  /// A result can be for a test ordered at an earlier visit. An empty one is still awaited.
  Map<String, String> answers, results;

  /// For the paper: what was found and discussed, what is suspected but not proved, and what to check next time.
  String summary, suspected, followNote;
  List<String> followChecks;

  /// The prescription as it was each time it was printed, sent or finished, oldest first.
  List<Map<String, dynamic>> copies;

  /// The report that proves the diagnosis, and the diagnosis it was written for. A changed diagnosis is clinical again.
  String proof, provedFor;

  /// How long each complaint has lasted, if it was entered.
  Map<String, String> complaintTimes;
  String note, examNote, diagnosis, dietNote, moveNote, advice;
  int followDays;
  List<RxItem> rx;

  Visit({
    required this.id,
    required this.patientId,
    required this.date,
    this.status = VisitStatus.waiting,
    List<String>? complaints,
    List<String>? exam,
    List<String>? tests,
    List<String>? diets,
    List<String>? moves,
    Map<String, String>? vitals,
    Map<String, String>? vitalsKept,
    Map<String, String>? complaintTimes,
    Map<String, String>? answers,
    Map<String, String>? results,
    List<String>? followChecks,
    List<Map<String, dynamic>>? copies,
    this.summary = '',
    this.suspected = '',
    this.followNote = '',
    this.proof = '',
    this.provedFor = '',
    List<String>? checksKept,
    Wording? texts,
    this.note = '',
    this.examNote = '',
    this.diagnosis = '',
    this.dietNote = '',
    this.moveNote = '',
    this.advice = '',
    this.followDays = 0,
    List<RxItem>? rx,
  })  : complaints = complaints ?? [],
        exam = exam ?? [],
        tests = tests ?? [],
        diets = diets ?? [],
        moves = moves ?? [],
        vitals = vitals ?? {},
        vitalsKept = vitalsKept ?? {},
        complaintTimes = complaintTimes ?? {},
        answers = answers ?? {},
        results = results ?? {},
        followChecks = followChecks ?? [],
        copies = copies ?? [],
        checksKept = checksKept ?? [],
        texts = texts ?? {},
        rx = rx ?? [];

  static Map<String, String> _filled(Map<String, String> m) => {
        for (final e in m.entries)
          if (e.value.trim().isNotEmpty) e.key: e.value.trim(),
      };
  /// What to check at the follow-up, in one line.
  String get checkText => [...followChecks, followNote.trim()].where((x) => x.isNotEmpty).join('; ');

  /// Whether the doctor chose "proved by a report" for the diagnosis as it is now.
  bool get proved => diagnosis.trim().isNotEmpty && provedFor == diagnosis;
  Map<String, String> get answered => _filled(answers);
  Map<String, String> get reported => _filled(results);

  String vital(String label) => (vitals[label] ?? '').trim();

  void toggleComplaint(String x) {
    complaintTimes.remove(x);
    if (!complaints.remove(x)) complaints.add(x);
  }

  void setComplaintTime(String x, String time) =>
      time.trim().isEmpty ? complaintTimes.remove(x) : complaintTimes[x] = time;

  /// Such as: Fever (3 days), Cough
  String get complaintText => [
        for (final x in complaints) complaintTimes[x] == null ? x : '$x (${complaintTimes[x]!.trim()})',
      ].join(', ');

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'date': date.toIso8601String(),
        'status': status.name,
        'complaints': complaints,
        'exam': exam,
        'tests': tests,
        'diets': diets,
        'moves': moves,
        'vitals': vitals,
        'vitalsKept': vitalsKept,
        'complaintTimes': complaintTimes,
        'answers': answers,
        'results': results,
        'summary': summary,
        'suspected': suspected,
        'followNote': followNote,
        'copies': copies,
        'followChecks': followChecks,
        'proof': proof,
        'provedFor': provedFor,
        'checksKept': checksKept,
        'texts': texts,
        'note': note,
        'examNote': examNote,
        'diagnosis': diagnosis,
        'dietNote': dietNote,
        'moveNote': moveNote,
        'advice': advice,
        'followDays': followDays,
        'rx': [for (final r in rx) r.toJson()],
      };
  factory Visit.fromJson(Map<String, dynamic> j) => Visit(
        id: j['id'],
        patientId: j['patientId'],
        date: DateTime.parse(j['date']),
        status: VisitStatus.values.byName(j['status']),
        complaints: _strings(j['complaints']),
        exam: _strings(j['exam']),
        tests: _strings(j['tests']),
        diets: _strings(j['diets']),
        moves: _strings(j['moves']),
        vitals: Map<String, String>.from(j['vitals'] ?? {}),
        vitalsKept: Map<String, String>.from(j['vitalsKept'] ?? {}),
        complaintTimes: Map<String, String>.from(j['complaintTimes'] ?? {}),
        answers: Map<String, String>.from(j['answers'] ?? {}),
        results: Map<String, String>.from(j['results'] ?? {}),
        summary: j['summary'] ?? '',
        suspected: j['suspected'] ?? '',
        followNote: j['followNote'] ?? '',
        copies: [for (final c in j['copies'] as List? ?? []) Map<String, dynamic>.from(c)],
        followChecks: _strings(j['followChecks']),
        proof: j['proof'] ?? '',
        provedFor: j['provedFor'] ?? '',
        checksKept: _strings(j['checksKept']),
        texts: _wording(j['texts']),
        note: j['note'] ?? '',
        examNote: j['examNote'] ?? '',
        diagnosis: j['diagnosis'] ?? '',
        dietNote: j['dietNote'] ?? '',
        moveNote: j['moveNote'] ?? '',
        advice: j['advice'] ?? '',
        followDays: j['followDays'] ?? 0,
        rx: _items(j['rx']),
      );
}

class Template {
  final String id;
  String name, advice, dietNote, moveNote;
  List<RxItem> rx;
  List<String> tests, diets, moves;
  Wording texts;
  Template({
    required this.id,
    required this.name,
    this.advice = '',
    this.dietNote = '',
    this.moveNote = '',
    this.texts = const {},
    this.rx = const [],
    this.tests = const [],
    this.diets = const [],
    this.moves = const [],
  });
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'advice': advice,
        'dietNote': dietNote,
        'moveNote': moveNote,
        'texts': texts,
        'rx': [for (final r in rx) r.toJson()],
        'tests': tests,
        'diets': diets,
        'moves': moves,
      };
  factory Template.fromJson(Map<String, dynamic> j) => Template(
        id: j['id'],
        name: j['name'],
        advice: j['advice'] ?? '',
        dietNote: j['dietNote'] ?? '',
        moveNote: j['moveNote'] ?? '',
        texts: _wording(j['texts']),
        rx: _items(j['rx']),
        tests: _strings(j['tests']),
        diets: _strings(j['diets']),
        moves: _strings(j['moves']),
      );
}
