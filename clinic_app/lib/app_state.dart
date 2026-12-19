import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'assistant.dart';
import 'claude_assistant.dart';
import 'models.dart';
import 'practice_assistant.dart';
import 'rules.dart';
import 'generics.dart';
import 'search.dart';
import 'seed.dart';
import 'store.dart';
import 'update.dart';

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

typedef AddResult = ({List<String> added, List<String> blocked});

class AppState extends ChangeNotifier {
  final RecordStore store;

  /// The clinic server, once the doctor has connected it in Settings. Until then, practice replies.
  ClaudeAssistant? server;
  final Assistant? _given;

  /// Set only in an installed app.
  Updater? updater;
  Assistant get assistant => _given ?? server ?? const PracticeAssistant();
  final patients = <String, Patient>{};
  final visits = <String, Visit>{};
  final medicines = <String, Medicine>{};
  final templates = <String, Template>{};

  /// Every earlier copy of each template, oldest first, also of deleted ones: {on, template}.
  final templateHistory = <String, List<Map<String, dynamic>>>{};
  DoctorProfile profile = DoctorProfile();
  List<String> complaintButtons = complaintList;

  /// Records whose last write failed, so the screen never claims a save that did not happen.
  final _failed = <String>{};
  final _timers = <String, Timer>{};
  int _writes = 0;
  bool get saveFailed => _failed.isNotEmpty;
  bool get saving => _timers.isNotEmpty || _writes > 0;

  AppState(this.store, {Assistant? assistant}) : _given = assistant;

  Future<void> load() async {
    patients.addAll((await store.all('patient')).map((k, j) => MapEntry(k, Patient.fromJson(j))));
    visits.addAll((await store.all('visit')).map((k, j) => MapEntry(k, Visit.fromJson(j))));
    medicines.addAll((await store.all('medicine')).map((k, j) => MapEntry(k, Medicine.fromJson(j))));
    templates.addAll((await store.all('template')).map((k, j) => MapEntry(k, Template.fromJson(j))));
    templateHistory.addAll(
      (await store.all('templateHistory'))
          .map((k, j) => MapEntry(k, [for (final x in j['versions'] as List) Map<String, dynamic>.from(x)])),
    );
    _aiLog.addAll(await store.all('aiLog'));
    final setup = await store.all('setup');
    if (setup['profile'] case final p?) profile = DoctorProfile.fromJson(p);
    if (setup['complaints'] case final c?) complaintButtons = List<String>.from(c['buttons']);
    if (setup['server'] case final s? when s['address'] != null) {
      server = ClaudeAssistant(Uri.parse(s['address']), s['code']);
    }
    if (setup['seeded'] == null) {
      for (final m in draftMedicines()) {
        await saveMedicine(m);
      }
      for (final t in draftTemplates()) {
        await saveTemplate(t);
      }
      if (!saveFailed) await _put('setup', 'seeded', {'version': 2});
    } else if (setup['seeded']!['version'] == 1) {
      // Version 2 brought the vitamins and tonics. What the doctor already has is left alone.
      final have = {for (final m in medicines.values) m.salt.toLowerCase()};
      for (final m in draftTonics()) {
        if (!have.contains(m.salt.toLowerCase())) await saveMedicine(m);
      }
      if (!saveFailed) await _put('setup', 'seeded', {'version': 2});
    }
    notifyListeners();
  }

  Future<void> _write(String key, Future<void> Function() job) async {
    _writes++;
    notifyListeners();
    try {
      await job();
      _failed.remove(key);
    } catch (e) {
      debugPrint('Save failed: ${e.runtimeType}');
      _failed.add(key);
    } finally {
      _writes--;
      notifyListeners();
    }
  }

  Future<void> _put(String collection, String id, Map<String, dynamic> json) =>
      _write('$collection/$id', () => store.put(collection, id, json));

  // Patients

