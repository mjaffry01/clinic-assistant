import 'models.dart';
import 'rules.dart';
import 'seed.dart';

// The assistant only drafts. Everything it returns is shown to the doctor, who
// takes it one tap at a time. What it may be sent is decided here, in one place.

enum AssistantTask { diagnosis, prescription, paper, ask, notes, summary }

/// Answers one request with JSON. The real one will call the clinic's backend,
/// which holds the Claude API key; the app itself must never hold the key.
abstract class Assistant {
  /// True while replies are made up.
  bool get practice;
  Future<Map<String, dynamic>> ask(AssistantTask task, Map<String, dynamic> input);
}

// What is sent

final _phone = RegExp(r'(\+?91[\s-]?)?\b[6-9]\d{4}[\s-]?\d{5}\b|\d{9,}|\b\d{4}[\s-]\d{4}[\s-]\d{4}\b');
final _email = RegExp(r'\S+@\S+');

/// Takes the patient's and guardian's names, phone numbers, long numbers and emails out of typed text.
/// It cannot know a name spelled another way, so the doctor can also see exactly what is sent.
String withoutIdentity(String text, Patient p) {
  var out = text.replaceAll(_email, '[removed]').replaceAll(_phone, '[removed]');
  final names = '${p.name} ${p.guardian}'.split(RegExp(r'[^\p{L}\p{M}]+', unicode: true)).where((w) => w.length > 1);
  for (final w in names) {
    out = out.replaceAll(
        RegExp('(?<![\\p{L}\\p{M}])${RegExp.escape(w)}(?![\\p{L}\\p{M}])', unicode: true, caseSensitive: false),
        '[removed]');
  }
  return out;
}

/// An allergy without who checked it, because that is a person's name.
Map<String, dynamic> _allergy(Allergy a, Patient p) => {
      'cause': withoutIdentity(a.name, p),
      'kind': a.kind,
      'avoidGroup': ?avoidedGroup(a),
      for (final (key, value) in [
        ('reaction', a.reaction),
        ('symptoms', a.symptoms.join(', ')),
        ('details', a.details),
        ('when', a.when),
        ('soonAfterDose', a.soon),
        ('route', a.route),
        ('certainty', a.certainty),
        ('takenSafelySince', a.tolerated),
      ])
        if (value.trim().isNotEmpty) key: withoutIdentity(value.trim(), p),
    };

Map<String, dynamic> _person(Patient p, DateTime day) => {
      'age': p.ageAt(day),
      'sex': p.sex,
      'allergies': p.hasAllergy ? [for (final a in p.activeAllergies) _allergy(a, p)] : p.allergyLine,
      'longTermIllness': p.illnesses,
      'regularMedicines': withoutIdentity(p.regularMedicines, p),
    };

List<Map<String, dynamic>> _past(Patient p, Iterable<Visit> past, DateTime day) => [
      for (final v in past.take(5))
        {
          'daysAgo': day.difference(v.date).inDays,
          'complaints': withoutIdentity([v.complaintText, v.note].where((x) => x.trim().isNotEmpty).join('. '), p),
          'diagnosis': withoutIdentity(v.diagnosis, p),
          if (v.proved) 'provedBy': withoutIdentity(v.proof, p),
          if (v.suspected.trim().isNotEmpty) 'suspected': withoutIdentity(v.suspected, p),
          if (v.followChecks.isNotEmpty) 'toCheckAtNextVisit': withoutIdentity(v.followChecks.join(', '), p),
          'medicines': [for (final r in v.rx) r.medicine.salt],
          'vitals': _vitals(v),
          if (v.tests.isNotEmpty) 'testsOrdered': v.tests,
          if (v.answered.isNotEmpty) 'answers': _pairs(v.answered, 'question', 'answer', p),
          if (v.reported.isNotEmpty) 'testResults': _pairs(v.reported, 'test', 'result', p),
        },
    ];

List<Map<String, String>> _pairs(Map<String, String> m, String key, String value, Patient p) => [
      for (final e in m.entries) {key: withoutIdentity(e.key, p), value: withoutIdentity(e.value, p)},
    ];

/// Tests whose results can be entered: ordered now or at the last visit, or already begun.
List<String> testsToReport(Visit v, Iterable<Visit> past) => {
      if (past.firstOrNull case final last?) ...last.tests.where((t) => !last.reported.containsKey(t)),
      ...v.tests,
      ...v.results.keys,
    }.toList();

Map<String, String> _vitals(Visit v) => {
      for (final x in vitalLabels)
        if (v.vital(x).isNotEmpty) x: v.vital(x),
    };

