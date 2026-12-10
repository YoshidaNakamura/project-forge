<#
.SYNOPSIS
  Release gates for a Project Forge build, in one command, on the build machine.
  Runs the gates, exports the web demo and the Windows exe, verifies the packs,
  prints SHA-256 hashes, then STOPS. It never runs butler and never pushes.

.DESCRIPTION
  Windows PowerShell 5.1. ASCII only on purpose (5.1 reads a file without a BOM
  as ANSI; this file has no non-ASCII character, so it needs none).

  What it does, in order:
    1. Preflight: Godot, git, Git Bash, Python found; no Godot or ProjectForge
       process already running (the windowed gates and the exit gate need the
       machine to themselves).
    2. git fetch origin <Ref>; resolve it to one commit (origin/<Ref> first,
       then <Ref> as given, so a branch name or a commit id both work).
       -ExpectCommit, when given, must be a prefix of that commit.
    3. A detached git worktree at -WorktreeDir on that commit (created if
       missing; an existing one must be clean, then it is moved to the commit).
       The main checkout in -RepoDir is not touched.
    4. The gates (see -Set and -Only). Every gate writes its own log under
       build\gates\<label>\ in the worktree. A gate passes only on exit code 0
       AND its pass line in the log.
    5. Only when every blocking gate passed: the web template is checked
       (copied from -WebTemplateSource if missing), then exports "Web Demo",
       "Web Demo Music", "Windows Prototype", checks each output file is new,
       runs tools\verify_export.py (EXPORT_VERIFIED) and prints SHA-256.
    6. summary.txt with one line per gate, last line RELEASE_GATES PASSED or
       RELEASE_GATES FAILED. Exit code 0 / 1 (2 = could not start).

  Leave the machine alone while it runs: the windowed gates open a small game
  window in the screen's corner and send their own keys and clicks.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\release_gates.ps1 -Ref claude/b98-candidate
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\release_gates.ps1 -Ref claude/b98-candidate -Set Remaining
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\release_gates.ps1 -Ref claude/b98-candidate -Only Mouse,ExitGate -NoExport
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\release_gates.ps1 -Ref claude/b98-candidate -DryRun
#>
[CmdletBinding()]
param(
  # Branch name or commit id to gate. Never hardcoded: other threads move it.
  [Parameter(Mandatory = $true)] [string] $Ref,
  # Optional: the commit id (or its first characters) you expect Ref to be.
  [string] $ExpectCommit = '',
  # The main clone (used for fetch and worktree only, not checked out).
  [string] $RepoDir = 'C:\Users\minhn\dev\project-forge',
  # Where the gated copy lives. build\ inside it holds logs and exports.
  [string] $WorktreeDir = 'C:\Users\minhn\dev\forge-wt-release',
  # Console build of Godot 4.7.1 (prints to the log; still opens windows).
  [string] $Godot = 'C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64_console.exe',
  # GUI build of Godot 4.7.1, used by the exit gate (tests\exit_errors_gate.sh).
  [string] $GodotGui = 'C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64.exe',
  [string] $GitBash = 'C:\Program Files\Git\bin\bash.exe',
  # Empty = <RepoDir>\.venv\Scripts\python.exe if it exists, else python on PATH.
  [string] $Python = '',
  # The self-built web template the Web presets point at (export_presets.cfg).
  [string] $WebTemplate = 'C:\Users\minhn\dev\godot-templates\forge-web-4.7.1-2d-nothreads-release.zip',
  # Where to copy the web template from when it is missing (the OneDrive copy).
  [string] $WebTemplateSource = '',
  # Full = every gate (use after any new commit); Remaining = only the gates
  # the HP had not run on 62bf006 (MOUSE_CERT x2, EXIT_GATE, RUN_CERT pad/vi/opening).
  [ValidateSet('Full', 'Remaining')] [string] $Set = 'Full',
  # Run only these gates (names as in the summary), e.g. -Only Mouse,ExitGate
  [string[]] $Only = @(),
  [switch] $NoExport,
  # Print the plan (commit, worktree, gate list) and stop before any gate.
  [switch] $DryRun,
  [int] $TimeoutMinutes = 25,
  # The commit the HP already gated (10/12): -Set Remaining is only enough on it.
  [string] $RemainingBase = '62bf006',
  # Name of the log folder; default <branch-or-ref>-<commit7>-<yyyyMMdd-HHmm>.
  [string] $Label = ''
)

