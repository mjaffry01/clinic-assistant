import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Page;
import 'package:flutter/rendering.dart';
import 'package:printing/printing.dart';

import '../app_state.dart';
import '../models.dart';
import '../pdf.dart';
import '../regulatory.dart';
import '../rules.dart';
import '../seed.dart';
import '../ui.dart';
import '../send_web.dart' if (dart.library.io) '../send_io.dart';
import 'paper_part.dart';
import 'visit.dart';

class PreviewScreen extends StatefulWidget {
  final String visitId;

  /// Which stored copy to show. Null shows the visit as it is now.
  final int? copy;

  /// Replaced in tests.
  final Future<String> Function(Uint8List pdf, String file, String phone, String message) send;
  const PreviewScreen(this.visitId, {super.key, this.copy, this.send = sendOnWhatsApp});
  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final _keys = <GlobalKey>[];
  var _busy = false;
  String? _error, _next;
  var _dob = '';

  /// Turns each block on the paper into a picture. The PDF library cannot join
  /// Hindi letters correctly, so the PDF uses exactly what is on the screen.
  Future<Uint8List> _pdf(List<Widget> paper, String password) async {
    await WidgetsBinding.instance.endOfFrame;
    final blocks = <PdfBlock>[];
    for (final (i, b) in paper.indexed) {
      final k = _keys[i];
      final box = k.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      blocks.add(PdfBlock(png!.buffer.asUint8List(), box.size.width, box.size.height, link: switch (b) { VideoLine(:final link) => link, _ => null }));
      image.dispose();
    }
    return buildPdf(header: blocks.take(2).toList(), body: blocks.skip(2).toList(), password: password);
  }

