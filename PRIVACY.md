# Privacy Policy for Project Launcher for Unity

Project Launcher for Unity is a Microsoft PowerToys Command Palette extension for finding and opening local Unity projects.

## Data accessed by the app

The app reads Unity Hub's local project list from the user's Windows profile:

- `%APPDATA%\UnityHub\hub.db` (Unity Hub 4)
- `%APPDATA%\UnityHub\projects-v1.json` and `excludedProjectFolders.json` (Unity Hub 3, or until Unity Hub 4 has imported the list)

These files may contain local Unity project names, file paths and Hub tags.

## How data is used

The app uses this local Unity Hub project information only to display Unity projects in Command Palette and to launch the selected project in the Unity Editor.

## Data collection and transmission

Project Launcher for Unity does not collect, upload, sell, share, or transmit Unity project information to the developer or to any third party.

The app does not require a user account and does not include analytics, advertising, or telemetry.

## Local changes to Unity Hub data

Hub project rows are the only data the app changes, and only when you ask it to: adding the projects you pick (new rows only -- existing rows and their metadata are never modified) and removing a project from the list, or clearing the list entirely.

No project folder or editor setting is touched, and nothing else under `%APPDATA%\UnityHub` is written.

## Local app behavior

When a user selects a Unity project, the app launches the local Unity Editor installed on the user's device.

## Contact

For support, questions, or privacy-related requests, please use the project's GitHub repository:

https://github.com/Maoyeedy/CommandPaletteUnity
