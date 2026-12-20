import 'dart:io';

/// Pastes what is on the clipboard into the chat box that already holds [text], and nowhere else. The text names the
/// patient, so a chat that was open before cannot get the PDF. It never presses Send.
/// False when no such box appears in time, such as when the number is not on WhatsApp.
Future<bool> pasteIntoChat(String text, {String app = 'WhatsApp*', int seconds = 25}) async {
  final r = await Process.run('powershell', ['-NoProfile', '-NonInteractive', '-STA', '-Command', _script],
      environment: {'CLINIC_TEXT': text, 'CLINIC_APP': app, 'CLINIC_WAIT': '$seconds'});
  return r.exitCode == 0;
}

// No double quotes in here: Windows would lose them on the command line.
const _script = r'''
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Windows.Forms
$ui = [Windows.Automation.AutomationElement]
$walk = [Windows.Automation.TreeWalker]::ControlViewWalker
$flat = { param($x) ([string]$x) -replace '\s+', '' }
$want = & $flat $env:CLINIC_TEXT
if (-not $want) { exit 1 }
$edit = New-Object Windows.Automation.PropertyCondition($ui::ControlTypeProperty, [Windows.Automation.ControlType]::Edit)
$all = [Windows.Automation.Condition]::TrueCondition
function Test-Draft($e) {
  $p = $null
  if ($e.TryGetCurrentPattern([Windows.Automation.TextPattern]::Pattern, [ref]$p)) {
    if ((& $flat $p.DocumentRange.GetText(5000)).Contains($want)) { return $true }
  }
  if ($e.TryGetCurrentPattern([Windows.Automation.ValuePattern]::Pattern, [ref]$p)) {
    if ((& $flat $p.Current.Value).Contains($want)) { return $true }
  }
  $false
}
$until = (Get-Date).AddSeconds([int]$env:CLINIC_WAIT)
while ((Get-Date) -lt $until) {
  try {
    foreach ($w in $ui::RootElement.FindAll('Children', $all)) {
      $name = (Get-Process -Id $w.Current.ProcessId -ErrorAction SilentlyContinue).ProcessName
      if ($name -notlike $env:CLINIC_APP) { continue }
      foreach ($box in $w.FindAll('Descendants', $edit)) {
        if (-not (Test-Draft $box)) { continue }
        $box.SetFocus()
        Start-Sleep -Milliseconds 400
        $now = $ui::FocusedElement
        if (-not (Test-Draft $now)) { continue }
        $top = $now
        while ($top -and -not $top.Equals($w) -and -not $top.Equals($ui::RootElement)) { $top = $walk.GetParent($top) }
        if (-not $top -or -not $top.Equals($w)) { continue }
        [Windows.Forms.SendKeys]::SendWait('^v')
        exit 0
      }
    }
  } catch { }
  Start-Sleep -Milliseconds 500
}
exit 3
''';
