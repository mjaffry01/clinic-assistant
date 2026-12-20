import 'dart:async';

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'lock.dart';
import 'medicine_list.dart';
import 'open_server_web.dart' if (dart.library.io) 'open_server_io.dart';
import 'screens/home.dart';
import 'screens/lock_screen.dart';
import 'store.dart';
import 'ui.dart';
import 'update_web.dart' if (dart.library.io) 'update_io.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await TrialStore.open();
  final state = AppState(store), lock = AppLock(store);
  await state.load();
  await lock.load();
  await loadMedicineList(state);
  startUpdates(state);
  unawaited(openServer());
  runApp(ClinicApp(state: state, lock: lock));
}

class ClinicApp extends StatelessWidget {
  final AppState state;
  final AppLock lock;
  const ClinicApp({super.key, required this.state, required this.lock});
  @override
  Widget build(BuildContext context) => AppScope(
        state: state,
        child: LockScope(
          lock: lock,
          child: MaterialApp(
            title: 'Clinic assistant',
            theme: appTheme(),
            debugShowCheckedModeBanner: false,
            builder: (_, child) => LockGate(child: child!),
            home: const HomeScreen(),
          ),
        ),
      );
}
