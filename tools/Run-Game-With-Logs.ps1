[CmdletBinding()]
param(
    [Parameter()]
    [string]$GodotExe = "",

    [Parameter()]
    [string]$ProjectPath = "",

    [Parameter()]
    [string[]]$GodotArgs = @()
)

$ErrorActionPreference = "Stop"

# Resolve the project root from this script's location unless explicitly supplied.
$ProjectRoot = if ([string]::IsNullOrWhiteSpace($ProjectPath)) {
    Split-Path -Parent $PSScriptRoot
} else {
    (Resolve-Path -LiteralPath $ProjectPath).Path
}

$ProjectFile = Join-Path $ProjectRoot "project.godot"
if (-not (Test-Path -LiteralPath $ProjectFile -PathType Leaf)) {
    throw "project.godot was not found in '$ProjectRoot'. Use -ProjectPath to select the project folder."
}

# Find Godot automatically, or accept an explicit executable path.
if ([string]::IsNullOrWhiteSpace($GodotExe)) {
    $godotCommand = Get-Command "godot" -ErrorAction SilentlyContinue
    if (-not $godotCommand) {
        $godotCommand = Get-Command "godot4" -ErrorAction SilentlyContinue
    }
    if ($godotCommand) {
        $GodotExe = $godotCommand.Source
    }
}

if ([string]::IsNullOrWhiteSpace($GodotExe)) {
    Write-Host ""
    Write-Host "Godot executable was not found in PATH." -ForegroundColor Yellow
    $GodotExe = Read-Host "Enter the full path to Godot_v4.8-stable_win64.exe"
}

if (-not (Test-Path -LiteralPath $GodotExe -PathType Leaf)) {
    throw "Godot executable not found: '$GodotExe'."
}

$LogDirectory = Join-Path $ProjectRoot "logs"
New-Item -ItemType Directory -Path $LogDirectory -Force | Out-Null
$Timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$LogFile = Join-Path $LogDirectory "runtime-$Timestamp.log"

Write-Host ""
Write-Host "SUNDOWN WARDENS - DIAGNOSTIC LAUNCH" -ForegroundColor Cyan
Write-Host "Project: $ProjectRoot"
Write-Host "Godot:   $GodotExe"
Write-Host "Log:     $LogFile"
Write-Host ""
Write-Host "Play the game normally. When finished, close the game window." -ForegroundColor Green
Write-Host "The console output is being saved to the log." -ForegroundColor Green
Write-Host ""

$GodotOutput = @()
$GodotExitCode = 0

try {
    # Tee-Object preserves the live console output while writing the same output to disk.
    & $GodotExe --path $ProjectRoot --verbose @GodotArgs 2>&1 |
        ForEach-Object {
            $line = "$_"
            $GodotOutput += $line
            Write-Output $line
            Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8
        }

    $GodotExitCode = $LASTEXITCODE
} catch {
    $GodotExitCode = 1
    $failureLine = "LAUNCHER ERROR: $($_.Exception.Message)"
    $GodotOutput += $failureLine
    Add-Content -LiteralPath $LogFile -Value $failureLine -Encoding UTF8
    Write-Host $failureLine -ForegroundColor Red
}

$ErrorPattern = '(?i)(SCRIPT ERROR|SHADER ERROR|Parse Error|Parser Error|ERROR:|Invalid .* on a base object|Condition .* is true|Attempt to call)'
$ErrorLines = @($GodotOutput | Where-Object { $_ -match $ErrorPattern })

Write-Host ""
Write-Host "================ DIAGNOSTIC SUMMARY ================" -ForegroundColor Cyan
if ($ErrorLines.Count -gt 0) {
    Write-Host "Potential errors found: $($ErrorLines.Count)" -ForegroundColor Yellow
    $ErrorLines | Select-Object -Last 80 | ForEach-Object {
        Write-Host $_ -ForegroundColor Yellow
    }
} else {
    Write-Host "No matching error messages were detected in the captured output." -ForegroundColor Green
    Write-Host "This does not prove that every gameplay system is bug-free."
}

Write-Host ""
Write-Host "Exit code: $GodotExitCode"
Write-Host "Full log:  $LogFile"
Write-Host ""
Write-Host "Send this log file in the Sundown Wardens chat if you encounter a bug." -ForegroundColor Cyan

if ($GodotExitCode -ne 0) {
    exit $GodotExitCode
}