$ErrorActionPreference = 'Continue'
# With -File, "-Only Mouse,ExitGate" arrives as one string: split on commas.
$Only = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
$script:Results = New-Object System.Collections.ArrayList
$Languages = @('vi', 'ja', 'zh_CN', 'es', 'fr', 'de', 'pt_BR', 'ru')

function Say([string] $Text) { Write-Host $Text }
function Die([string] $Text) {
  Write-Host ('RELEASE_GATES CANNOT START: ' + $Text) -ForegroundColor Red
  exit 2
}

# Run a native command, return @{ Code; Text } with stdout+stderr as one string.
function Invoke-Capture([string] $Exe, [string[]] $ArgList, [string] $Dir) {
  $old = Get-Location
  if ($Dir) { Set-Location -LiteralPath $Dir }
  try {
    $lines = & $Exe @ArgList 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
  } finally { Set-Location -LiteralPath $old }
  return @{ Code = $code; Text = ($lines -join "`n") }
}

function Quote-Arg([string] $A) {
  if ($A -match '[\s"]') { return '"' + ($A -replace '"', '\"') + '"' }
  return $A
}

# Run one gate as a child process with a timeout. Logs go to <LogDir>\<Name>.log.
# Passes on exit code 0 and, when $Marker is given, a log line containing it.
function Invoke-Gate {
  param(
    [string] $Name, [string] $Exe, [string[]] $ArgList, [string] $Marker,
    [bool] $Blocking = $true, [string] $Note = ''
  )
  $out = Join-Path $script:LogDir ($Name + '.out.txt')
  $err = Join-Path $script:LogDir ($Name + '.err.txt')
  $log = Join-Path $script:LogDir ($Name + '.log')
  $argString = ($ArgList | ForEach-Object { Quote-Arg $_ }) -join ' '
  Say ('--- ' + $Name + ': ' + (Split-Path -Leaf $Exe) + ' ' + $argString)
  $t0 = Get-Date
  $status = 'FAIL'
  $why = ''
  try {
    $p = Start-Process -FilePath $Exe -ArgumentList $argString -WorkingDirectory $script:WT `
      -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    $null = $p.Handle  # PowerShell 5.1: without this ExitCode can come back empty
    if (-not $p.WaitForExit($TimeoutMinutes * 60 * 1000)) {
      # The whole tree: bash or the console wrapper may have started a Godot window.
      & taskkill.exe /T /F /PID $p.Id 2>&1 | Out-Null
      Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
      $why = 'timeout after ' + $TimeoutMinutes + ' min'
    } else {
      $p.WaitForExit()
      $code = $p.ExitCode
      $text = ''
      if (Test-Path -LiteralPath $out) { $text += [IO.File]::ReadAllText($out) }
      if (Test-Path -LiteralPath $err) { $text += "`n" + [IO.File]::ReadAllText($err) }
      $hasMarker = ($Marker -eq '') -or ($text.Contains($Marker))
      if ($code -eq 0 -and $hasMarker) { $status = 'PASS' }
      elseif ($code -ne 0) { $why = 'exit ' + $code }
      else { $why = 'no "' + $Marker + '" line' }
    }
  } catch {
    $why = 'could not start: ' + $_.Exception.Message
  }
  # One log per gate: stdout then stderr.
  $joined = ''
  if (Test-Path -LiteralPath $out) { $joined += [IO.File]::ReadAllText($out) }
  if (Test-Path -LiteralPath $err) { $joined += "`n----- stderr -----`n" + [IO.File]::ReadAllText($err) }
  [IO.File]::WriteAllText($log, $joined)
  Remove-Item -LiteralPath $out, $err -ErrorAction SilentlyContinue
  $secs = [int]((Get-Date) - $t0).TotalSeconds
  if ($status -ne 'PASS' -and -not $Blocking) { $status = 'WARN' }
  $line = ('{0,-16} {1,-4} {2,5}s  {3}' -f $Name, $status, $secs, (($why + ' ' + $Note).Trim()))
  $color = 'Green'
  if ($status -eq 'FAIL') { $color = 'Red' } elseif ($status -eq 'WARN') { $color = 'Yellow' }
  Write-Host $line -ForegroundColor $color
  if ($status -ne 'PASS') {
    Get-Content -LiteralPath $log -ErrorAction SilentlyContinue |
      Select-String -Pattern 'FAIL|MISS|STUCK|ERROR|differing_pixels=[1-9]' | Select-Object -First 8 |
      ForEach-Object { Say ('    ' + $_.Line) }
  }
  [void]$script:Results.Add([pscustomobject]@{
    Name = $Name; Status = $status; Secs = $secs; Why = $why; Note = $Note; Blocking = $Blocking; Log = $log
  })
  return ($status -eq 'PASS')
}

