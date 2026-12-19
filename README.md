# Clinic Assistant

A Windows app for one general physician in India: patient records, step-by-step diagnosis with Claude, and prescriptions
as a PDF locked with the patient's date of birth.

**Test version. Use made-up patients only: records are not encrypted or backed up yet.**

- `clinic_app/`: the app (Flutter). See its README
- `clinic_server/`: holds the Claude key and talks to Claude. See its README
- `installer/`: makes the Windows setup file. Build the app and the server, then run `installer/build_installer.ps1` (needs Inno Setup).
  The setup offers to download Microsoft Visual C++ if it is missing, opens the file only if Microsoft signed it, and works offline with its own copy

Keys, access codes and patient records must never be put in this repository.
