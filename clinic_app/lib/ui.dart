import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_state.dart';

const blue = Color(0xFF174A7C);
const ground = Color(0xFFEDF1F5);
const ink = Color(0xFF17212B);
const muted = Color(0xFF4C5B69);
const line = Color(0xFFD3DCE5);
const border = Color(0xFF8494A3);
const paleBlue = Color(0xFFEDF4FB);
const red = Color(0xFF8C1D18);
const paleRed = Color(0xFFFBE3E1);
const green = Color(0xFF17492F);
const paleGreen = Color(0xFFDDF0E5);
const amber = Color(0xFF5E3A00);
const paleAmber = Color(0xFFFFF0D6);

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String whenText(DateTime d) =>
    '${dateText(d)}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String dateText(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
String timeText(DateTime d) =>
    '${d.hour % 12 == 0 ? 12 : d.hour % 12}:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'am' : 'pm'}';

/// Windows draws a line of Hindi with numbers in two fonts, and the letters then cover the numbers.
/// Nirmala UI has Hindi and English, so every line stays in one font.
String? get appFont => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows ? 'Nirmala UI' : null;

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: blue, primary: blue, surface: Colors.white, onSurface: ink);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  final label = TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: appFont);
  return ThemeData(
    fontFamily: appFont,
    colorScheme: scheme,
    scaffoldBackgroundColor: ground,
    visualDensity: VisualDensity.standard,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 16, height: 1.4, color: ink),
      bodyLarge: TextStyle(fontSize: 17, color: ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48), shape: shape, textStyle: label)),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: shape,
            textStyle: label,
            backgroundColor: Colors.white,
            side: const BorderSide(color: blue))),
    textButtonTheme:
        TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(48, 44), textStyle: label)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: blue, width: 2)),
    ),
  );
}

void push(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

/// White card with a heading.
class Panel extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  const Panel({super.key, this.title, required this.children});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            if (title != null)
              Semantics(
                  header: true,
                  child: Text(title!, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700))),
            ...children,
          ],
        ),
      );
}

class SubHeading extends StatelessWidget {
  final String text;
  const SubHeading(this.text, {super.key});
  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: muted));
}

enum Tone { info, good, warn, bad }

class Notice extends StatelessWidget {
  final String text;
  final Tone tone;
  final Widget? action;
  const Notice(this.text, {super.key, this.tone = Tone.info, this.action});
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      Tone.info => (paleBlue, ink),
      Tone.good => (paleGreen, green),
      Tone.warn => (paleAmber, amber),
      Tone.bad => (paleRed, red),
    };
    return Semantics(
      liveRegion: tone != Tone.info,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
          Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w500)),
          ?action,
        ]),
      ),
    );
  }
}

/// A tap button that stays on or off.
class Pick extends StatelessWidget {
  final String label;
  final String? note;
  final bool on;
  final VoidCallback onTap;
  const Pick(this.label, {super.key, this.note, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: on,
        child: Material(
          color: on ? blue : Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(note == null ? 22 : 8),
              side: BorderSide(color: on ? blue : border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(label, style: TextStyle(color: on ? Colors.white : ink, fontWeight: FontWeight.w600)),
                    if (note != null)
                      Text(note!, style: TextStyle(fontSize: 14, color: on ? Colors.white : muted)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class Picks extends StatelessWidget {
  final List<Widget> children;
  const Picks({super.key, required this.children});

  /// Several choices from a list; tapping adds or removes a label.
  factory Picks.many(Iterable<String> all, List<String> chosen, void Function(String) toggle) =>
      Picks(children: [for (final x in all) Pick(x, on: chosen.contains(x), onTap: () => toggle(x))]);

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: children);
}

void toggleIn(List<String> list, String x) => list.contains(x) ? list.remove(x) : list.add(x);

/// Labelled text box that follows [value] when it is changed from outside.
class Field extends StatefulWidget {
  final String label, value;
  final ValueChanged<String> onChanged;
  final int lines;
  final TextInputType? keyboard;
  final int? maxLength;
  final String? hint;
  final bool warn;
  final VoidCallback? onLeave;
  final TextInputAction? action;
  const Field(this.label,
      {super.key,
      required this.value,
      required this.onChanged,
      this.lines = 1,
      this.keyboard,
      this.maxLength,
      this.hint,
      this.warn = false,
      this.onLeave,
      this.action});
  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  late final _text = TextEditingController(text: widget.value);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) widget.onLeave?.call();
    });
  }

  @override
  void didUpdateWidget(Field old) {
    super.didUpdateWidget(old);
    if (widget.value != _text.text) _text.text = widget.value;
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
          Text(widget.label, style: const TextStyle(fontSize: 15, color: muted)),
          TextField(
            controller: _text,
            focusNode: _focus,
            onChanged: widget.onChanged,
            minLines: widget.lines,
            maxLines: widget.lines == 1 ? 1 : 6,
            maxLength: widget.maxLength,
            keyboardType: widget.lines > 1 ? TextInputType.multiline : widget.keyboard,
            textInputAction: widget.action,
            decoration: InputDecoration(
              hintText: widget.hint,
              counterText: '',
              enabledBorder: widget.warn
                  ? OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFB36B00), width: 2))
                  : null,
            ),
          ),
        ]),
      );
}

/// Page frame: a white top bar, then one or two columns depending on the width.
class Page extends StatelessWidget {
  final String title;
  final String? subtitle, back;
  final List<Widget> actions, above, left, right;
  final bool showSaved;
  const Page(
      {super.key,
      required this.title,
      this.subtitle,
      this.back,
      this.actions = const [],
      this.above = const [],
      this.left = const [],
      this.right = const [],
      this.showSaved = false});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    Widget column(List<Widget> c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: c);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const TrialBanner(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: line))),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (back != null)
                  TextButton(onPressed: () => Navigator.of(context).maybePop(), child: Text('← $back')),
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Semantics(
                      header: true,
                      child: Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700))),
                  if (subtitle != null) Text(subtitle!, style: const TextStyle(color: muted)),
                ]),
                ...actions,
                if (showSaved && !app.saveFailed)
                  Text(app.saving ? 'Saving…' : 'Saved on this device',
                      style: const TextStyle(fontSize: 15, color: muted)),
              ],
            ),
          ),
          if (app.saveFailed)
            const Padding(
                padding: EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: Notice('The last change could not be saved on this device. Write it down before you close the app.',
                    tone: Tone.bad)),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                child: column([
                  ...above,
                  if (right.isEmpty)
                    Center(
                        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1040), child: column(left)))
                  else if (box.maxWidth >= 960)
                    Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 20, children: [
                      Expanded(child: column(left)),
                      Expanded(child: column(right)),
                    ])
                  else ...[...left, ...right],
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Stays on every screen until the encrypted database is in place.
class TrialBanner extends StatelessWidget {
  const TrialBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: paleAmber,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
        child: const Text('Test version: sample patients only. Records are not encrypted or backed up yet.',
            style: TextStyle(color: amber, fontSize: 15, fontWeight: FontWeight.w600)),
      );
}

class AllergyBadge extends StatelessWidget {
  final String text;
  const AllergyBadge(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: paleRed, borderRadius: BorderRadius.circular(8)),
        child: Text('Allergy: $text', style: const TextStyle(color: red, fontWeight: FontWeight.w700)),
      );
}

/// Asks before something is taken away. True only if the doctor says yes.
Future<bool> confirmRemove(BuildContext context, String title, String detail, {String yes = 'Delete', String no = 'Keep'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(no)),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: red),
              onPressed: () => Navigator.pop(context, true),
              child: Text(yes)),
        ],
      ),
    ) ??
    false;
