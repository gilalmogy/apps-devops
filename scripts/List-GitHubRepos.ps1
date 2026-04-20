<#
.SYNOPSIS
  List all repos for the logged-in GitHub user (requires: gh auth login).
.EXAMPLE
  .\List-GitHubRepos.ps1
#>
$ErrorActionPreference = 'Stop'
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
  throw 'GitHub CLI (gh) not found. Install from https://cli.github.com/'
}
gh auth status 2>&1 | Out-Host
gh repo list --limit 200 --json name,description,url,defaultBranchRef,updatedAt --jq '.[] | [.name,.description,.url,.defaultBranchRef.name,.updatedAt] | @tsv'