  List<Patient> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final digits = q.replaceAll(RegExp(r'\D'), '');
    return patients.values
        .where((p) => p.name.toLowerCase().contains(q) || (digits.length >= 3 && p.phone.contains(digits)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  List<Patient> withPhone(String phone, {String? except}) => [
    for (final p in patients.values)
      if (p.phone == phone && p.id != except) p,
  ];

  Future<void> savePatient(Patient p) {
    patients[p.id] = p;
    return _put('patient', p.id, p.toJson());
  }

  // Visits

  List<Visit> today() =>
      visits.values.where((v) => sameDay(v.date, DateTime.now())).toList()
        ..sort((a, b) => a.date != b.date ? a.date.compareTo(b.date) : a.id.compareTo(b.id));

  /// Finished visits, newest first.
  List<Visit> history(String patientId) =>
      visits.values.where((v) => v.patientId == patientId && v.status == VisitStatus.done).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  /// The patient's latest unfinished visit, from any day, so an unfinished one is never lost.
  Visit? openVisit(String patientId) =>
      (visits.values.where((v) => v.patientId == patientId && v.status != VisitStatus.done).toList()
            ..sort((a, b) => b.date.compareTo(a.date)))
          .firstOrNull;

  /// Opens the unfinished visit or makes a new one.
  Visit startVisit(String patientId, {VisitStatus status = VisitStatus.waiting}) {
    final v = openVisit(patientId) ?? Visit(id: newId(), patientId: patientId, date: DateTime.now());
    if (v.status == VisitStatus.waiting) v.status = status;
    visits[v.id] = v;
    flush(v);
    return v;
  }

  /// Applies a change and saves it shortly after, so typing does not write on every key.
  void edit(Visit v, void Function(Visit v) change) {
    change(v);
    _timers[v.id]?.cancel();
    _timers[v.id] = Timer(const Duration(milliseconds: 400), () => flush(v));
    notifyListeners();
  }

  /// Saves what is still waiting. False if anything could not be saved.
  Future<bool> saveAll() async {
    for (final id in _timers.keys.toList()) {
      await flush(visits[id]!);
    }
    while (_writes > 0) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return !saveFailed;
  }

  Future<void> flush(Visit v) {
    _timers.remove(v.id)?.cancel();
    return _put('visit', v.id, v.toJson());
  }

  /// Stores the prescription as it is now, unless the last stored copy already says the same.
  Future<void> keepCopy(Visit v) {
    final now = {
      'visit': v.toJson()
        ..remove('copies')
        ..['status'] = VisitStatus.done.name,
      'patient': patients[v.patientId]!.toJson()
        ..remove('summary')
        ..remove('summaryOn'),
      'profile': profile.toJson(),
    };
    final last = v.copies.lastOrNull;
    if (last == null || jsonEncode({...last}..remove('on')) != jsonEncode(now)) {
      v.copies.add({'on': DateTime.now().toIso8601String(), ...now});
    }
    return flush(v);
  }

  /// Adds medicines that do not clash, are lawful and are not already there, and says what happened.
  /// One that is stopped goes in only with the doctor's written reason.
  AddResult addItems(Visit v, Iterable<RxItem> items) {
    final p = patients[v.patientId]!;
    final added = <String>[], blocked = <String>[];
    edit(v, (v) {
      for (final r in items) {
        final m = r.medicine;
        if (stopFor(m, p, v.date) case final x? when !overridden(r, p, v.date)) {
          blocked.add('${m.salt} was not added. $x');
        } else if (!v.rx.any((x) => x.medicine.salt.toLowerCase() == m.salt.toLowerCase())) {
          v.rx.add(r.copy());
          added.add(m.salt);
        }
      }
    });
    return (added: added, blocked: blocked);
  }

  AddResult applyTemplate(Visit v, Template t) {
    final result = addItems(v, t.rx);
    edit(v, (v) {
      for (final (mine, theirs, what) in [
        (v.tests, t.tests, 'test'),
        (v.diets, t.diets, 'diet'),
        (v.moves, t.moves, 'exercise'),
      ]) {
        for (final x in theirs.where((x) => !mine.contains(x)).toList()) {
          mine.add(x);
          final key = '${what == 'exercise' ? 'move' : what}:$x';
          t.texts[key] == null ? v.texts.remove(key) : v.texts[key] = [...t.texts[key]!];
          result.added.add('$what ($x)');
        }
      }
      String join(String mine, String theirs, String what) {
        if (theirs.trim().isEmpty || mine.contains(theirs.trim())) return mine;
        result.added.add(what);
        return mine.trim().isEmpty ? theirs.trim() : '${mine.trim()}\n${theirs.trim()}';
      }

      v
        ..dietNote = join(v.dietNote, t.dietNote, 'other diet advice')
        ..moveNote = join(v.moveNote, t.moveNote, 'other exercise advice')
        ..advice = join(v.advice, t.advice, 'advice');
    });
    return result;
  }

  // The assistant

  final _aiLog = <String, Map<String, dynamic>>{};

  /// Asks the assistant and reads its reply. Throws when there is no usable one. What was asked
  /// and answered is kept on the device without identifiers, so the doctor can judge it later.
  Future<(T, String)> askAssistant<T>(
    AssistantTask task,
    Map<String, dynamic> input,
    T Function(Map<String, dynamic>) read,
  ) async {
    final id = newId();
    final entry = <String, dynamic>{
      'on': DateTime.now().toIso8601String(),
      'task': task.name,
      'practice': assistant.practice,
      'input': {...input}..remove('appLists'),
      'taken': <String>[],
    };
    try {
      final json = await assistant.ask(task, input).timeout(const Duration(seconds: 125));
      entry['call'] = json.remove('call');
      entry['reply'] = json;
      return (read(json), id);
    } catch (e) {
      if (e is AssistantProblem) entry['call'] = e.call;
      entry['error'] = e is AssistantProblem ? e.message : 'The reply could not be used.';
      rethrow;
    } finally {
      _aiLog[id] = entry;
      await _put('aiLog', id, entry);
    }
  }

  /// Connects the clinic server, or goes back to practice replies.
  Future<void> saveServer(ClaudeAssistant? s) {
    server = s;
    return _put('setup', 'server', s == null ? {} : {'address': '${s.server}', 'code': s.accessCode});
  }

  /// The C-DAC names, from a file that each clinic adds once. They may be shared only within India, so they are not
  /// in the setup, which anyone can download.
  List<String> get extraNames => _extraNames;
  var _extraNames = const <String>[];
  set extraNames(List<String> names) {
    _extraNames = names;
    _listed = _prepare(names);
    notifyListeners();
  }

  /// Every name in the government lists, with its form for comparing. Jan Aushadhi names come first.
  late var _listed = _prepare(const []);
  static List<({String name, String plain, bool mixed})> _prepare(List<String> more) => [
    for (final n in [...genericNames, ...more])
      (name: n, plain: plainName(n), mixed: RegExp(r' and |[+,&]', caseSensitive: false).hasMatch(n)),
  ];

  /// Names from the government lists that fit [query] and are not in the doctor's list.
  List<String> findGenerics(String query) {
    final search = MedicineSearch(query), words = search.words;
    if (words.join().length < 3) return const [];
    final have = {for (final m in medicines.values) m.salt.toLowerCase()};
    // Single salts come before combinations, and names that start with the query before the rest.
    final ranked = [<String>[], <String>[], <String>[], <String>[]];
    for (final n in _listed) {
      if (!search.matchesPlain(n.plain) || have.contains(n.name.toLowerCase())) continue;
      ranked[(n.mixed ? 2 : 0) + (n.plain.startsWith(words.first) ? 0 : 1)].add(n.name);
    }
    return [for (final r in ranked) ...r];
  }

  /// Every time the assistant was asked, newest first, with the model that answered.
  List<Map<String, dynamic>> get assistantCalls =>
      _aiLog.values.toList()..sort((a, b) => (b['on'] as String).compareTo(a['on'] as String));

  Map<String, dynamic>? assistantCall(String id) => _aiLog[id];

  /// Records that the doctor took a suggestion.
  Future<void> noteTaken(String log, String what) {
    final entry = _aiLog[log]!;
    (entry['taken'] as List).add(what);
    return _put('aiLog', log, entry);
  }

  // The doctor's lists

  Future<void> saveProfile(DoctorProfile p) {
    profile = p;
    return _put('setup', 'profile', p.toJson());
  }

  Future<void> saveComplaintButtons(List<String> buttons) {
    complaintButtons = buttons;
    return _put('setup', 'complaints', {'buttons': buttons});
  }

  Set<String> get _complaints => {...complaintButtons, ...complaintList, ...moreComplaints};

  /// Complaints whose name or other words contain the query; names that start with it come first.
  List<String> findComplaints(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    int rank(String x) {
      final name = x.toLowerCase();
      return name.startsWith(q)
          ? 0
          : name.contains(q)
          ? 1
          : (complaintWords[x] ?? '').contains(q)
          ? 2
          : 3;
    }

    final all = _complaints;
    return [for (var r = 0; r < 3; r++) ...all.where((x) => rank(x) == r)];
  }

  /// The listed spelling when there is one, otherwise the typed text tidied up.
  String tidyComplaint(String typed) {
    final x = typed.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (x.isEmpty) return x;
    return _complaints.where((c) => c.toLowerCase() == x.toLowerCase()).firstOrNull ??
        x[0].toUpperCase() + x.substring(1);
  }

  Future<void> saveMedicine(Medicine m) {
    medicines[m.id] = m;
    return _put('medicine', m.id, m.toJson());
  }

  Future<void> removeMedicine(String id) {
    medicines.remove(id);
    return _write('medicine/$id', () => store.remove('medicine', id));
  }

  /// Keeps the template as it is now, before it is changed or deleted. False if that copy could not be saved.
  Future<bool> _keepTemplate(String id) async {
    final old = templates[id];
    if (old == null) return true;
    final before = [...?templateHistory[id]];
    templateHistory[id] = [
      ...before,
      {'on': DateTime.now().toIso8601String(), 'template': old.toJson()},
    ];
    await _put('templateHistory', id, {'versions': templateHistory[id]});
    if (!_failed.contains('templateHistory/$id')) return true;
    templateHistory[id] = before;
    return false;
  }

  /// Saves a new or changed template. The earlier copy stays in [templateHistory]. False if nothing was saved.
  Future<bool> saveTemplate(Template t) async {
    if (templates[t.id] case final old? when jsonEncode(old.toJson()) == jsonEncode(t.toJson())) return true;
    if (!await _keepTemplate(t.id)) return false;
    templates[t.id] = t;
    await _put('template', t.id, t.toJson());
    return !_failed.contains('template/${t.id}');
  }

  Future<void> removeTemplate(String id) async {
    if (!await _keepTemplate(id)) return;
    templates.remove(id);
    await _write('template/$id', () => store.remove('template', id));
  }

  /// The last copy of each deleted template.
  List<Template> get deletedTemplates => [
    for (final e in templateHistory.entries)
      if (!templates.containsKey(e.key) && e.value.isNotEmpty)
        Template.fromJson(Map<String, dynamic>.from(e.value.last['template'])),
  ]..sort((a, b) => a.name.compareTo(b.name));

  List<Medicine> findMedicines(String query) {
    final search = MedicineSearch(query);
    return medicines.values.where((m) => search.matches('${m.salt} ${m.brands.join(' ')}')).toList()
      ..sort((a, b) => a.salt.compareTo(b.salt));
  }

  Future<void> addSamples() async {
    final (people, sampleVisits) = samplePeople(DateTime.now());
    for (final p in people) {
      await savePatient(p);
    }
    for (final v in sampleVisits) {
      visits[v.id] = v;
      await flush(v);
    }
  }

  static bool isSample(String id) => id.startsWith('sample-');

  Future<void> _dropVisit(String id) {
    _timers.remove(id)?.cancel();
    visits.remove(id);
    return _write('visit/$id', () => store.remove('visit', id));
  }

  /// Takes away a visit that was not finished. A finished one is part of the record and stays.
  Future<void> removeVisit(String id) async {
    if (visits[id] case final v? when v.status != VisitStatus.done) await _dropVisit(id);
  }

  /// A patient can be taken away until a visit is finished. Sample patients always can.
  bool canRemovePatient(String id) => isSample(id) || history(id).isEmpty;

  Future<void> removePatient(String id) async {
    if (!canRemovePatient(id)) return;
    for (final v in visits.values.where((v) => v.patientId == id).toList()) {
      await _dropVisit(v.id);
    }
    patients.remove(id);
    await _write('patient/$id', () => store.remove('patient', id));
  }

  Future<void> removeSamples() async {
    for (final id in patients.keys.where(isSample).toList()) {
      await removePatient(id);
    }
  }

  @override
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// For callbacks and initState, where the widget should not rebuild on changes.
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
