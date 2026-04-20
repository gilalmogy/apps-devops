<#
.SYNOPSIS
  Inventory all directories under c:\apps: git presence, origin, branch, commit count, dirty state, ahead/behind vs origin.
.EXAMPLE
  .\Inventory-Apps.ps1 -Root 'C:\apps' -OutJson 'C:\apps\_devops\inventory.json'
#>
param(
  [string]$Root = 'C:\apps',
  [string]$OutCsv,
  [string]$OutJson
)

$ErrorActionPreference = 'Continue'
$rows = [System.Collections.Generic.List[object]]::new()

Get-ChildItem -Path $Root -Directory -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object {
  $dir = $_.FullName
  $name = $_.Name
  $gitDir = Join-Path $dir '.git'
  $hasGit = Test-Path $gitDir
  $origin = $null
  $branch = $null
  $commits = $null
  $dirty = $null
  $aheadBehind = $null

  if ($hasGit) {
    Push-Location $dir
    try {
      $origin = git remote get-url origin 2>$null
      if (-not $origin) { $origin = '' }
      $branch = git branch --show-current 2>$null
      $commits = git rev-list --count HEAD 2>$null
      if (-not $commits) { $commits = '' }
      $st = git status --porcelain 2>$null
      $dirty = if ($st -and $st.Length -gt 0) { 'dirty' } else { 'clean' }

      if ($origin -and $branch) {
        git fetch origin --quiet 2>$null
        $ab = git rev-list --left-right --count "${branch}...origin/${branch}" 2>$null
        if ($ab) {
          $parts = $ab -split "`t"
          if ($parts.Count -ge 2) {
            $aheadBehind = "ahead=$($parts[0]);behind=$($parts[1])"
          }
        }
      }
    } finally {
      Pop-Location
    }
  }

  $rows.Add([PSCustomObject]@{
    Name      = $name
    Path      = $dir
    HasGit    = $hasGit
    Origin    = $origin
    Branch    = $branch
    Commits   = $commits
    Worktree  = $dirty
    SyncNote  = $aheadBehind
  })
}

$rows | Format-Table -AutoSize

if ($OutCsv) {
  $rows | Export-Csv -Path $OutCsv -NoTypeInformation -Encoding UTF8
  Write-Host "Wrote $OutCsv"
}
if ($OutJson) {
  $rows | ConvertTo-Json -Depth 5 | Set-Content -Path $OutJson -Encoding UTF8
  Write-Host "Wrote $OutJson"
}
