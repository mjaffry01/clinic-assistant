import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';

import '../lock.dart';
import '../ui.dart';

/// Wraps the whole app. While locked it covers every screen and dialog, and the
/// work underneath stays as it was.
class LockGate extends StatefulWidget {
  final Widget child;
  const LockGate({super.key, required this.child});
  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  late final AppLock _lock = LockScope.read(context);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _lock.checkIdle());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _lock.checkIdle();

  bool _onKey(KeyEvent _) {
    final before = _lock.locked;
    _lock.used();
    return _lock.locked && !before; // the key that found the app idle goes nowhere
  }

  @override
  Widget build(BuildContext context) {
    final locked = LockScope.of(context).locked;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _lock.used(),
      onPointerHover: (_) => _lock.used(),
      onPointerSignal: (_) => _lock.used(),
      child: Stack(children: [
        ExcludeFocus(
            excluding: locked,
            child: ExcludeSemantics(excluding: locked, child: IgnorePointer(ignoring: locked, child: widget.child))),
        if (locked) Positioned.fill(child: Overlay.wrap(child: const FocusScope(child: LockScreen()))),
      ]),
    );
  }
}

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  var _secret = '';
  var _recovering = false;

  /// Set once the recovery code was right; then a new PIN is chosen.
  var _choosing = false;
  var _busy = false;
  String? _message;
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _submit() async {
    final lock = LockScope.read(context);
    if (_busy || _secret.trim().isEmpty) return;
    setState(() => _busy = true);
    final r = _recovering ? await lock.checkRecovery(_secret) : await lock.unlock(_secret.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      _secret = '';
      _message = r == UnlockResult.wrong ? 'That is not right. Please try again.' : null;
      _choosing = _recovering && r == UnlockResult.ok;
    });
    if (lock.waitLeft > Duration.zero) {
      _tick?.cancel();
      _tick = Timer.periodic(const Duration(seconds: 1), (t) {
        if (lock.waitLeft == Duration.zero) t.cancel();
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = LockScope.of(context);
    final wait = lock.waitLeft;
    final waiting = wait > Duration.zero;
    if (waiting && _tick == null) {
      // The wait was already running when the app opened.
      _tick = Timer.periodic(const Duration(seconds: 1), (t) {
        if (lock.waitLeft == Duration.zero) t.cancel();
        if (mounted) setState(() {});
      });
    }
    final seconds = wait.inSeconds + 1;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Panel(
              title: _choosing ? 'Choose a new PIN' : 'Clinic assistant is locked',
              children: _choosing
                  ? [NewPinForm(onSaved: () {})]
                  : [
                      if (waiting)
                        Notice('Too many wrong tries. Try again in ${seconds > 90 ? '${(seconds / 60).ceil()} minutes' : '$seconds seconds'}.',
                            tone: Tone.bad)
                      else if (_message != null)
                        Notice(_message!, tone: Tone.bad),
                      SecretField(_recovering ? 'Recovery code' : '6-digit PIN',
                          key: ValueKey(_recovering),
                          value: _secret,
                          pin: !_recovering,
                          autofocus: true,
                          onChanged: (x) => setState(() => _secret = x),
                          onSubmit: _submit),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            onPressed: waiting || _busy ? null : _submit,
                            child: Text(_busy ? 'Checking…' : _recovering ? 'Continue' : 'Unlock')),
                      ),
                      TextButton(
                          onPressed: () => setState(() {
                                _recovering = !_recovering;
                                _secret = '';
                                _message = null;
                              }),
                          child: Text(_recovering ? 'Use my PIN' : 'I forgot my PIN')),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A hidden PIN box, or a plain one for the recovery code.
class SecretField extends StatefulWidget {
  final String label, value;
  final bool pin, autofocus;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmit;
  const SecretField(this.label,
      {super.key,
      required this.value,
      required this.onChanged,
      this.pin = true,
      this.autofocus = false,
      this.onSubmit});
  @override
  State<SecretField> createState() => _SecretFieldState();
}

class _SecretFieldState extends State<SecretField> {
  late final _text = TextEditingController(text: widget.value);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    // The covered screen may still hold the focus, and then autofocus alone does nothing.
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(SecretField old) {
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
            obscureText: widget.pin,
            enableSuggestions: false,
            autocorrect: false,
            keyboardType: widget.pin ? TextInputType.number : TextInputType.visiblePassword,
            inputFormatters: [
              if (widget.pin) FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(widget.pin ? 6 : 24),
            ],
            style: const TextStyle(fontSize: 20, letterSpacing: 2),
            onChanged: widget.onChanged,
            onSubmitted: (_) {
              widget.onSubmit?.call();
              _focus.requestFocus();
            },
          ),
        ]),
      );
}

