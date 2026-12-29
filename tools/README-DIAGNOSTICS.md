# Sundown Wardens — runtime diagnostics (Windows)

This helper launches the project with Godot's verbose output and saves the console output to a timestamped log file.

## First use

1. Download/pull the latest `development` branch.
2. Open the project folder in File Explorer.
3. Right-click `tools/Run-Game-With-Logs.ps1` and choose **Run with PowerShell**.

If Windows asks which Godot executable to use, enter the full path to your Godot 4.8 executable, for example:

`C:\Games\Godot\Godot_v4.8-stable_win64.exe`

The launcher also works from PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Run-Game-With-Logs.ps1 -GodotExe "C:\Games\Godot\Godot_v4.8-stable_win64.exe"
```

If the `godot` or `godot4` command is already in PATH, the executable path can be omitted:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Run-Game-With-Logs.ps1
```

## Reproducing a bug

1. Start the game using the launcher.
2. Play until the problem occurs. Try to remember the exact actions that caused it.
3. Close the game normally.
4. Open the project's `logs` folder.
5. Attach the newest `runtime-YYYY-MM-DD_HH-mm-ss.log` file to the Sundown Wardens chat and describe what you clicked or built immediately before the error.

The launcher keeps the live console output visible and writes the same output to the log. It prints a short summary of lines that look like errors, but the complete log is the important diagnostic source.

## Important limitations

- This is a local diagnostic launcher, not a remote connection to your PC.
- It does not send logs automatically to ChatGPT or GitHub.
- It cannot detect visual problems or gameplay logic errors unless Godot prints a corresponding message.
- The GitHub Actions validation remains a separate import/startup check.
- Log files may contain local file paths. Review them before sharing if you prefer not to disclose those paths.
