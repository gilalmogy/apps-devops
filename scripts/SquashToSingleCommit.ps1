<#
.SYNOPSIS
  Rewrite current branch history to a single commit (DESTRUCTIVE).
  Use only after backup and when force-push to origin is acceptable.
.NOTES
  Run from repo root. Requires clean worktree or stash first.
#>
$ErrorActionPreference = 'Stop'

Write-Host @'
WARNING: This will:
  - Create a new orphan commit with all current files
  - Replace your branch history locally
  - Require: git push --force-with-lease origin <branch>  (if already published)

Type YES to continue: 
'@ -NoNewline
$confirm = Read-Host
if ($confirm -ne 'YES') { Write-Host 'Aborted.'; exit 1 }

$branch = git branch --show-current
if (-not $branch) { throw 'Not on a branch.' }

$dirty = git status --porcelain
if ($dirty) {
  throw 'Worktree not clean. Commit or stash before running.'
}

$msg = Read-Host 'Single commit message'
if (-not $msg) { $msg = 'Initial import: consolidated history' }

git checkout --orphan __squash_tmp__
if ($LASTEXITCODE -ne 0) { throw 'orphan checkout failed' }

git add -A
git commit -m $msg
if ($LASTEXITCODE -ne 0) { throw 'commit failed' }

git branch -D $branch
git branch -m $branch

Write-Host "Done. Local branch '$branch' is now 1 commit."
Write-Host "If this branch exists on GitHub: git push --force-with-lease origin $branch"
