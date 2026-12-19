# Clinic Assistant

> **Disclaimer:** a test version for made-up patients only. It is not medical advice, and a registered doctor must check everything. Older versions of this code contain C-DAC medicine names that may be used and shared only within India. Read the full [disclaimer](DISCLAIMER.md).

A Windows app for one general physician in India: patient records, step-by-step diagnosis with Claude, and prescriptions
as a PDF locked with the patient's date of birth.

**Test version. Use made-up patients only: records are not encrypted or backed up yet.**

- `clinic_app/`: the app (Flutter). See its README
- `clinic_server/`: holds the Claude key and talks to Claude. See its README
- `installer/`: makes the Windows setup file. Build the app and the server, then run `installer/build_installer.ps1` (needs Inno Setup).
  The setup offers to download Microsoft Visual C++ if it is missing, opens the file only if Microsoft signed it, and works offline with its own copy

Keys, access codes and patient records must never be put in this repository.

## Updates

Installed apps look for a new version on a separate public page, https://github.com/mjaffry01/clinic-assistant-releases, which holds only setup files.
Pushing code here updates nobody. To publish a version, commit, then run:

    .\installer\release.ps1 -Version 1.3.0 -Notes "What changed, in plain words"

It tests, builds, signs and publishes. `-Draft` stops before publishing.
The signing key is in `.clinic_release` in the Windows user folder. Keep a copy somewhere safe and never put it on GitHub. If it is lost, every computer needs one update by hand.

## Medicine list

About 9,000 more medicine names come from C-DAC and may be shared only within India, so they are not here or in the setup.
Give each clinic `medicine-list/ClinicAssistantMedicineList.txt` by hand. They put it in Downloads and tap **Add the list** in Settings. The app keeps it through updates. Some tests need this file.