/// The visit as the assistant sees it: no name, phone, guardian, address or record number.
Map<String, dynamic> visitInput(Visit v, Patient p, Iterable<Visit> past, {Iterable<Medicine> medicines = const []}) => {
      ..._person(p, v.date),
      'month': v.date.month,
      'complaints': [
        for (final x in v.complaints)
          {'name': withoutIdentity(x, p), 'duration': withoutIdentity(v.complaintTimes[x] ?? '', p)},
      ],
      'notes': withoutIdentity(v.note.trim(), p),
      'vitals': _vitals(v),
      'examination': withoutIdentity([...v.exam, v.examNote.trim()].where((x) => x.isNotEmpty).join(', '), p),
      'answers': _pairs(v.answered, 'question', 'answer', p),
      'testResults': _pairs(v.reported, 'test', 'result', p),
      'testsWaiting': [for (final t in testsToReport(v, past)) if (!v.reported.containsKey(t)) withoutIdentity(t, p)],
      'pastVisits': _past(p, past, v.date),
      // What the app can take from a reply, so suggestions match the doctor's own lists.
      'appLists': {
        'medicines': [
          for (final m in medicines)
            m.doses.isEmpty
                ? m.salt
                : '${m.salt} | doses ${m.doses.join(', ')}${m.days.isEmpty ? '' : ' | days ${m.days.join(', ')}'}',
        ],
        'tests': {for (final g in testGroups.values) ...g}.toList(),
        'diets': dietText.keys.toList(),
        'moves': moveText.keys.toList(),
      },
    };

/// For choosing medicines: the visit, the doctor's own diagnosis and what is already prescribed.
Map<String, dynamic> prescriptionInput(Visit v, Patient p, Iterable<Visit> past, {Iterable<Medicine> medicines = const []}) => {
      ...visitInput(v, p, past, medicines: medicines),
      'diagnosis': withoutIdentity(v.diagnosis.trim(), p),
      'prescribed': [for (final r in v.rx) withoutIdentity('${r.medicine.salt}: ${doseText(r).en}', p)],
    };

/// For the words on the paper: as above, with what the doctor already suspects.
Map<String, dynamic> paperInput(Visit v, Patient p, Iterable<Visit> past) =>
    {...prescriptionInput(v, p, past), 'suspected': withoutIdentity(v.suspected.trim(), p)}..remove('appLists');

/// A question about one part of the paper, with the visit behind it.
Map<String, dynamic> partInput(Visit v, Patient p, Iterable<Visit> past,
        {required String part, required Map<String, String> text, required String question}) =>
    {
      ...paperInput(v, p, past),
      'part': part,
      'partText': {for (final e in text.entries) e.key: withoutIdentity(e.value, p)},
      'question': withoutIdentity(question.trim(), p),
    };

Map<String, dynamic> notesInput(String notes, Patient p) => {
      'notes': withoutIdentity(notes.trim(), p),
      'appLists': {
        'complaints': [...complaintList, ...moreComplaints],
        'examination': examList,
      },
    };

Map<String, dynamic> summaryInput(Patient p, Iterable<Visit> past, DateTime now) =>
    {..._person(p, now), 'pastVisits': _past(p, past, now)};

// What comes back

class SaltIdea {
  final String salt, dose, why, benefit, tradeOff, usualDose;
  final int days;

  /// What it treats, in a few words.
  final String use;
  const SaltIdea(this.salt, this.dose, this.days, this.why, {this.use = '', this.benefit = '', this.tradeOff = '', this.usualDose = ''});
}

typedef Question = ({String kind, String question, List<String> options, String separates});
typedef Diagnosis = ({String name, String rank, String certainty, String supports, String against});
typedef TestIdea = ({String name, bool deeper, String confirms, String meaning});

/// The way to a diagnosis: what to ask, what it may be, and what would prove it. Medicines come later, in [RxIdeas].
/// Reading fails with an exception when the reply has the wrong shape.
class Suggestions {
  final List<String> redFlags;
  final String next, basis;
  final List<Question> ask;
  final List<Diagnosis> diagnoses;
  final List<({String name, String why})> ruledOut;
  final List<TestIdea> tests;

  Suggestions.fromJson(Map<String, dynamic> j)
      : redFlags = List<String>.from(j['redFlags']),
        next = j['next'] as String,
        basis = j['basis'] as String,
        ask = [
          for (final q in j['ask'] as List)
            (
              kind: q['kind'] as String,
              question: q['question'] as String,
              options: List<String>.from(q['options']),
              separates: q['separates'] as String
            ),
        ],
        diagnoses = [
          for (final d in j['diagnoses'] as List)
            (
              name: d['name'] as String,
              rank: d['rank'] as String,
              certainty: d['certainty'] as String,
              supports: d['supports'] as String,
              against: d['against'] as String
            ),
        ],
        ruledOut = [for (final d in j['ruledOut'] as List) (name: d['name'] as String, why: d['why'] as String)],
        tests = [
          for (final t in j['tests'] as List)
            (
              name: t['name'] as String,
              deeper: t['step'] == 'Deeper',
              confirms: t['confirms'] as String,
              meaning: t['meaning'] as String
            ),
        ];
}

