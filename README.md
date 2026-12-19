# Command Palette (CmdPal) Unity Extension

## Overview
Command Palette extension for opening Unity Hub recent projects.[^1]

![Screenshot](docs/assets/Screenshot.png)

## Installation

### Requirements
- [PowerToys](https://learn.microsoft.com/en-us/windows/powertoys/) with Command Palette enabled
- Unity Hub 3 or 4 with recent projects history

> Unity Hub not required in background - extension launches editor directly.

### Microsoft Store

Get it from the [Microsoft Store](https://apps.microsoft.com/store/detail/app/9NVSJZ72LTZ3).

Tagged builds are also archived on [Releases](https://github.com/maoyeedy/CommandPaletteUnity/releases) as an internal snapshot; they are not a supported install path.

## Contributing and development

See [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md).

[^1]: Not affiliated with Unity Technologies. This extension uses local Unity Hub data only. Its writes touch nothing but Hub's own project list: adding the projects you pick, and removing the ones you remove.
