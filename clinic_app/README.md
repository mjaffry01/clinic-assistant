# Clinic assistant

Flutter app for one general physician: patient records and NMC-format prescriptions, working offline.

**Test version. Sample patients only.** Records are kept unencrypted (`TrialStore` in `lib/store.dart`). Before any
real patient is entered, that class must be replaced by encrypted SQLite, with backup. The PIN lock (`lib/lock.dart`) only
hides the screen; it does not protect the saved files.

## Run it in a browser

    flutter build web --no-web-resources-cdn
    python -m http.server 8123 --bind 127.0.0.1 --directory build/web

Then open http://localhost:8123. Run the tests with `flutter test`.

## Build the Windows app

    flutter build windows

The app is `build/windows/x64/runner/Release/clinic_app.exe`; it needs the other files in that folder. Building needs
Visual Studio's C++ tools and Windows Developer Mode. If a first build fails, delete `build/windows` before retrying.

## Where things are

- `lib/rules.dart`: fixed safety rules (allergy clash, vitals typing mistakes, dose wording, what blocks printing)
- `lib/regulatory.dart`: the India drug regulatory alert: what is prohibited, restricted or unclear, and how a medicine is matched.
  `lib/banned.dart` holds the prohibited combinations, read from the Gazette notifications of 2018, 2019, 2024 and 2026.
  Last read on 19 December 2026 (`rulesCheckedOn`). New notifications must be added by hand: see cdsco.gov.in, Notifications.
  Not covered: recalls, safety advisories, court orders after November 2021, and some old rules about whole classes of
  medicines, such as vitamins with painkillers. **Draft until the doctor has checked it.**
- `lib/guide.dart`: benefit, trade-off, adult doses and daily limits of about 35 medicines, each with its source. Mostly US
  prescribing labels and the NHS, read on 19 December 2026 (`guideCheckedOn`), not Indian labels. **Draft until the doctor has checked it.**
- `lib/rx_checks.dart`: daily dose, the same ingredient twice, and a short list of interactions. The doctor can keep any of them
- `lib/references.dart`: reference pages for diagnoses, with ICMR's Standard Treatment Workflows first
- `lib/generics.dart`: names and strengths from the government's Jan Aushadhi list (31 December 2025). No doses.
- `lib/drug_codes.dart`: more generic names, from Common Drug Codes for India (C-DAC, 15 December 2026, CC BY 4.0). Keep the
  credit and the licence notes at its top. The licence is for use within India. No doses.
- `lib/search.dart`: everyday words, such as "liver tonic", and the medicine names they find. **Draft until the doctor approves it.**
- `lib/seed.dart`: starting medicines, templates, complaints, diet and exercise text, and the exercise videos. **Drafts until the doctor approves them.**
- `lib/screens/allergy.dart`: the allergy details. The groups and the warnings are in `lib/rules.dart`
- `lib/assistant.dart`: what the assistant is sent and how its replies are read
  The diagnosis goes in steps: questions and examination, diagnosis so far, tests that prove it, then treatment. Answers
  and test results are saved on the visit (`answers`, `results`) and sent back each time the diagnosis is updated
- `lib/practice_assistant.dart`: the made-up practice replies, used until a server is connected in Settings
- `lib/claude_assistant.dart`: asks Claude through `../clinic_server`, which holds the API key. Never put the key in the app
- `lib/store.dart`: where records are saved
- `lib/screens/`: today, register, patient, visit, prescription preview, settings, medicine guide, template editor.
  Every earlier copy of a template is kept in `templateHistory`; a visit keeps its own copy of the wording
- `lib/pdf.dart`: the A4 PDF. It uses pictures of the on-screen text because the PDF library cannot join Hindi letters.
- `lib/pdf_lock.dart`: the PDF password (AES-128). Shared and sent PDFs open with the patient's date of birth, DDMMYYYY.
  A date of birth can be guessed, so this is light protection
- `lib/send_io.dart`: opens the patient's WhatsApp chat with the PDF on the clipboard; the doctor pastes it and presses Send.
  Sending without that needs a WhatsApp Business account. Locked copies in the temp folder are deleted after a day, at the next send
- `lib/screens/paper_part.dart`: right-click on a line of the prescription to change it or ask Claude about it
- `Visit.copies`: the prescription as it was each time it was printed, shared, sent or finished
- `stopFor` in `lib/rules.dart`: allergy clashes and India bans stop a medicine until the doctor writes a reason, which is printed

## Not built yet

Encrypted database (put off by choice on 19 Dec 2026), backup, laptop and tablet sync, report photos, a full interaction check (only the short
list in `lib/rx_checks.dart` is covered), children's doses, dictation, and using the assistant from a tablet (the server answers only its own computer). The Android build needs the Android SDK installed.
