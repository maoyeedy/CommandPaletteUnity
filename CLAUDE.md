# CLAUDE.md

Solo-developer repo: no human code review, but every merge still goes through the PR and CI gates below.

Command Palette extension: lists Unity Hub projects (`%APPDATA%\UnityHub\hub.db`, Hub 3 fallback `projects-v1.json`) and opens them in the Unity Editor. Out-of-process COM server, MSIX-packaged, trimmed/AOT.

Priorities: runs reliably, then easy to develop and maintain. Package size and dependency count are not concerns: prefer a maintained library over hand-written interop.

Read before acting: `docs/PRODUCT.md` (scope, UX), `docs/ROADMAP.md` (roadmap), `docs/DEPENDENCIES.md` (dependency, package, local-tool and hook-pin upgrades), `docs/TROUBLESHOOTING.md` (errors, known warnings).
Read only when the topic comes up: `docs/DEVELOPMENT.md` (setup, dev loop, doc map), `docs/PUBLISHING.md` (packaging, signing, Store).

## Commands

Use the `justfile`; `just` lists recipes.

- Each change: `just build`, `just test`; after shell bulk edits `just check` (Claude hooks only cover Edit/Write). Also run the narrowest topic check (`just docs-check` for docs, focused fixtures for hooks/scripts), and report any relevant check not run.
- After extension code edits: run `just register` automatically (do not ask first) so the live Command Palette session gets the change, and report whether it succeeded, failed, or Command Palette was not running. (`just register` already builds Debug x64 and reloads CmdPal, which immediately re-locks `bin/`, so do not run `just build` after it; it resets release-install settings while dev settings survive.)
- After a WindowsAppSDK/CsWinRT or packaging change: `just trim`, `just bundle`.
- New clone or new PC: `just doctor`.
- MSB3021/MSB3027 "locked by: Unity Extension for Command Palette" = extension is running: `just register` (replaces `just build`) or compile-check with `just build <other dir>`; never kill it.
- Tests cover `ProjectParser`, `ProjectScanner`, `HubDatabase`, `HubDataWatcher`, path shortening, and Hub install URI validation (the WAL test needs `pwsh`); UI and commands need a manual check in Command Palette after `just register`.
- Commit on a branch, not `master`. Before push or PR, review `git diff master...<branch>`, split unrelated changes, and get explicit approval for the exact branch. Owner same-repo non-draft PRs are armed for squash auto-merge and can merge as soon as strict required checks pass.
- Land changes through a PR; direct pushes to `master` are rejected. Do not merge, delete refs, or arm auto-merge as part of cleanup without separate approval.
- Push every branch you create, or delete it before ending the session. Local-only branches are invisible to CI and easily forgotten; run `just branches` to list any that exist. After a PR merges, delete the local branch (`delete_branch_on_merge` already prunes the remote).
- Handoffs record base/HEAD, worktree state, preserved refs, checks run and not run, and the next safe step. Never delete unmerged refs before review records an explicit decision for their content.

## Invariants

- CLSID: `[Guid]` in `UnityExtension.cs` == both `ClassId` entries in `Package.appxmanifest`.
- `just versions` passes (csproj and manifest versions agree); the tag build fails otherwise.
- Trim/AOT-safe code, no reflection unless an upstream API needs it; keep `sealed partial` where generators need it (including `IDisposable` -> `CsWinRT1028`).
- Package versions only in `Directory.Packages.props`; local tool versions in `.config/dotnet-tools.json`; `just pins` passes (shared packages <= PowerToys' pins).
- `ProjectParser` swallows exceptions and returns an empty list on failure.
- Settings and palette are separate windows: `CommandResult.Confirm` shows only in the palette, so settings actions confirm inline in their Adaptive Card.
- Hub data: the only writes are `hub.db` `projects` row inserts (`INSERT OR IGNORE` new projects) and deletes (one or all) via `HubDatabase`; nothing else under `%APPDATA%\UnityHub`. Never read `accounts.db`, never log or show raw project-record JSON.
- After any Hub data change, re-check `PRIVACY.md`, `docs/DEVELOPMENT.md`, and `docs/reference/unity/` against this invariant and `docs/PRODUCT.md`; privacy claims must cover reads as well as writes.
- Never run, require or bundle the Unity CLI (`unity`); `docs/reference/unity/cli.md` is reference only.
- Details pane metadata: use `DetailsTags` (`[new Tag(value)]`) for plain-text rows and `DetailsLink` only with a valid absolute `Uri` (avoids null-`Uri` WinRT marshaling issues).
- No Markdown under `UnityExtension/`.

## Maintenance contracts

These are required outcomes for maintenance changes, not claims that current scripts enforce them; open gaps are tracked in `docs/ROADMAP.md`.

- Keep locked/upstream skills and mirrored instruction files byte-for-byte; do not reformat or ASCII-normalize them. Locally authored skills remain editable.
- The removed Context7 CLI and Microsoft Learn CLI skills stay removed unless explicitly requested; the Context7 IDs below are documentation lookup data, not a skill requirement.
- `skills-lock.json` `computedHash` is the installed skills CLI's whole-folder hash, not only `SKILL.md`. After skill edits, explicitly verify folder hashes and canonical `.agents/skills` state in the main checkout; worktrees can lack ignored `.agents` state and report misleading results.
- Skill additions, removals and renames update `skills-lock.json`, hook exemptions, and every docs/`.github` reference in the same change; validate strict frontmatter and relative links. A green build alone does not prove lock integrity.
- When editing hooks, limit fixer exemptions to content intended to remain byte-for-byte and keep JSON/XML validation independent of `Test-Text` so NUL-containing/UTF-16 files are still validated. Prove changes with failing-before/passing-after fixtures.
- `vendor/PowerToys/` is a separate, parent-ignored Git checkout and reference only, never a build input. When changing vendor restore/cleanup, preserve unrelated tracked edits/deletions in that nested checkout and parse Git paths with NUL-delimited output, including root, nested and space-containing paths; test scripts in disposable repos, never the live checkout. Read `.claude/rules/vendor.md` before vendor work.

## Context7 IDs

Unpinned (track default branch); confirm API details against the installed package.

| Library | ID |
|---|---|
| Microsoft.CommandPalette.Extensions | `/websites/learn_microsoft_en-us_windows_powertoys`, source `/microsoft/powertoys` |
| Microsoft.WindowsAppSDK | `/microsoft/windowsappsdk` |
| WinUI 3 | `/microsoft/microsoft-ui-xaml` |
| Microsoft.Windows.CsWinRT | `/microsoft/cswinrt` |
| Microsoft.Windows.CsWin32 | `/microsoft/cswin32` |
| Microsoft.Data.Sqlite | `/dotnet/docs` (docs/standard/data/sqlite) |
| Shmuelie.WinRTServer | none; read its GitHub README |
| xUnit | `/websites/xunit_net`; not `/xunit/xunit/v3_3_0_1` (v3) |
| CSharpier | `/belav/csharpier` |
| MSIX / AppxManifest | `/microsoftdocs/msix-docs` |
| .NET SDK / dotnet CLI | `/dotnet/docs` |
