import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../lock.dart';
import '../models.dart';
import '../ui.dart';
import 'patient.dart';
import 'register.dart';
import 'settings.dart';
import 'update_notice.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = DateTime.now();
    final found = app.search(_query);
    final today = app.today();
    return Page(
      title: 'Today',
      subtitle: dateText(now),
      actions: [
        FilledButton(onPressed: () => push(context, const RegisterScreen()), child: const Text('New patient')),
        OutlinedButton(onPressed: () => push(context, const SettingsScreen()), child: const Text('Settings')),
        if (LockScope.of(context).enabled)
          TextButton(onPressed: LockScope.read(context).lockNow, child: const Text('Lock')),
      ],
      left: [
        const UpdateNotice(),
        if (app.profile.missing.isNotEmpty) ...[
          Notice('Before you can print: add the ${app.profile.missing.join(', ')}.',
              tone: Tone.warn,
              action: OutlinedButton(
                  onPressed: () => push(context, const SettingsScreen()), child: const Text('Open Settings'))),
          const SizedBox(height: 16),
        ],
        Field('Find a patient by name or phone', value: _query, onChanged: (x) => setState(() => _query = x)),
        const SizedBox(height: 16),
        if (_query.trim().isNotEmpty)
          Panel(title: 'Search results', children: [
            if (found.isEmpty) const Text('No patient matches that search.', style: TextStyle(color: muted)),
            for (final p in found) _PatientRow(p, about: '${p.aboutAt(now)} · ${p.phone}'),
          ])
        else
          Panel(title: 'Patients today', children: [
            if (today.isEmpty) const Text('No patients yet today.', style: TextStyle(color: muted)),
            for (final v in today)
              if (app.patients[v.patientId] case final p?)
                _PatientRow(p,
                    about: [
                      timeText(v.date),
                      p.aboutAt(now),
                      if (v.diagnosis.isNotEmpty) v.diagnosis else if (v.complaints.isNotEmpty) v.complaintText,
                    ].join(' · '),
                    status: v.status),
            if (app.patients.isEmpty)
              OutlinedButton(onPressed: app.addSamples, child: const Text('Add sample patients to try the app')),
          ]),
      ],
    );
  }
}

class _PatientRow extends StatelessWidget {
  final Patient p;
  final String about;
  final VisitStatus? status;
  const _PatientRow(this.p, {required this.about, this.status});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      VisitStatus.waiting => ('Waiting', paleBlue, blue),
      VisitStatus.inRoom => ('In room', blue, Colors.white),
      VisitStatus.done => ('Done', const Color(0xFFE6EBF0), muted),
      null => ('', Colors.white, ink),
    };
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () => push(context, PatientScreen(p.id)),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: line))),
          child: Row(spacing: 16, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                Text(about, style: const TextStyle(color: muted)),
                if (p.hasAllergy)
                  Text('Allergy: ${p.allergyText}',
                      style: const TextStyle(color: red, fontWeight: FontWeight.w600)),
              ]),
            ),
            if (status != null)
              Container(
                width: 96,
                padding: const EdgeInsets.symmetric(vertical: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                child: Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
              ),
          ]),
        ),
      ),
    );
  }
}