  Future<void> _run(List<Widget> paper, Future<void> Function(Uint8List pdf) use, {String password = ''}) async {
    final app = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = _next = null;
    });
    try {
      final pdf = await _pdf(paper, password);
      if (widget.copy == null) await app.keepCopy(app.visits[widget.visitId]!);
      await use(pdf);
    } catch (e) {
      debugPrint('Prescription output failed: $e');
      if (mounted) {
        setState(() {
          _error = 'The prescription could not be prepared. Please try again.';
          _next = null;
        });
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final live = app.visits[widget.visitId]!, now = app.patients[live.patientId]!;
    final stored = widget.copy == null ? null : live.copies[widget.copy!];
    final v = stored == null ? live : Visit.fromJson(Map<String, dynamic>.from(stored['visit']));
    final p = stored == null ? now : Patient.fromJson(Map<String, dynamic>.from(stored['patient']));
    final doctor = stored == null ? app.profile : DoctorProfile.fromJson(Map<String, dynamic>.from(stored['profile']));
    final problems = stored == null ? prescriptionBlocks(v, p, doctor) : const <String>[];
    final password = now.dobDigits;
    final ready = problems.isEmpty && !_busy;
    final blocks = _paper(v, p, doctor);
    while (_keys.length < blocks.length) {
      _keys.add(GlobalKey());
    }
    final d = v.date;
    final file = 'prescription-${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}.pdf';

    return Page(
      title: 'Prescription',
      subtitle: stored == null
          ? '${p.name} · ${dateText(v.date)}'
          : '${p.name} · stored copy from ${whenText(DateTime.parse(stored['on']))}',
      back: 'Back',
      actions: [
        OutlinedButton(
            onPressed: ready
                ? () => _run(blocks, (pdf) => Printing.layoutPdf(onLayout: (_) => pdf, name: file))
                : null,
            child: const Text('Print')),
        OutlinedButton(
            onPressed: ready && password.isNotEmpty
                ? () => _run(blocks, (pdf) => Printing.sharePdf(bytes: pdf, filename: file), password: password)
                : null,
            child: const Text('Share PDF')),
        FilledButton(
            onPressed: ready && password.isNotEmpty
                ? () => _run(blocks, (pdf) async {
                      if (mounted) setState(() => _next = 'Opening WhatsApp and attaching the PDF. Please do not click or type until it is done.');
                      final next = await widget.send(pdf, file, now.phone, _message(now, doctor));
                      if (mounted) setState(() => _next = next);
                    }, password: password)
                : null,
            child: const Text('Send on WhatsApp')),
        if (stored != null)
          const SizedBox()
        else if (v.status != VisitStatus.done)
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: green),
              onPressed: ready
                  ? () async {
                      final nav = Navigator.of(context);
                      v.status = VisitStatus.done;
                      await app.keepCopy(v);
                      nav.popUntil((r) => r.isFirst);
                    }
                  : null,
              child: const Text('Finish visit'))
        else if (sameDay(v.date, DateTime.now()))
          OutlinedButton(
              onPressed: () {
                app.edit(v, (v) => v.status = VisitStatus.inRoom);
                Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => VisitScreen(v.id)));
              },
              child: const Text('Correct this visit')),
      ],
      left: [
        if (problems.isNotEmpty) Notice('Before you can print:\n${problems.join('\n')}', tone: Tone.bad),
        for (final x in regulatoryNotes(v, p)) Notice('Check before you sign. $x', tone: Tone.warn),
        if (_next != null) Notice(_next!, tone: Tone.good),
        if (password.isEmpty)
          Panel(title: 'Date of birth needed to send the PDF', children: [
            const Text('The patient opens the PDF with it. You can still print without it.'),
            SizedBox(
                width: 260,
                child: Field('Date of birth, DDMMYYYY',
                    value: _dob,
                    maxLength: 8,
                    keyboard: TextInputType.number,
                    onChanged: (x) => setState(() => _dob = x.replaceAll(RegExp(r'\D'), '')))),
            if (readDob(_dob) case final d?)
              Notice('${dateText(d)}. The age on the record is ${now.ageAt(DateTime.now())} years. It will be counted from this date.',
                  action: FilledButton(
                      onPressed: () => app.savePatient(now..setDob(d)), child: const Text('Save date of birth')))
            else if (_dob.length == 8)
              const Notice('This is not a possible date of birth.', tone: Tone.bad),
          ])
        else
          const Text('The PDF you share or send opens only with the patient\'s date of birth, as DDMMYYYY.',
              style: TextStyle(color: muted)),
        Text(
            v.status == VisitStatus.done
                ? 'Right-click a line, or press and hold it on a phone, to ask Claude about it.'
                : 'Right-click a line, or press and hold it on a phone, to change it or to ask Claude about it.',
            style: const TextStyle(color: muted)),
        if (v.status != VisitStatus.done)
          if ([
            if (v.summary.trim().isEmpty) 'a clinical summary',
            if (v.rx.any((r) => r.reason.trim().isEmpty)) 'what each medicine is for',
            if (v.followDays == 0) 'the next visit',
            if (v.checkText.isEmpty) 'what to check then',
          ] case final gaps when gaps.isNotEmpty)
            Notice('You can print, but the paper does not say: ${gaps.join(', ')}.', tone: Tone.info),
        if (_error != null) Notice(_error!, tone: Tone.bad),
        const SizedBox(height: 16),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              width: paperWidth + 104,
              constraints: const BoxConstraints(minHeight: 900),
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 52, vertical: 40),
              child: Column(children: [
                for (final (i, b) in blocks.indexed)
                  RepaintBoundary(
                    key: _keys[i],
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onSecondaryTap: b is PaperPart ? () => _open(b, v, p) : null,
                      onLongPress: b is PaperPart ? () => _open(b, v, p) : null,
                      child: Container(
                          width: paperWidth, color: Colors.white, padding: const EdgeInsets.only(bottom: 14), child: b),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ],
    );
  }

  void _open(PaperPart part, Visit v, Patient p) => showDialog<void>(
      context: context,
      builder: (_) => PartDialog(visit: v, patient: p, part: part, locked: v.status == VisitStatus.done));

  /// Nothing about the illness, and not the date itself. A phone is often shared by a family, so it names the patient.
  String _message(Patient p, DoctorProfile d) => p.language == 'Hindi'
      ? '${p.name} की दवा की पर्ची (PDF), ${d.name} की ओर से। खोलने के लिए ${p.name} की जन्मतिथि 8 अंकों में लिखें: DDMMYYYY (दिन, महीना, साल)।'
      : 'Prescription (PDF) for ${p.name} from ${d.name}. To open it, type the date of birth of ${p.name} as 8 digits: DDMMYYYY (day, month, year).';

  /// The prescription in pieces, so that a page break never cuts through a line.
  /// The first two pieces repeat at the top of every printed page.
  List<Widget> _paper(Visit v, Patient p, DoctorProfile d) {
    final hindi = p.language == 'Hindi';
    const big = TextStyle(fontSize: 17, height: 1.45, color: ink);
    const bold = TextStyle(fontWeight: FontWeight.w700);
    Widget text(String s, {String? label}) => Text.rich(
        TextSpan(children: [if (label != null) TextSpan(text: '$label: ', style: bold), TextSpan(text: s)]),
        style: big);
    Widget both((String, String) t, {String? label}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          text(t.$1, label: label),
          if (hindi && t.$2.isNotEmpty) Text(t.$2, style: big.copyWith(fontSize: 18)),
        ]);
    String or(String s, String gap) => s.trim().isEmpty ? '[$gap]' : s.trim();
    List<String> split(String x) => [for (final y in x.split('\n')) if (y.trim().isNotEmpty) y.trim()];
    PaperPart ask(String name, String says) => PaperPart(name, says: says, child: text(says, label: name));
    PaperPart one(String name, String value, void Function(Visit v, String x) save, {String? shown, bool label = true}) =>
        PaperPart(name,
            fields: [PartField(name, value, save)], child: text(shown ?? value, label: label ? name : null));
    // Every line opens the whole text, so that nothing is lost when one line is changed.
    Iterable<Widget> lines(String name, String all, void Function(Visit v, String x) save) => [
          for (final (i, x) in split(all).indexed)
            PaperPart(name, fields: [PartField(name, all.trim(), save)], child: text(x, label: i == 0 ? name : null)),
        ];
    PaperPart pair(String name, String key, (String, String) t, bool label) {
      void Function(Visit, String) save(int at) => (v, x) {
            final now = [...v.texts[key] ?? [t.$1, t.$2]]..[at] = x;
            v.texts[key] = now;
          };
      return PaperPart(name,
          fields: [PartField('In English', t.$1, save(0)), if (hindi) PartField('In Hindi', t.$2, save(1))],
          child: both(t, label: label ? name : null));
    }

    void ownDose(RxItem r, {String? en, String? hi}) {
      final now = doseText(r);
      r
        ..ownEn = en ?? now.en
        ..ownHi = hi ?? now.hi
        ..own = true;
    }

    final size = [
      if (v.vital('Height cm').isNotEmpty) ('Height', '${v.vital('Height cm')}\u00A0cm'),
      if (v.vital('Weight kg').isNotEmpty) ('Weight', '${v.vital('Weight kg')}\u00A0kg'),
      if (bmiText(v, p) case final x when x.isNotEmpty) ('BMI', x),
      if (v.vital('Waist cm').isNotEmpty) ('Waist', '${v.vital('Waist cm')}\u00A0cm'),
    ];
    // A test whose result is in is under Reports.
    final advised = [for (final x in v.tests) if (!v.reported.containsKey(x)) x];
    final active = v.moves.any((x) => x != 'Rest') || v.moveNote.trim().isNotEmpty;
    final follow = v.date.add(Duration(days: v.followDays));
    final history = [
      if (p.illnesses.isNotEmpty) p.illnesses.join(', '),
      if (p.regularMedicines.trim().isNotEmpty) 'Takes ${p.regularMedicines.trim()}',
    ].join('. ');
    final findings = [
      ...v.exam,
      if (v.examNote.trim().isNotEmpty) v.examNote.trim(),
      for (final l in vitalLabels)
        if (!const ['Height cm', 'Weight kg', 'Waist cm'].contains(l) && v.vital(l).isNotEmpty) '$l ${v.vital(l)}',
    ].join(', ');

    return [
      Container(
        padding: const EdgeInsets.only(bottom: 14),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: blue, width: 2))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 24, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(or(d.name, "DOCTOR'S NAME"),
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: blue)),
              Text(or(d.qualifications, 'QUALIFICATIONS')),
              Text('Reg. no. ${or(d.registration, 'REGISTRATION NUMBER')}'),
            ]),
          ),
          SizedBox(
            width: 260,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final x in [d.clinic, d.address, d.phone, d.timings])
                if (x.trim().isNotEmpty) Text(x.trim(), style: x == d.clinic ? bold : null),
            ]),
          ),
        ]),
      ),
      Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [
        Expanded(
            child: Text.rich(
                TextSpan(children: [
                  for (final (i, (label, x)) in [
                    ('Name', p.name),
                    ('Age', '${p.ageAt(v.date)} years'),
                    ('Sex', p.sex),
                    ...size,
                  ].indexed) ...[
                    TextSpan(text: '${i == 0 ? '' : i == 3 ? '\n' : '    '}$label:\u00A0'),
                    TextSpan(text: x, style: bold),
                  ],
                  TextSpan(text: '\nAllergy: ${p.allergyLine}'),
                ]),
                style: big)),
        Text(dateText(v.date), style: big),
      ]),
      if (v.complaints.isNotEmpty) ask('Complaints', v.complaintText),
      if (history.isNotEmpty) ask('History', history),
      if (findings.isNotEmpty)
        PaperPart('Examination',
            says: findings,
            fields: [PartField('Examination notes', v.examNote, (v, x) => v.examNote = x)],
            child: text(findings, label: 'Examination')),
      for (final (i, e) in v.reported.entries.indexed)
        PaperPart('Report: ${e.key}',
            fields: [PartField('Result', e.value, (v, x) => v.results[e.key] = x)],
            child: text('${e.key}: ${e.value}', label: i == 0 ? 'Reports' : null)),
      ...lines('Clinical summary', v.summary, (v, x) => v.summary = x),
      if (v.suspected.trim().isNotEmpty)
        one('Suspected, not proved yet', v.suspected.trim(), (v, x) => v.suspected = x),
      if (v.diagnosis.trim().isNotEmpty || v.suspected.trim().isEmpty)
        one(v.proved ? 'Confirmed diagnosis' : 'Clinical diagnosis', v.diagnosis, (v, x) => v.diagnosis = x,
            shown: or(v.diagnosis, 'DIAGNOSIS')),
      if (v.proved) one('Proved by', v.proof, (v, x) => v.proof = x, shown: or(v.proof, 'REPORT')),
      if (v.rx.isNotEmpty)
        const Text('Rx', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: blue)),
      for (final (i, r) in v.rx.indexed)
        PaperPart(r.medicine.salt,
            fields: [
              PartField('In English', doseText(r).en, (_, x) => ownDose(r, en: x)),
              if (hindi) PartField('In Hindi', doseText(r).hi, (_, x) => ownDose(r, hi: x)),
              PartField('What it is for', r.reason, (_, x) => r.reason = x),
            ],
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 32, child: Text('${i + 1}.', style: big)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text.rich(
                      TextSpan(children: [
                        TextSpan(text: r.medicine.salt.toUpperCase(), style: bold),
                        if (r.brand.isNotEmpty) TextSpan(text: '  (${r.brand})'),
                      ]),
                      style: big.copyWith(fontSize: 18)),
                  both((or(doseText(r).en, 'DOSE'), doseText(r).hi)),
                  if (r.reason.trim().isNotEmpty) text(r.reason.trim(), label: 'For'),
                  if (overridden(r, p, v.date))
                    text(
                        '${[
                          if (allergyClash(r.medicine, p) case final a?) 'allergy to $a',
                          if (regAlert(r.medicine, age: p.ageAt(v.date))?.blocks ?? false) 'India drug rules',
                        ].join(' and ')}. ${r.overrideWhy.trim()}',
                        label: "Doctor's decision, knowing about"),
                ]),
              ),
            ])),
      if (advised.isNotEmpty)
        PaperPart('Tests advised',
            fields: [
              PartField(
                  'One test on each line',
                  advised.join('\n'),
                  (v, x) => v.tests
                    ..removeWhere(advised.contains)
                    ..addAll(split(x).where((y) => !v.tests.contains(y))))
            ],
            child: text(advised.join(', '), label: 'Tests advised')),
      for (final (i, x) in v.diets.indexed)
        if (adviceText(v.texts, 'diet', x) case final t?) pair('Diet', 'diet:$x', t, i == 0),
      if (v.dietNote.trim().isNotEmpty)
        one('Diet', v.dietNote.trim(), (v, x) => v.dietNote = x, label: v.diets.isEmpty),
      for (final (i, x) in v.moves.indexed) ...[
        if (adviceText(v.texts, 'move', x) case final t?) pair('Exercise and yoga', 'move:$x', t, i == 0),
        if (moveVideos[x] case (final id, _)?) VideoLine(id, hindi: hindi),
      ],
      if (v.moveNote.trim().isNotEmpty)
        one('Exercise and yoga', v.moveNote.trim(), (v, x) => v.moveNote = x, label: v.moves.isEmpty),
      if (active) both(stopLine),
      ...lines('Advice', v.advice, (v, x) => v.advice = x),
      if (v.followDays > 0)
        PaperPart('Next visit',
            fields: [
              PartField('After how many days', '${v.followDays}',
                  (v, x) => v.followDays = int.tryParse(x)?.clamp(0, 365) ?? v.followDays)
            ],
            child: both((
              'after ${switch (v.followDays) { 1 => '1 day', 7 => '1 week', 30 => '1 month', final n => '$n days' }}, '
                  'about ${dateText(follow)}',
              '${v.followDays} दिन बाद, लगभग ${dateText(follow)} को दोबारा दिखाएं।'
            ), label: 'Next visit')),
      if (v.checkText.isNotEmpty)
        PaperPart('To check at the next visit',
            fields: [
              PartField('One on each line', v.checkText.replaceAll('; ', '\n'), (v, x) {
                v.followNote = '';
                v.followChecks
                  ..clear()
                  ..addAll(split(x));
              })
            ],
            child: text(v.checkText, label: 'To check at the next visit')),
      Padding(
        padding: const EdgeInsets.only(top: 48),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Spacer(),
          Container(
            width: 220,
            padding: const EdgeInsets.only(top: 6),
            alignment: Alignment.center,
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: ink))),
            child: const Text('Signature and stamp'),
          ),
        ]),
      ),
    ];
  }
}

/// The video for an exercise. Its address is short enough to type from a printed page.
class VideoLine extends StatelessWidget {
  final String id;
  final bool hindi;
  const VideoLine(this.id, {super.key, required this.hindi});
  String get link => 'https://youtu.be/$id';
  @override
  Widget build(BuildContext context) => Text.rich(
      TextSpan(children: [
        TextSpan(text: hindi ? 'Watch how / वीडियो देखें: ' : 'Watch how: '),
        TextSpan(text: link, style: const TextStyle(color: blue, decoration: TextDecoration.underline)),
      ]),
      style: const TextStyle(fontSize: 17, height: 1.45, color: ink));
}
