# Run from any directory. Uses only the separate workflow-test Android app.
[CmdletBinding()]
param([string]$DeviceId = 'R3CM90KZQCM')
$ErrorActionPreference = 'Stop'
$frontendPath = Join-Path (Split-Path $PSScriptRoot -Parent) 'frontend'
$applicationId = 'com.example.top_coffee_pos.workflowtest'
$previousApplicationId = $env:ORG_GRADLE_PROJECT_POS_APPLICATION_ID

function Invoke-Checked {
    param([string]$Program, [string[]]$Arguments)
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program failed with exit code $LASTEXITCODE." }
}

Push-Location $frontendPath
try {
    foreach ($program in @('flutter', 'adb')) {
        if (-not (Get-Command $program -ErrorAction SilentlyContinue)) {
            throw "$program is not available in PATH."
        }
    }
    $deviceState = & adb -s $DeviceId get-state 2>&1
    if ($LASTEXITCODE -ne 0 -or "$deviceState".Trim() -ne 'device') {
        throw 'Connect and unlock the phone, then accept USB debugging before rerunning.'
    }
    Invoke-Checked 'flutter' @('analyze')
    Invoke-Checked 'flutter' @('test')
    $env:ORG_GRADLE_PROJECT_POS_APPLICATION_ID = $applicationId
    Invoke-Checked 'flutter' @('build', 'apk', '--debug', '--dart-define=FLAVOR=dev', '--dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1')
    $apkPath = Join-Path $frontendPath 'build\app\outputs\flutter-apk\app-debug.apk'
    if (-not (Test-Path -LiteralPath $apkPath)) { throw 'Built APK was not found.' }
    Invoke-Checked 'adb' @('-s', $DeviceId, 'reverse', 'tcp:8000', 'tcp:8000')
    Invoke-Checked 'adb' @('-s', $DeviceId, 'install', '-r', $apkPath)
    Invoke-Checked 'adb' @('-s', $DeviceId, 'shell', 'monkey', '-p', $applicationId, '1')
    Write-Host 'Workflow test app opened. Keep the original backend server running on port 8000.'
} finally {
    if ($null -eq $previousApplicationId) {
        Remove-Item Env:\ORG_GRADLE_PROJECT_POS_APPLICATION_ID -ErrorAction SilentlyContinue
    } else {
        $env:ORG_GRADLE_PROJECT_POS_APPLICATION_ID = $previousApplicationId
    }
    Pop-Location
}
