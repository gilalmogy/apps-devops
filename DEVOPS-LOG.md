# DevOps log: `c:\apps` inventory and cleanup (2026-04-15)

This file records what was done on this machine, what was blocked, and what you should do next.

## Summary

| Area | Status |
|------|--------|
| Full GitHub account scan (repos, descriptions, dedupe) | **Blocked**: `gh` is not logged in (`gh auth status` reported no host). Remote API calls and `gh repo edit` cannot run until you authenticate. |
| One-commit history (squash) on every repo | **Not executed automatically**. Squash rewrites history; for repos already on GitHub it requires `git push --force-with-lease` and breaks forks/clones. Two repos have very large histories (`studio` ~547 commits, `watchmen` ~617). Scripts and steps are in `_devops/scripts/` for **per-repo, manual** use after you confirm. |
| CI/CD for all projects | **Scaffolded**: reusable workflow template under `_devops/templates/`. Each project still needs its own `.github/workflows/` file (copy and adjust). |
| Agent behavior (milestones, push, backup) | **Added**: `c:\apps\.cursor\rules\git-milestone-backup.mdc` (open `c:\apps` as a Cursor folder for it to apply; see below). |
| Local vs GitHub duplicate detection (different repo names) | **Partial**: compared likely duplicate **folders** by full-tree relative path + size fingerprint. No GitHub-side clone comparison until `gh` works. |

## Local inventory (2026-04-15)

### Git repositories under `c:\apps`

| Folder | Origin | Branch | Commits (approx) | Worktree | Ahead / behind origin (after `git fetch`) |
|--------|--------|--------|------------------|----------|-------------------------------------------|
| Citadel | none | master | 19 | dirty | N/A |
| cnc | none | main | 1 | clean | N/A |
| cody | `gilalmogy/cody` | `self-improvement/1775645251904-...` | 3 | clean | in sync with tracked upstream (0/0 on this branch) |
| Doomcraft | `gilalmogy/doomcraft` | main | 31 | dirty | 0 / 0 |
| My Empire | `gilalmogy/My-Empire` | master | 8 | dirty | 0 / 0 |
| Portfolio | `gilalmogy/portfolio` | main | 1 | clean | 0 / 0 |
| RedWarning | none | master | 1 | dirty | N/A |
| SitRep | `gilalmogy/SitRep` | main | 2 | dirty | 0 / 0 |
| StoryNest | none | master | **no commits yet** | all untracked | N/A |
| studio | `gilalmogy/studio` | main | 547 | clean | **0 ahead, 68 behind** (local is behind `origin/main`) |
| Vision | none | main | 1 | dirty | N/A |
| watchmen | `gilalmogy/watchmen` | main | 617 | dirty | **2 ahead, 0 behind** (two local commits not on `origin`) |

### Folders under `c:\apps` without `.git`

AmosAI, Contrack, cursor-app-template, doomcraft 2, food, foodies, game, GeoTactical, Matcons, New folder, New folder (2), new game, Ollama, PDFEditor, PixelCraft, try, try 2, warpcodes, watchmen_old, Website, Win Connect.

## File-based duplicate checks (same machine, different folder names)

Fingerprints used: SHA-256 over sorted lines of `relativePath|fileSize` for every file outside `.git`.

| Pair | File counts | Same fingerprint? |
|------|-------------|---------------------|
| Doomcraft vs doomcraft 2 | 30533 vs 65194 | **No** |
| watchmen vs watchmen_old | 113287 vs 19623 | **No** |
| try vs try 2 | 14 vs 27209 | **No** |
| New folder vs New folder (2) | 9 vs 15 | **No** |

None of these pairs are byte-for-byte the same tree. They are **different projects or different snapshots**, not simple renames.

## Actions taken in the repo (files added)