function Record([string] $Name, [string] $Status, [string] $Why) {
  $blk = ($Status -eq 'FAIL')
  $line = ('{0,-16} {1,-4} {2,5}s  {3}' -f $Name, $Status, 0, $Why)
  $color = 'Green'
  if ($Status -eq 'FAIL') { $color = 'Red' } elseif ($Status -ne 'PASS') { $color = 'Yellow' }
  Write-Host $line -ForegroundColor $color
  [void]$script:Results.Add([pscustomobject]@{
    Name = $Name; Status = $Status; Secs = 0; Why = $Why; Note = ''; Blocking = $blk; Log = ''
  })
}

# ---------------------------------------------------------------- preflight
$git = Get-Command git -ErrorAction SilentlyContinue
if (-not $git) { Die 'git not found on PATH' }
if (-not (Test-Path -LiteralPath $Godot)) { Die ('Godot console exe not found: ' + $Godot) }
if (-not (Test-Path -LiteralPath (Join-Path $RepoDir '.git'))) { Die ('not a git clone: ' + $RepoDir) }
if ($Python -eq '') {
  $venvPy = Join-Path $RepoDir '.venv\Scripts\python.exe'
  if (Test-Path -LiteralPath $venvPy) { $Python = $venvPy } else { $Python = 'python' }
}
# The Windows Store alias "python" exists even with no Python: ask it for a version.
$pv = Invoke-Capture $Python @('--version') ''
if ($pv.Code -ne 0 -or $pv.Text -notmatch 'Python 3') { Die ('Python 3 not found: ' + $Python + ' (' + $pv.Text.Trim() + ')') }

$busy = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'Godot*' -or $_.ProcessName -like 'ProjectForge*' }
if ($busy -and -not $DryRun) {
  Die ('close these first (the gates need the machine to themselves): ' + (($busy | ForEach-Object { $_.ProcessName + ' #' + $_.Id }) -join ', '))
}

# ---------------------------------------------------------------- resolve the commit
Say ('Fetching ' + $Ref + ' in ' + $RepoDir + ' ...')
$f = Invoke-Capture 'git' @('-C', $RepoDir, 'fetch', 'origin', $Ref) ''
if ($f.Code -ne 0) { Say ('  (fetch of ' + $Ref + ' by name failed; trying it as a local ref or commit)') }
$sha = ''
foreach ($cand in @(('origin/' + $Ref), 'FETCH_HEAD', $Ref)) {
  if ($cand -eq 'FETCH_HEAD' -and $f.Code -ne 0) { continue }
  $r = Invoke-Capture 'git' @('-C', $RepoDir, 'rev-parse', '--verify', '--quiet', ($cand + '^{commit}')) ''
  if ($r.Code -eq 0 -and $r.Text.Trim() -ne '') { $sha = $r.Text.Trim(); break }
}
if ($sha -eq '') { Die ('cannot resolve ' + $Ref + ' to a commit') }
if ($ExpectCommit -ne '' -and -not $sha.StartsWith($ExpectCommit.ToLower())) {
  Die ('ref ' + $Ref + ' is ' + $sha + ', not the expected ' + $ExpectCommit)
}
$short = $sha.Substring(0, 7)
$subject = (Invoke-Capture 'git' @('-C', $RepoDir, 'log', '-1', '--format=%s', $sha) '').Text.Trim()
if ($Label -eq '') { $Label = (($Ref -replace '[^A-Za-z0-9._-]', '-') + '-' + $short + '-' + (Get-Date -Format 'yyyyMMdd-HHmm')) }

