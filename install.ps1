# xServer agent installer (Windows) - https://github.com/Mohamad-AlSayed/xserver-install
#
#   & ([scriptblock]::Create((iwr -UseBasicParsing https://raw.githubusercontent.com/Mohamad-AlSayed/xserver-install/main/install.ps1).Content)) <install-code>
#
# The agent is downloaded from the xServer platform, and runs ONLY if its SHA-256 is in agents.sha256 here -
# a list kept outside the platform, so a tampered download (or a compromised platform) can't install anything.
# Later updates are checked by the agent itself against the xServer signing key.
param([string]$Code, [string]$Base = 'https://xserver.cv')
$ErrorActionPreference = 'Stop'
$List = 'https://raw.githubusercontent.com/Mohamad-AlSayed/xserver-install/main/agents.sha256'
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  throw 'Please run PowerShell as Administrator.'
}
if ($Code -notmatch '^xse_[a-f0-9]{32}$') { throw 'Give the install code from xServer > Add server.' }
if ($Base -notmatch '^https://[A-Za-z0-9.-]+$') { throw 'The platform address must be https://<name>.' }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$f = Join-Path $env:TEMP 'xserver-agent.exe'
Write-Host 'Downloading xServer agent...'
Invoke-WebRequest -UseBasicParsing "$Base/dl/xserver-agent-windows-amd64.exe" -OutFile $f
$sums = (Invoke-WebRequest -UseBasicParsing $List).Content -split "`n"
$sum = (Get-FileHash -Algorithm SHA256 -LiteralPath $f).Hash.ToLower()
$hit = $sums | Where-Object { $_ -match "^$sum  xserver-agent-windows-amd64\.exe( |$)" } | Select-Object -First 1
if (-not $hit) {
  Remove-Item $f -ErrorAction SilentlyContinue
  throw "STOP: this agent ($sum) is not a signed xServer release. Nothing was installed."
}
Write-Host "Checked: a signed xServer release ($(($hit -split ' ')[3]))."
& $f enroll $Base $Code
if ($LASTEXITCODE -ne 0) { throw 'Enrollment failed.' }
& $f install
Remove-Item $f -ErrorAction SilentlyContinue
Write-Host ''
Write-Host 'Done. This server will appear in xServer in a few seconds.'