/// Picks a PIN, shows the recovery code, and saves only after the doctor says it is written down.
class NewPinForm extends StatefulWidget {
  final VoidCallback onSaved;
  const NewPinForm({super.key, required this.onSaved});
  @override
  State<NewPinForm> createState() => _NewPinFormState();
}

class _NewPinFormState extends State<NewPinForm> {
  var _pin = '', _again = '';
  String? _problem, _code;
  var _busy = false;

  void _next() => setState(() {
        _problem = AppLock.pinProblem(_pin) ?? (_pin == _again ? null : 'The two PINs are not the same.');
        if (_problem == null) _code = AppLock.newRecoveryCode();
      });

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await LockScope.read(context).setPin(_pin, _code!);
      if (mounted) widget.onSaved();
    } catch (e) {
      debugPrint('Could not save the PIN: ${e.runtimeType}');
      if (mounted) {
        setState(() {
          _busy = false;
          _problem = 'The PIN could not be saved. Nothing was changed.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: _code == null
            ? [
                SecretField('New 6-digit PIN', value: _pin, autofocus: true, onChanged: (x) => _pin = x),
                SecretField('The same PIN again', value: _again, onChanged: (x) => _again = x, onSubmit: _next),
                if (_problem != null) Notice(_problem!, tone: Tone.bad),
                FilledButton(onPressed: _next, child: const Text('Next')),
              ]
            : [
                const Text('Write this recovery code on paper and keep it somewhere safe, away from this device. '
                    'You need it if you forget the PIN. It is shown only once.'),
                SelectableText(_code!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 1)),
                if (_problem != null) Notice(_problem!, tone: Tone.bad),
                FilledButton(
                    onPressed: _busy ? null : _save,
                    child: Text(_busy ? 'Saving…' : 'I have written it down')),
              ],
      );
}

/// Asks for the current PIN. Returns true only when it was right.
Future<bool> confirmPin(BuildContext context) async =>
    await showDialog<bool>(context: context, builder: (_) => const _ConfirmPin()) ?? false;

class _ConfirmPin extends StatefulWidget {
  const _ConfirmPin();
  @override
  State<_ConfirmPin> createState() => _ConfirmPinState();
}

class _ConfirmPinState extends State<_ConfirmPin> {
  var _pin = '';
  String? _problem;

  Future<void> _check() async {
    final lock = LockScope.read(context);
    final r = await lock.checkPin(_pin);
    if (!mounted) return;
    if (r == UnlockResult.ok) return Navigator.pop(context, true);
    setState(() {
      _pin = '';
      _problem = lock.waitLeft > Duration.zero
          ? 'Too many wrong tries. Wait ${lock.waitLeft.inSeconds + 1} seconds, then try again.'
          : 'That is not right. Please try again.';
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Enter your current PIN'),
        content: Column(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
          SecretField('6-digit PIN', value: _pin, autofocus: true, onChanged: (x) => _pin = x, onSubmit: _check),
          if (_problem != null) Notice(_problem!, tone: Tone.bad),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: _check, child: const Text('Continue')),
        ],
      );
}

/// The app lock section in Settings.
class LockPanel extends StatelessWidget {
  const LockPanel({super.key});

  Future<void> _choose(BuildContext context) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Choose a PIN'),
          content: SizedBox(
              width: 380,
              child: SingleChildScrollView(child: NewPinForm(onSaved: () => Navigator.pop(context)))),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final lock = LockScope.of(context);
    return Panel(title: 'App lock', children: [
      Text(lock.enabled
          ? 'The PIN is on. The app locks when it opens and after ${AppLock.idleLimit.inMinutes} minutes without use.'
          : 'No PIN is set, so anyone who opens this device can see the records.'),
      const Text('The PIN hides the screen. It does not encrypt the saved records.', style: TextStyle(color: muted)),
      if (!lock.enabled)
        FilledButton(onPressed: () => _choose(context), child: const Text('Set a PIN'))
      else
        Picks(children: [
          FilledButton(onPressed: lock.lockNow, child: const Text('Lock now')),
          OutlinedButton(
              onPressed: () async {
                if (await confirmPin(context) && context.mounted) await _choose(context);
              },
              child: const Text('Change PIN')),
          TextButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                if (!await confirmPin(context)) return;
                try {
                  await lock.turnOff();
                } catch (_) {
                  messenger.showSnackBar(const SnackBar(content: Text('The PIN could not be turned off.')));
                }
              },
              child: const Text('Turn off', style: TextStyle(color: red))),
        ]),
    ]);
  }
}