# ---------------------------------------------------------------- the gate list
# Name, script or kind, user args, pass line, blocking, in which sets.
$plan = @(
  @{ N = 'Import';         K = 'import' },
  @{ N = 'Suite';          K = 'godot'; Headless = $true; S = 'res://tests/run_tests.gd'; M = 'TESTS PASSED' },
  @{ N = 'Translations';   K = 'translations' },
  @{ N = 'CodeChecker';    K = 'python'; S = 'tools\test_check_completion_code.py'; M = 'CHECKER TESTS PASSED' },
  @{ N = 'Visual';         K = 'godot'; S = 'res://tools/visual_check.gd'; M = 'VISUAL_CHECK PASSED' },
  @{ N = 'VisualOpening';  K = 'godot'; S = 'res://tools/visual_check.gd'; U = @('--opening'); M = 'VISUAL_CHECK PASSED'; Soft = $true;
     Note = 'known: opening_lines picture is the old text until rebuilt with --update on this machine' },
  @{ N = 'RunCert';        K = 'godot'; S = 'res://tools/playtest_run.gd'; M = 'RUN_CERT PASSED' },
  @{ N = 'RunCertPad';     K = 'godot'; S = 'res://tools/playtest_run.gd'; U = @('--pad'); M = 'RUN_CERT PASSED'; R = $true },
  @{ N = 'RunCertVi';      K = 'godot'; S = 'res://tools/playtest_run.gd'; U = @('--lang=vi'); M = 'RUN_CERT PASSED'; R = $true },
  @{ N = 'RunCertOpening'; K = 'godot'; S = 'res://tools/playtest_run.gd'; U = @('--opening'); M = 'RUN_CERT PASSED'; R = $true },
  @{ N = 'RunCertReload';  K = 'godot'; S = 'res://tools/playtest_run.gd'; U = @('--reload'); M = 'RUN_CERT PASSED' },
  @{ N = 'Walk';           K = 'godot'; S = 'res://tools/playtest_walk.gd'; M = 'WALK_AUDIT PASSED' },
  @{ N = 'WalkOpening';    K = 'godot'; S = 'res://tools/playtest_walk.gd'; U = @('--opening'); M = 'WALK_AUDIT PASSED' },
  @{ N = 'Mouse';          K = 'godot'; S = 'res://tools/playtest_mouse.gd'; M = 'MOUSE_CERT PASSED'; R = $true },
  @{ N = 'MouseOpening';   K = 'godot'; S = 'res://tools/playtest_mouse.gd'; U = @('--opening'); M = 'MOUSE_CERT PASSED'; R = $true },
  @{ N = 'ExitGate';       K = 'exitgate'; R = $true }
)
$selected = @()
foreach ($g in $plan) {
  $take = $true
  if ($g.K -eq 'import') { $take = $true }  # a fresh worktree has no import cache
  elseif ($Only.Count -gt 0) { $take = ($Only -contains $g.N) }
  elseif ($Set -eq 'Remaining') { $take = ($g.K -eq 'import') -or ($g.R -eq $true) }
  if ($take) { $selected += $g }
}
if ($Only.Count -gt 0) {
  foreach ($o in $Only) {
    if (-not ($plan | Where-Object { $_.N -eq $o })) { Die ('unknown gate in -Only: ' + $o + ' (names: ' + (($plan | ForEach-Object { $_.N }) -join ', ') + ')') }
  }
}
$needBash = ($selected | Where-Object { $_.K -eq 'exitgate' })
if ($needBash) {
  if (-not (Test-Path -LiteralPath $GitBash)) { Die ('Git Bash not found (needed by ExitGate): ' + $GitBash) }
  if (-not (Test-Path -LiteralPath $GodotGui)) { Die ('Godot GUI exe not found (needed by ExitGate): ' + $GodotGui) }
}

