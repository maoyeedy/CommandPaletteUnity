# Dependencies

How to update NuGet packages, local tools, the git hook tools and the Windows SDK. Follow it when a
package, local tool or hook pin looks stale, when `just pins` or the `PowerToys pins` workflow
reports a mismatch, or before a release.

## Order

NuGet first (affects compilation), then local tools, then the hook tool pins, then validate. All
package versions live in `Directory.Packages.props`.

```bash
dotnet package list --outdated --project UnityExtension/UnityExtension.csproj
dotnet package update <PackageId>@<version> --project UnityExtension/UnityExtension.csproj
dotnet tool update --local csharpier   # --local is required, else the global manifest is updated
dotnet tool update --local dotnet-outdated-tool
dotnet tool restore
# actionlint/gitleaks: bump the constants in .githooks/pins.ps1, then `just doctor` and `just check`
```

`dotnet package update` accepts an exact version and is the per-package path. It rewrites the
formatting of `Directory.Packages.props` (drops blank lines and the trailing newline), so check
`git diff` and restore them. `dotnet tool run dotnet-outdated --upgrade --version-lock Minor
--exclude <PackageId>` does bulk upgrades; it does not know about the PowerToys pins below, so never
accept its result unreviewed.

Never touch `<Version>`, `<AssemblyVersion>`, `<FileVersion>` or the manifest `Identity Version`:
those are the extension's own version. Leave `rollForward` values in `dotnet-tools.json` alone.

## Rules

- The extension runs inside PowerToys (`just pins` checks this). Keep
  `Microsoft.CommandPalette.Extensions`, `Microsoft.WindowsAppSDK` and `Microsoft.Windows.CsWinRT`
  (runtime-shared) at or below the versions in `Directory.Packages.props` of the
  [latest PowerToys release](https://github.com/microsoft/PowerToys/releases/latest), not PowerToys
  `main` (which runs ahead of what users have). No prerelease versions. The `PowerToys pins`
  workflow runs this check on PRs that touch packages, and weekly in strict mode, where it also
  fails when PowerToys has moved ahead (follow this file).
- `Microsoft.Windows.SDK.BuildTools` and `Microsoft.Windows.CsWin32` are build-time only and may go
  above the pins.
- An outdated-package hint for a newer `Microsoft.WindowsAppSDK` is a compatibility check, not an
  automatic upgrade.
- `Microsoft.WindowsAppSDK` and `Microsoft.Windows.CsWinRT` must stay mutually compatible, or
  AOT/trim can break.
- `Microsoft.CommandPalette.Extensions` is date-versioned; bump only when targeting a newer
  PowerToys release. Afterwards look up what changed in its API (Learn docs, Context7, PowerToys
  release notes), then re-check the `sealed partial` classes the generator needs
  (`InvokableCommand`, `ListPage`, the `IExtension` host), every `CommandResult` use, and that the
  CLSID still matches both `ClassId` entries in `Package.appxmanifest`.
- `Shmuelie.WinRTServer`: no major bump without loading the result in PowerToys first.

## Windows SDK

The winget SDK version in [DEVELOPMENT.md](DEVELOPMENT.md#machine-setup) follows
`Microsoft.Windows.SDK.BuildTools` in `Directory.Packages.props`. The winget pin stops
`winget upgrade --all` from moving it.

- When BuildTools moves: `winget pin remove` the old pin, then update both SDK lines.
- A new base (e.g. `10.0.26100.x` to `10.0.27000.x`) also needs the `windows10.0.NNNNN` suffix of
  `TargetFramework` (no trailing `.0`: csharp-ls 0.28 rewrites the TFM without it, and a mismatch
  silently drops every NuGet reference) in both csproj files and `win-x64.pubxml`, and `MaxVersionTested` in `Package.appxmanifest`.
  Leave `MinVersion` and `Identity Version` alone.
- Remove side-by-side .NET SDKs nothing pins to, so `dotnet --list-sdks` stays clean.

## Validate

`just build`, `just check`, `just pins`. Run `just trim` whenever WindowsAppSDK or CsWinRT changed:
it is what catches trim/AOT regressions. Run `just bundle` too; packaging problems (publish
profiles, runtime packs) only show up there. Warnings that may appear:
[TROUBLESHOOTING.md](TROUBLESHOOTING.md#known-warnings).

If an upgrade breaks the build, pin one step back and say why. Loading the result in Command
Palette is the only check that proves runtime compatibility; say when it was not done.

## Report

Per change: name, old to new, and why anything was held back (PowerToys pin, prerelease). Then the
build results and any warnings worth knowing.
