<#
.SYNOPSIS
  For each git repo under C:\apps (excluding .cursor, _devops): snapshot dirty tree,
  merge origin default branch, rewrite to a single commit, force-push if origin exists.
#>
param(
  [string]$AppsRoot = 'C:\apps',
  [string]$LogFile = 'C:\apps\_devops\squash-run.log'
)

$ErrorActionPreference = 'Continue'
$exclude = @('.cursor', '_devops', 'cursor-global-rules')

# Ensure commits can be created (orphan commit fails without identity)
if (-not (git config --global user.email 2>$null)) {
  git config --global user.email 'ergod@users.noreply.github.com'
}
if (-not (git config --global user.name 2>$null)) {
  git config --global user.name 'gilalmogy'
}

function Write-Log($msg) {
  $line = "$(Get-Date -Format o) $msg"
  Add-Content -Path $LogFile -Value $line -Encoding UTF8
  Write-Host $line
}

Set-Content -Path $LogFile -Value "--- Invoke-SquashAllApps $(Get-Date -Format o) ---" -Encoding UTF8

$dirs = Get-ChildItem -Path $AppsRoot -Directory | Where-Object { $exclude -notcontains $_.Name }
foreach ($d in $dirs) {
  $git = Join-Path $d.FullName '.git'
  if (-not (Test-Path $git)) { continue }

  $name = $d.Name
  Write-Log "======== $name ========"
  Push-Location $d.FullName
  try {
    $origin = git remote get-url origin 2>$null
    if ($origin) {
      git fetch origin 2>&1 | ForEach-Object { Write-Log $_ }
    }

    # Snapshot working tree (first commit uses Initial import message)
    $hadHead = [bool](git rev-parse HEAD 2>$null)
    $porcelain = git status --porcelain 2>$null
    if ($porcelain) {
      git add -A 2>&1 | ForEach-Object { Write-Log $_ }
      if ($hadHead) {
        git commit -m "chore: snapshot working tree before single-commit rewrite" 2>&1 | ForEach-Object { Write-Log $_ }
      } else {
        git commit -m "Initial import: $name" 2>&1 | ForEach-Object { Write-Log $_ }
      }
    }

    if (-not (git rev-parse HEAD 2>$null)) {
      Write-Log "SKIP: no commits and nothing to commit (empty repo)."
      continue
    }

    # Resolve default branch (prefer origin/HEAD)
    $def = $null
    $sym = git symbolic-ref refs/remotes/origin/HEAD 2>$null
    if ($sym) {
      $def = $sym -replace 'refs/remotes/origin/', ''
    }
    if (-not $def) {
      if (git rev-parse --verify origin/main 2>$null) { $def = 'main' }
      elseif (git rev-parse --verify origin/master 2>$null) { $def = 'master' }
    }
    if (-not $def) {
      $def = git branch --show-current
    }

    $cur = git branch --show-current
    if (-not $cur) { Write-Log "SKIP: detached HEAD"; continue }

    # Move to default branch and merge current work + remote
    if ($cur -ne $def) {
      git checkout $def 2>&1 | ForEach-Object { Write-Log $_ }
      if ($LASTEXITCODE -ne 0) {
        git checkout -B $def "origin/$def" 2>&1 | ForEach-Object { Write-Log $_ }
      }
      git merge "$cur" -m "merge: integrate branch before single-commit rewrite" --no-edit 2>&1 | ForEach-Object { Write-Log $_ }
      if ($LASTEXITCODE -ne 0) {
        Write-Log "ERROR: merge failed for $name (resolve manually). Skipping squash."
        git merge --abort 2>$null
        continue
      }
    }

    if ($origin -and (git rev-parse --verify "origin/$def" 2>$null)) {
      git merge "origin/$def" -m "merge: sync origin before single-commit rewrite" --no-edit 2>&1 | ForEach-Object { Write-Log $_ }
      if ($LASTEXITCODE -ne 0) {
        Write-Log "ERROR: merge origin/$def failed for $name. Skipping squash."
        git merge --abort 2>$null
        continue
      }
    }

    $msg = "Repository snapshot: consolidated single commit ($name)"

    git checkout --orphan __squash_orphan__ 2>&1 | ForEach-Object { Write-Log $_ }
    git reset 2>&1 | ForEach-Object { Write-Log $_ }
    git add -A 2>&1 | ForEach-Object { Write-Log $_ }
    git commit -m $msg 2>&1 | ForEach-Object { Write-Log $_ }
    if ($LASTEXITCODE -ne 0) {
      Write-Log "ERROR: orphan commit failed for $name"
      continue
    }

    git branch -D $def 2>&1 | ForEach-Object { Write-Log $_ }
    git branch -m $def 2>&1 | ForEach-Object { Write-Log $_ }

    $cnt = git rev-list --count HEAD 2>$null
    Write-Log "Commits on $def : $cnt"

    if ($origin) {
      git push origin $def --force-with-lease 2>&1 | ForEach-Object { Write-Log $_ }
    } else {
      Write-Log "No origin; local single commit only."
    }
  } catch {
    Write-Log "EXCEPTION: $($_.Exception.Message)"
  } finally {
    Pop-Location
  }
}

Write-Log "Done."