/// Medicines to consider for the visit, and what to keep away from.
class RxIdeas {
  final List<SaltIdea> salts;
  final List<({String name, String why})> avoid;
  final List<String> cautions, ask, diets, moves;
  final String basis;

  RxIdeas.fromJson(Map<String, dynamic> j)
      : salts = [
          for (final s in j['salts'] as List)
            SaltIdea(s['salt'] as String, s['dose'] as String, s['days'] as int, '${s['for']}. ${s['why']}',
                use: s['for'] as String, benefit: s['benefit'] ?? '', tradeOff: s['tradeOff'] ?? '', usualDose: s['usualDose'] ?? ''),
        ],
        avoid = [for (final x in j['avoid'] as List) (name: x['name'] as String, why: x['why'] as String)],
        cautions = List<String>.from(j['cautions']),
        // Only ready-made advice the doctor has in the app; the assistant cannot write its own.
        diets = [for (final x in j['diets'] as List) if (dietText.containsKey(x)) x as String],
        moves = [for (final x in j['moves'] as List) if (moveText.containsKey(x)) x as String],
        ask = List<String>.from(j['ask']),
        basis = j['basis'] as String;
}

/// Words for the printed prescription, and what on it the visit does not support.
class PaperDraft {
  final String summary, suspected, proof;
  final Map<String, String> reasons;
  final int followDays;
  final List<String> checks, gaps;

  PaperDraft.fromJson(Map<String, dynamic> j)
      : summary = (j['summary'] as String).trim(),
        suspected = (j['suspected'] as String).trim(),
        proof = (j['provedBy'] as String).trim(),
        reasons = {for (final x in j['reasons'] as List) x['salt'] as String: (x['for'] as String).trim()},
        followDays = (j['followDays'] as int).clamp(0, 365),
        checks = List<String>.from(j['checks']),
        gaps = List<String>.from(j['gaps']);
}

/// Claude's answer about one part of the paper, and the words it would use instead.
class PartAnswer {
  final String answer;
  final Map<String, String> changes;
  PartAnswer.fromJson(Map<String, dynamic> j)
      : answer = (j['answer'] as String).trim(),
        changes = {for (final x in j['changes'] as List) x['field'] as String: (x['text'] as String).trim()};
}

/// Visit fields found in the doctor's notes.
class NoteDraft {
  final List<({String name, String duration})> complaints;
  final Map<String, String> vitals;
  final List<String> exam;

  NoteDraft.fromJson(Map<String, dynamic> j)
      : complaints = [
          for (final c in j['complaints'] as List) (name: c['name'] as String, duration: c['duration'] as String),
        ],
        vitals = {
          for (final e in (j['vitals'] as Map).entries)
            if (vitalLabels.contains(e.key)) e.key as String: e.value as String,
        },
        exam = [for (final x in j['examination'] as List) if (examList.contains(x)) x as String];
}

/// The doctor's own medicine with exactly this salt and strength, and others with the same salt.
({Medicine? exact, List<Medicine> other}) findSalt(String salt, Iterable<Medicine> list) {
  String tidy(String x) => x.toLowerCase().replaceAll(RegExp(r'[\s,]+'), '');
  String name(String x) => x.toLowerCase().split(RegExp(r'\d')).first.trim();
  return (
    exact: list.where((m) => tidy(m.salt) == tidy(salt)).firstOrNull,
    other: [for (final m in list) if (name(m.salt) == name(salt) && tidy(m.salt) != tidy(salt)) m],
  );
}

/// A prescription line from a suggestion. A dose or length the doctor does not use for this
/// medicine is left empty, and printing stays blocked until the doctor chooses.
RxItem ideaItem(SaltIdea s, Medicine? mine) {
  if (mine == null) return startItem(Medicine(id: newId(), salt: s.salt, doses: [], days: []))..reason = s.use;
  final r = startItem(mine)..reason = s.use;
  if (mine.fixedEn.isEmpty && mine.doses.isNotEmpty) {
    r
      ..dose = mine.doses.contains(s.dose) ? s.dose : ''
      ..days = mine.days.contains(s.days) ? s.days : 0;
  }
  return r;
}
