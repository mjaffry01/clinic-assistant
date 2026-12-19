# Clinic server

Holds the Claude API key and passes the clinic app's assistant requests to Claude. It answers only this computer.

## Use it

1. Open `clinic_server.exe`. The first time, it asks for your Claude API key.
2. Copy the address and access code it shows into the app: Settings, then Assistant.
3. Keep the window open while you use the assistant.

To change the key, run `clinic_server.exe --new-key`.

## Good to know

- The key and the access code are saved as plain text in `.clinic_server` in your Windows user folder. Do not share that folder.
- It prints only the time, the task and the amount used, never what was asked or answered.
- It allows 200 requests a day, counted from when it was opened. Also set a spending limit in the Claude Console.
- `lib/tasks.dart` holds the instructions given to Claude. The doctor should check them.

## Build and test

    dart compile exe bin/clinic_server.dart -o clinic_server.exe

The tests are in the app: `flutter test test/server_test.dart`. They use a stand-in for Claude, so they cost nothing.
