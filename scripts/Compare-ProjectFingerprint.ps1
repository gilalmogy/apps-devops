<#
.SYNOPSIS
  Compare two project folders by relative path + file size (ignores .git).
  Use to see if two differently named folders are the same tree.
.EXAMPLE
  .\Compare-ProjectFingerprint.ps1 -PathA 'C:\apps\Doomcraft' -PathB 'C:\apps\doomcraft 2'
#>
param(
  [Parameter(Mandatory)][string]$PathA,
  [Parameter(Mandatory)][string]$PathB
)

function Get-Fingerprint {
  param([string]$Root)
  if (-not (Test-Path $Root)) { throw "Missing: $Root" }
  $files = Get-ChildItem -Path $Root -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '\\\.git\\' } |
    Sort-Object FullName
  $lines = foreach ($f in $files) {
    $rel = $f.FullName.Substring($Root.Length).TrimStart('\')
    "${rel}|$($f.Length)"
  }
  $plain = $lines -join "`n"
  $hash = [System.Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($plain))
  @{
    FileCount = $files.Count
    Sha256Hex = ([BitConverter]::ToString($hash) -replace '-', '')
    SampleLines = $lines | Select-Object -First 5
  }
}

$a = Get-Fingerprint $PathA
$b = Get-Fingerprint $PathB

Write-Host "=== $PathA ==="
Write-Host "Files: $($a.FileCount)  SHA256: $($a.Sha256Hex)"
Write-Host "=== $PathB ==="
Write-Host "Files: $($b.FileCount)  SHA256: $($b.Sha256Hex)"
Write-Host "Match: $($a.Sha256Hex -eq $b.Sha256Hex)"
