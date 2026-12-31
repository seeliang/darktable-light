# Run by install.cmd and undo.cmd: finds Python 3, then runs apply.py.
# Without Python on this computer it offers to download the small official one into
# the .python folder here. Nothing is installed in Windows.
param([switch]$Undo, [switch]$Yes, [string]$Config, [string]$Only)

$version = '3.13.11'
$sha256 = '1ec066fb61ba5e8c73e29e048cd07c26850f74585e3a116005135b31b8004890'
$repo = Split-Path -Parent $PSScriptRoot
$own = Join-Path $repo '.python'

# Windows marks downloaded files and asks before it starts one. You have just agreed for this
# folder's installer, so don't ask again for these two
Unblock-File (Join-Path $repo 'install.cmd'), (Join-Path $repo 'undo.cmd') -ErrorAction SilentlyContinue

function Test-Python($cmd) {
  # the python.exe that Windows ships only opens the Store, so really run something
  try { $out = & $cmd[0] @($cmd | Select-Object -Skip 1) -c 'import sys, sqlite3; print(sys.version_info >= (3, 8))' 2>$null } catch { return $false }
  return "$out".Trim() -eq 'True'
}

$python = $null
foreach ($cmd in @(@("$own\python.exe"), @('py', '-3'), @('python'), @('python3'))) {
  if (Test-Python $cmd) { $python = $cmd; break }
}
if (-not $python) {
  Write-Host "This needs Python, which isn't on this computer."
  Write-Host "It can download the small official version from python.org (11 MB) into:"
  Write-Host "  $own"
  Write-Host "Nothing is installed in Windows. You can delete that folder afterwards."
  if (-not $Yes -and (Read-Host 'Download it? [Y/n]') -match '^\s*n') { Write-Host 'Nothing was changed.'; exit 1 }
  $zip = Join-Path ([IO.Path]::GetTempPath()) "darktable-light-python-$PID.zip"
  try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -UseBasicParsing "https://www.python.org/ftp/python/$version/python-$version-embed-amd64.zip" -OutFile $zip -ErrorAction Stop
    if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $sha256) { throw 'the download is damaged' }
    Expand-Archive $zip $own -Force -ErrorAction Stop
  } catch {
    Write-Host "Couldn't get Python: $($_.Exception.Message)"
    Write-Host 'Nothing was changed. You can also install Python from python.org and try again.'
    exit 1
  } finally { Remove-Item $zip -ErrorAction SilentlyContinue }
  $python = @("$own\python.exe")
  if (-not (Test-Python $python)) { Write-Host "The downloaded Python doesn't run. Nothing was changed."; exit 1 }
}

$options = @('-B', (Join-Path $PSScriptRoot 'apply.py'))
if ($Config) { $options += $Config }
if ($Only) { $options += @('--only', $Only) }
if ($Undo) { $options += '--undo' }
& $python[0] @($python | Select-Object -Skip 1) @options
exit $LASTEXITCODE