Say ''
Say ('Ref      : ' + $Ref)
Say ('Commit   : ' + $sha + '  ' + $subject)
Say ('Worktree : ' + $WorktreeDir)
Say ('Gates    : ' + (($selected | ForEach-Object { $_.N }) -join ', '))
if ($NoExport -or $Only.Count -gt 0) { Say 'Export   : skipped (-NoExport or -Only)' } else { Say 'Export   : Web Demo, Web Demo Music, Windows Prototype, then verify_export.py' }
Say 'Butler   : NEVER run by this script. Push stays a separate step after Minh says go.'
if ($DryRun) { Say ''; Say 'DRY RUN: nothing run.'; exit 0 }

# ---------------------------------------------------------------- worktree
if (-not (Test-Path -LiteralPath $WorktreeDir)) {
  $w = Invoke-Capture 'git' @('-C', $RepoDir, 'worktree', 'add', '--detach', $WorktreeDir, $sha) ''
  if ($w.Code -ne 0) { Die ('git worktree add failed: ' + $w.Text) }
} else {
  # Only a linked worktree of RepoDir whose top is exactly WorktreeDir: a folder
  # inside the main clone (or the clone itself) must never be detached.
  $wtFull = (Resolve-Path -LiteralPath $WorktreeDir).Path.TrimEnd('\', '/')
  $repoFull = (Resolve-Path -LiteralPath $RepoDir).Path.TrimEnd('\', '/')
  $top = Invoke-Capture 'git' @('-C', $WorktreeDir, 'rev-parse', '--show-toplevel') ''
  $topFull = ''
  if ($top.Code -eq 0) { $topFull = (Resolve-Path -LiteralPath $top.Text.Trim()).Path.TrimEnd('\', '/') }
  $listed = (Invoke-Capture 'git' @('-C', $RepoDir, 'worktree', 'list', '--porcelain') '').Text -split "`n" |
    Where-Object { $_ -like 'worktree *' } |
    ForEach-Object { (Resolve-Path -LiteralPath $_.Substring(9).Trim() -ErrorAction SilentlyContinue).Path } |
    Where-Object { $_ } | ForEach-Object { $_.TrimEnd('\', '/') }
  if ($topFull -ne $wtFull -or $wtFull -eq $repoFull -or -not ($listed -contains $wtFull)) {
    Die ($WorktreeDir + ' exists but is not a separate git worktree of ' + $RepoDir + '; pick another -WorktreeDir')
  }
  $st = Invoke-Capture 'git' @('-C', $WorktreeDir, 'status', '--porcelain', '--untracked-files=no') ''
  if ($st.Text.Trim() -ne '') { Die ($WorktreeDir + ' has uncommitted changes; not touching it:' + "`n" + $st.Text) }
  $co = Invoke-Capture 'git' @('-C', $WorktreeDir, 'checkout', '--detach', $sha) ''
  if ($co.Code -ne 0) { Die ('checkout in worktree failed: ' + $co.Text) }
}
$head = (Invoke-Capture 'git' @('-C', $WorktreeDir, 'rev-parse', 'HEAD') '').Text.Trim()
if ($head -ne $sha) { Die ('worktree HEAD is ' + $head + ', expected ' + $sha) }
$script:WT = (Resolve-Path -LiteralPath $WorktreeDir).Path
$script:LogDir = Join-Path $script:WT ('build\gates\' + $Label)
New-Item -ItemType Directory -Force -Path $script:LogDir | Out-Null
$started = Get-Date
Say ('Logs     : ' + $script:LogDir)
Say ''

# ---------------------------------------------------------------- gates
foreach ($g in $selected) {
  $soft = ($g.Soft -eq $true)
  $note = ''
  if ($g.Note) { $note = $g.Note }
  switch ($g.K) {
    'import' {
      # Twice: after re-cut CJK fonts arrive, the first import can leave a stale
      # cache and the ja glyph test then fails (lesson of 10/12).
      $ok = Invoke-Gate -Name 'Import' -Exe $Godot -ArgList @('--headless', '--path', '.', '--editor', '--quit') -Marker ''
      if ($ok) { [void](Invoke-Gate -Name 'Import2' -Exe $Godot -ArgList @('--headless', '--path', '.', '--editor', '--quit') -Marker '') }
    }
    'godot' {
      $a = @()
      if ($g.Headless) { $a += '--headless' }
      $a += @('--path', '.', '--script', $g.S)
      if ($g.U) { $a += '--'; $a += $g.U }
      [void](Invoke-Gate -Name $g.N -Exe $Godot -ArgList $a -Marker $g.M -Blocking (-not $soft) -Note $note)
    }
    'python' {
      [void](Invoke-Gate -Name $g.N -Exe $Python -ArgList @($g.S) -Marker $g.M)
    }
    'translations' {
      foreach ($l in $Languages) {
        [void](Invoke-Gate -Name ('Tr-' + $l) -Exe $Python -ArgList @('tools\check_translations.py', $l) -Marker ' 0 hard miss')
      }
    }
    'exitgate' {
      $guiPosix = '/' + $GodotGui.Substring(0, 1).ToLower() + ($GodotGui.Substring(2) -replace '\\', '/')
      $env:GODOT_GUI = $guiPosix
      Remove-Item Env:\OUT -ErrorAction SilentlyContinue
      [void](Invoke-Gate -Name 'ExitGate' -Exe $GitBash -ArgList @('tests/exit_errors_gate.sh', ('rel-' + $short)) -Marker 'EXIT_GATE PASS')
    }
  }
}

$blockingFail = @($script:Results | Where-Object { $_.Blocking -and $_.Status -ne 'PASS' })

# ---------------------------------------------------------------- export + verify
$hashes = @()
if ($Set -eq 'Remaining' -and -not $sha.StartsWith($RemainingBase)) {
  Record 'RemainingSet' 'WARN' ('-Set Remaining on ' + $short + ': the earlier HP gates ran on ' + $RemainingBase + ' only; run -Set Full for this commit')
}
if ($NoExport) {
  Record 'Export' 'SKIP' '-NoExport'
} elseif ($Only.Count -gt 0) {
  Record 'Export' 'SKIP' '-Only runs part of the gates; export needs -Set Full or -Set Remaining'
} elseif ($blockingFail.Count -gt 0) {
  Record 'Export' 'SKIP' ('not exported: ' + $blockingFail.Count + ' blocking gate(s) failed')
} else {
  $tplOk = $true
  if (-not (Test-Path -LiteralPath $WebTemplate)) {
    if ($WebTemplateSource -ne '' -and (Test-Path -LiteralPath $WebTemplateSource)) {
      New-Item -ItemType Directory -Force -Path (Split-Path -Parent $WebTemplate) | Out-Null
      Copy-Item -LiteralPath $WebTemplateSource -Destination $WebTemplate
      Say ('Copied web template from ' + $WebTemplateSource)
    } else {
      $tplOk = $false
      Record 'WebTemplate' 'FAIL' ('missing ' + $WebTemplate + '; pass -WebTemplateSource <the OneDrive copy of forge-web-4.7.1-2d-nothreads-release.zip>')
    }
  }
  if ($tplOk) {
    $exports = @(
      @{ N = 'ExportWebDemo';  P = 'Web Demo';          O = 'build\web_demo\index.html'; Check = 'build\web_demo\index.pck' },
      # The music preset is a resources-only pack: --export-pack, never --export-release
      # (a release export would write a whole web page named music.pck; SESSION-LOG c863a18).
      @{ N = 'ExportWebMusic'; P = 'Web Demo Music';    O = 'build\web_demo\music.pck';  Check = 'build\web_demo\music.pck'; Pack = $true },
      @{ N = 'ExportWindows';  P = 'Windows Prototype'; O = 'build\windows\ProjectForge.exe'; Check = 'build\windows\ProjectForge.exe' }
    )
    $exportOk = $true
    foreach ($e in $exports) {
      $outDir = Split-Path -Parent (Join-Path $script:WT $e.O)
      New-Item -ItemType Directory -Force -Path $outDir | Out-Null
      $before = Get-Date
      $mode = '--export-release'
      if ($e.Pack) { $mode = '--export-pack' }
      $ok = Invoke-Gate -Name $e.N -Exe $Godot -ArgList @('--headless', '--path', '.', $mode, $e.P, ($e.O -replace '\\', '/')) -Marker ''
      # A wrong preset name exits quietly: the file must exist and be new.
      $file = Join-Path $script:WT $e.Check
      $fresh = (Test-Path -LiteralPath $file) -and ((Get-Item -LiteralPath $file).LastWriteTime -ge $before.AddSeconds(-2))
      if ($ok -and -not $fresh) {
        $last = $script:Results[$script:Results.Count - 1]
        $last.Status = 'FAIL'; $last.Why = ('no new ' + $e.Check)
        Write-Host ('    ' + $e.N + ': no new ' + $e.Check + ' (wrong preset name or export error)') -ForegroundColor Red
        $ok = $false
      }
      if (-not $ok) { $exportOk = $false }
    }
    if ($exportOk) {
      [void](Invoke-Gate -Name 'VerifyExport' -Exe $Python -ArgList @('tools\verify_export.py', 'build\web_demo\index.pck', 'build\windows\ProjectForge.exe') -Marker 'EXPORT_VERIFIED')
      foreach ($h in @('build\web_demo\index.pck', 'build\web_demo\music.pck', 'build\web_demo\index.wasm', 'build\windows\ProjectForge.exe')) {
        $hp = Join-Path $script:WT $h
        if (Test-Path -LiteralPath $hp) {
          $fh = Get-FileHash -Algorithm SHA256 -LiteralPath $hp
          $hashes += ('{0}  {1}  {2} bytes' -f $fh.Hash.ToLower(), $h, (Get-Item -LiteralPath $hp).Length)
        }
      }
    }
  }
}

# ---------------------------------------------------------------- summary
$allFail = @($script:Results | Where-Object { $_.Blocking -and $_.Status -eq 'FAIL' })
$warn = @($script:Results | Where-Object { $_.Status -eq 'WARN' })
$mins = [int]((Get-Date) - $started).TotalMinutes
$sum = New-Object System.Collections.ArrayList
[void]$sum.Add('RELEASE GATES  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm') + '  (' + $mins + ' min)')
[void]$sum.Add('ref ' + $Ref + '  commit ' + $sha + '  ' + $subject)
[void]$sum.Add('machine ' + $env:COMPUTERNAME + '  godot ' + $Godot)
[void]$sum.Add('')
foreach ($r in $script:Results) {
  [void]$sum.Add(('{0,-16} {1,-4} {2,5}s  {3}' -f $r.Name, $r.Status, $r.Secs, (($r.Why + ' ' + $r.Note).Trim())))
}
if ($hashes.Count -gt 0) {
  [void]$sum.Add('')
  [void]$sum.Add('SHA-256 (for docs/store/builds.md):')
  foreach ($h in $hashes) { [void]$sum.Add('  ' + $h) }
}
[void]$sum.Add('')
if ($allFail.Count -eq 0 -and ($script:Results | Where-Object { $_.Status -eq 'SKIP' } | Measure-Object).Count -eq 0) {
  [void]$sum.Add('RELEASE_GATES PASSED (' + $warn.Count + ' warning(s))')
} elseif ($allFail.Count -eq 0) {
  [void]$sum.Add('RELEASE_GATES PASSED for the gates run; export skipped (' + $warn.Count + ' warning(s))')
} else {
  [void]$sum.Add('RELEASE_GATES FAILED: ' + (($allFail | ForEach-Object { $_.Name }) -join ', '))
}
[void]$sum.Add('STOPPED before butler. Nothing was pushed. Push only after Minh says go:')
[void]$sum.Add('  butler push "' + (Join-Path $script:WT 'build\web_demo') + '" gsmstudio/project-forge:html --userversion <N>')
$sumPath = Join-Path $script:LogDir 'summary.txt'
[IO.File]::WriteAllLines($sumPath, [string[]]$sum)
Say ''
$sum | ForEach-Object { Say $_ }
Say ('Summary: ' + $sumPath)
if ($allFail.Count -eq 0) { exit 0 } else { exit 1 }