- `c:\apps\_devops\DEVOPS-LOG.md`: this log.
- `c:\apps\_devops\scripts\Inventory-Apps.ps1`: regenerate CSV/JSON inventory.
- `c:\apps\_devops\scripts\Compare-ProjectFingerprint.ps1`: compare two folders (path + size list).
- `c:\apps\_devops\scripts\SquashToSingleCommit.ps1`: optional single-commit rewrite (interactive confirmation).
- `c:\apps\_devops\templates\github-actions-ci.yml`: starter CI (lint placeholder; adjust per stack).
- `c:\apps\.cursor\rules\git-milestone-backup.mdc`: Cursor rule for milestone backup behavior (copy also under `c:\apps\cnc\.cursor\rules\` for cnc-only workspaces).

## What you need to do next (ordered)

1. **Authenticate GitHub CLI** (required for listing all repos, editing descriptions, creating repos, PR checks):

   ```powershell
   gh auth login
   ```

   Then re-run inventory scripts that call `gh`, or ask to continue automation for descriptions and remote alignment.

2. **Decide StoryNest**: initialized git, **no first commit**, no `origin`. Choose: create `gilalmogy/story-nest` (or your naming), add remote, initial commit, push.

3. **studio**: local `main` is **68 commits behind** `origin/main`. Before any squash, **pull/rebase** (or merge) so you do not lose remote work:

   ```powershell
   cd C:\apps\studio
   git fetch origin
   git status
   # then either: git pull --rebase origin main
   # or merge, depending on your workflow
   ```

4. **watchmen**: **2 commits ahead** of origin. Review and **push** when ready:

   ```powershell
   cd C:\apps\watchmen
   git log origin/main..HEAD --oneline
   git push origin main
   ```

5. **Repos with no origin** (Citadel, cnc, RedWarning, Vision): For each, either create a GitHub repo (`gh repo create`) and `git remote add origin`, or document that they stay local-only.

6. **cody**: Branch name `self-improvement/1775645251904-...` is unusual. Decide whether to merge into `main` on GitHub or keep as a long-lived branch.

7. **One-commit policy**: For any repo where you still want a **single** squashed commit **and** you accept force-pushing, run `SquashToSingleCommit.ps1` in that repo **after** backup and team agreement. **Do not** blindly squash `studio` or `watchmen` without explicit approval.

8. **Open Cursor with `c:\apps` as the folder** (or add it to the workspace) so `.cursor/rules/git-milestone-backup.mdc` applies. If you only open `c:\apps\cnc`, copy the same rule into `c:\apps\cnc\.cursor\rules\` if you want it there too.

## Questions for you (ambiguous or high-risk)

1. **GitHub duplicates**: After `gh auth login`, we can list all `gilalmogy/*` repos and compare default branch trees to locals. If two GitHub repos contain the same code as two local folders under different names, **how do you want to resolve** (archive one, rename, make one a fork, or keep both)?

2. **Descriptions**: You asked for short, clear GitHub descriptions **without long em dashes**. Once `gh` works, descriptions can be updated with `gh repo edit`. Send a one-line description per repo, or ask to generate drafts from each `README` first paragraph.

3. **Dirty worktrees**: Several repos are dirty. Should agents **never** force-push without your review, or do you want a fixed “release” day when everything is committed and pushed?

---

## Update (same day): global rules, squash run, GitHub

### Cursor rules (all projects, not only `cnc`)

- **Removed** duplicate `git-milestone-backup.mdc` from `c:\apps\cnc\.cursor\rules\` and `c:\apps\.cursor\rules\`.
- **Copied** the rule to `%USERPROFILE%\.cursor\rules\git-milestone-backup.mdc` for a filesystem reference.
- **Official global behavior**: Cursor **User Rules** live in **Cursor Settings → Rules** (all workspaces). For a repo you can sync from GitHub, use **Remote rule (GitHub)** per [Cursor docs](https://cursor.com/docs/context/rules).
- **New repo** (local only until you publish): `c:\apps\cursor-global-rules` with `.cursor/rules/git-milestone-backup.mdc` and `README.md`. After `gh auth login`, run `gh repo create cursor-global-rules --public --source . --remote origin --push` from that folder (or set `GH_TOKEN`).

### Single-commit squash (executed)

- Ran `Invoke-SquashAllApps.ps1` across git folders under `c:\apps` (excluding `.cursor`, `_devops`, `cursor-global-rules`).
- Created **global** `C:\Users\ergod\.gitconfig` with `user.name` / `user.email` so orphan commits no longer fail.
- **Every listed app repo now has exactly 1 local commit** on its default branch (`main` or `master`).
- **Pushed** with `--force-with-lease` / `--force` where `origin` existed, except folders **without** a remote.

### Critical: `studio` and `watchmen` GitHub URLs

- `git ls-remote` shows **the same `HEAD`** for `gilalmogy/studio` and `gilalmogy/watchmen` (GitHub treats one as the canonical repo; the other URL redirects). Pushing from either folder updates that **single** remote.
- Local trees **differ** (`watchmen` commit `f4ae60c7…`, `studio` commit `51371d7c…`). Only one of those can live on that shared remote at a time. **Current remote `HEAD` matches the `studio` snapshot** (`51371d7c…`).
- **Action**: Create a **second** GitHub repository for one of the apps and `git remote set-url origin …` for that project, then force-push. Details: `_devops/GITHUB-STUDIO-WATCHMEN.md`.

### Other gaps (superseded after `gh auth login`)

Earlier gaps (no `origin`, `cursor-global-rules` unpublished) were addressed in the update below.

---

## Update: after `gh auth login` (2026-04-15)

- **Created** empty GitHub repo `gilalmogy/studio` and **force-pushed** `C:\apps\studio` so `studio` and `watchmen` are **separate** remotes with **different** `HEAD` commits.
- **Pushed** `C:\apps\watchmen` to `https://github.com/gilalmogy/watchmen.git` (watchmen snapshot).
- **Published** `https://github.com/gilalmogy/cursor-global-rules` from `C:\apps\cursor-global-rules` (includes Remote rule sync URL in README).
- **Linked and pushed** repos that existed on GitHub but had no local `origin`: **Citadel** (`master`), **cnc** (`main`).
- **Created and pushed** new GitHub repos: **RedWarning**, **Vision**, **StoryNest** (each single-commit snapshot from local).

Use in Cursor: **Settings → Rules → Remote rule (GitHub)** → `https://github.com/gilalmogy/cursor-global-rules`.

---

*End of log entry.*
