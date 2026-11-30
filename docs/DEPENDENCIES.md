# Dependencies

How to update NuGet packages, local tools, the git hook tools and the Windows SDK.

## Order

NuGet first (affects compilation), then local tools, then the hook tool pins. All package versions
live in `Directory.Packages.props`.

Never touch the app's own `<Version>`, `<AssemblyVersion>`, `<FileVersion>` or the manifest
`Identity Version` -- that is "Version bump" in [PUBLISHING.md](PUBLISHING.md#version-bump) -- nor
`rollForward` values in `dotnet-tools.json`.

```bash
dotnet package list --outdated --project UnityExtension/UnityExtension.csproj
dotnet package update <PackageId>@<version> --project UnityExtension/UnityExtension.csproj
dotnet tool update --local csharpier   # --local is required, else the global manifest is updated
dotnet tool update --local dotnet-outdated-tool   # and any other tool in dotnet-tools.json
dotnet tool restore
# actionlint/gitleaks: bump the constants in .githooks/pins.ps1, then `just doctor` and `just check`
```

`dotnet package update` takes an exact version but rewrites `Directory.Packages.props` formatting
(it drops blank lines and the trailing newline), so check `git diff` and restore them.
`dotnet tool run dotnet-outdated` (`--upgrade --version-lock Minor --exclude <Id>`) is the
alternative for bulk upgrades; it does not know about PowerToys' pins, so never accept its result
unreviewed.

## Rules

- The extension runs inside PowerToys (`just pins` checks this). Keep
  `Microsoft.CommandPalette.Extensions`, `Microsoft.WindowsAppSDK` and `Microsoft.Windows.CsWinRT`
  (runtime-shared) at or below the versions in `Directory.Packages.props` of the
  [latest PowerToys release](https://github.com/microsoft/PowerToys/releases/latest), not PowerToys
  `main` (which runs ahead of what users have). No prerelease versions. The `PowerToys pins`
  workflow runs this check on PRs that touch packages, and weekly in strict mode, where it also
  fails when PowerToys has moved ahead (run this procedure).
- `Microsoft.Windows.SDK.BuildTools` and `Microsoft.Windows.CsWin32` are build-time only and may go
  higher than PowerToys' pins. When the latest NuGet version sits above a runtime-shared pin, use
  the pin.
- An outdated-package hint for a newer `Microsoft.WindowsAppSDK` is a compatibility check, not an
  automatic upgrade.
- `Microsoft.WindowsAppSDK` and `Microsoft.Windows.CsWinRT` must stay mutually compatible, or
  AOT/trim can break.
- `Microsoft.CommandPalette.Extensions` is date-versioned; bump only when targeting a newer
  PowerToys release. After the bump, look up the API changes (Learn or Context7), build, and
  re-check the `sealed partial` classes (`InvokableCommand`, `ListPage`, `IExtension` host),
  `CommandResult` usage and the CLSID link to `Package.appxmanifest`.
- `Shmuelie.WinRTServer`: do not bump a major without testing in PowerToys.
- Hook tool pins: bump a pin only together with the installed binary, never downward.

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

`just build`, `just check`, `just pins`, and `just trim` when WindowsAppSDK or CsWinRT changed.
Run `just bundle` too: publish-profile and runtime-pack problems only surface there. Warnings that
may appear: [TROUBLESHOOTING.md](TROUBLESHOOTING.md#known-warnings).

Loading the result in Command Palette (`just register`) is the only check that proves runtime
compatibility; say when it was not done. If an upgrade breaks the build, pin one step back and say
why.
