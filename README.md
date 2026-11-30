# Command Palette (CmdPal) Unity Extension

## Overview
Command Palette extension for opening Unity Hub recent projects.[^1]

![Screenshot](docs/assets/Screenshot.png)

## Installation

### Requirements
- [PowerToys](https://learn.microsoft.com/en-us/windows/powertoys/) with Command Palette enabled
- Unity Hub 3 or 4 with recent projects history

> Unity Hub not required in background - extension launches editor directly.

### Recommended: Microsoft Store

Get it from the [Microsoft Store](https://apps.microsoft.com/store/detail/app/9NVSJZ72LTZ3).

### Via GitHub Releases

1. Remove any existing package:
   ```powershell
   Get-AppxPackage *CommandPalette-Unity* | Remove-AppxPackage
   ```
2. Download `Maoyeedy-MSIX-LocalDev.cer` and the `.msixbundle` from
   [Releases](https://github.com/maoyeedy/CommandPaletteUnity/releases).
3. Trust the release certificate. Installation fails without it, and importing needs an elevated
   PowerShell:
   ```powershell
   Import-Certificate -FilePath .\Maoyeedy-MSIX-LocalDev.cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople
   ```
4. Install the bundle:
   ```powershell
   Add-AppxPackage -Path .\UnityExtension_<version>_x64_arm64.msixbundle -ForceApplicationShutdown
   ```

## Contributing and development

See [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md).

[^1]: Not affiliated with Unity Technologies. This extension uses local Unity Hub data only. Its writes touch nothing but Hub's own project list: adding the projects you pick, and removing the ones you remove.
