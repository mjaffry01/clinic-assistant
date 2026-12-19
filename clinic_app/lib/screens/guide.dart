import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../guide.dart';
import '../models.dart';
import '../rules.dart';
import '../rx_checks.dart';
import '../ui.dart';

/// Links to references. They open in the computer's own browser.
class RefLinks extends StatelessWidget {
  final List<Source> sources;
  const RefLinks(this.sources, {super.key});

  static Future<void> open(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Link failed: ${e.runtimeType}');
    }
    if (opened) return;
    await Clipboard.setData(ClipboardData(text: url));
    messenger.showSnackBar(SnackBar(content: Text('The link could not be opened, so it was copied: $url')));
  }

  @override
  Widget build(BuildContext context) => Wrap(spacing: 4, runSpacing: 0, children: [
        for (final s in sources)
          TextButton(
              onPressed: () => open(context, s.url),
              child: Text(s.name, style: const TextStyle(fontSize: 15, decoration: TextDecoration.underline))),
      ]);
}

/// Benefit, trade-off and reference dose of a medicine, with the rest one tap away.
class GuideView extends StatefulWidget {
  final Medicine medicine;
  final Patient? patient;
  final DateTime? day;
  const GuideView(this.medicine, {super.key, this.patient, this.day});
  @override
  State<GuideView> createState() => _GuideViewState();
}

class _GuideViewState extends State<GuideView> {
  var _more = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.medicine, p = widget.patient, guides = guidesFor(m);
    if (m.salt.trim().isEmpty) return const SizedBox.shrink();
    if (guides.isEmpty) {
      return const Text('No dose guide for this medicine yet. Check its dose, benefit and risks in a reference you trust.',
          style: TextStyle(fontSize: 15, color: amber));
    }
    final child = p != null && p.isChildAt(widget.day!);
    Widget point(String label, String text) => Text.rich(TextSpan(children: [
          TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: text),
        ]), style: const TextStyle(fontSize: 15));
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFF4F7FA), borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6, children: [
        for (final g in guides) ...[
          if (guides.length > 1 || !guideIsWhole(m)) SubHeading(g.name),
          point('Benefit', g.benefit),
          point('Trade-off', g.tradeOff),
          if (child)
            const Text('The reference doses here are for adults only.', style: TextStyle(fontSize: 15, color: amber))
          else
            for (final d in g.doses) point('Adult dose, ${d.use[0].toLowerCase()}${d.use.substring(1)}', d.dose),
          if (_more) ...[
            point('How to take it', g.take),
            point('Avoid or take care', g.avoid),
            if (g.maxMg > 0 && !child)
              point('Most in a day', '${amountText(g.maxMg)}${g.maxFor.isEmpty ? '' : ' ${g.maxFor}'}'),
            if (g.older.isNotEmpty) point('Older people', g.older),
            if (g.pregnancy.isNotEmpty) point('Pregnancy', g.pregnancy),
            for (final e in g.illness.entries)
              point(const {'bp': 'High BP', 'epilep': 'Epilepsy', 'diabet': 'Diabetes'}[e.key] ?? '${e.key[0].toUpperCase()}${e.key.substring(1)}', e.value),
            RefLinks(g.sources),
          ],
        ],
        if (!guideIsWhole(m))
          const Text('Another ingredient here has no guide yet, so this is not the whole picture.',
              style: TextStyle(fontSize: 15, color: amber)),
        if (guides.length > 1 && !child)
          const Text('These doses are for each ingredient alone, not for the combination.',
              style: TextStyle(fontSize: 15, color: amber)),
        if (p != null)
          for (final x in patientNotes(m, p, widget.day!)) Notice('For this patient. $x', tone: Tone.warn),
        TextButton(
            onPressed: () => setState(() => _more = !_more),
            child: Text(_more ? 'Show less' : 'How to take it, who should avoid it, references',
                semanticsLabel: '${_more ? 'Show less about' : 'More about'} ${m.salt}')),
      ]),
    );
  }
}

/// Dose, how often and how long. Reference doses come first; the doctor can pick another or write one.
class DoseEditor extends StatelessWidget {
  final RxItem item;
  final bool adult, hindi;
  final void Function(void Function(RxItem r)) onEdit;
  const DoseEditor(this.item, {super.key, required this.adult, required this.hindi, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final r = item, m = r.medicine, text = doseText(r);
    final refs = adult && m.fixedEn.isEmpty ? readyDoses(m) : const <Regimen>[];
    final patterns = {...m.doses, if (!r.own && r.dose.isNotEmpty) r.dose}..removeAll(refs.map((x) => x.pattern));
    final days = {...m.days.isEmpty ? const [3, 5, 7, 10, 14, 30] : m.days, if (r.days > 0) r.days}.toList()..sort();
    final check = adult ? doseCheck(r) : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
      if (adult && (m.fixedEn.isNotEmpty || patterns.isNotEmpty || refs.isNotEmpty))
        Picks(children: [
          for (final x in refs)
            Pick(x.days > 0 ? '${x.pattern} for ${x.days} days' : x.pattern,
                note: 'Reference: ${x.use}',
                on: !r.own && r.dose == x.pattern && (x.days == 0 || x.days == r.days),
                onTap: () => onEdit((r) {
                      r
                        ..own = false
                        ..dose = x.pattern;
                      if (x.days > 0) r.days = x.days;
                    })),
          if (m.fixedEn.isNotEmpty)
            Pick('Usual instruction', on: !r.own, onTap: () => onEdit((r) => r.own = false))
          else
            for (final d in patterns)
              Pick(d,
                  note: refs.isEmpty ? null : 'Your list',
                  on: !r.own && r.dose == d,
                  onTap: () => onEdit((r) => r
                    ..own = false
                    ..dose = d)),
          Pick('Write my own', on: r.own, onTap: () => onEdit((r) => r.own = true)),
        ]),
      if (!r.own && m.fixedEn.isEmpty)
        Picks(children: [
          for (final d in days) Pick('$d days', on: r.days == d, onTap: () => onEdit((r) => r.days = d)),
        ]),
      if (r.own) ...[
        Field('Dose, how often and how long',
            value: r.ownEn, hint: 'Such as: 5 ml twice a day for 3 days', onChanged: (x) => onEdit((r) => r.ownEn = x)),
        if (hindi)
          Field('The same in Hindi, if you want it printed', value: r.ownHi, onChanged: (x) => onEdit((r) => r.ownHi = x)),
      ] else if (text.en.isNotEmpty)
        Text(hindi && text.hi.isNotEmpty ? '${text.en}\n${text.hi}' : text.en),
      if (check != null && text.en.isNotEmpty)
        Text(check.text, style: TextStyle(fontSize: 15, color: check.warn ? amber : muted)),
    ]);
  }
}
