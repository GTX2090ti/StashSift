# StashSift native build entry (README section 2.2).
# Step 1: run the L10n generated-artifact guard and the hardcoded-CN ledger guard,
#         and abort before hvigor on failure.
# Step 2: configure the same environment as README and run hvigor assembleHap.
#
# Every tool path is overridable; defaults match the author's workstation.
# Examples:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_hap.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_hap.ps1 `
#     -Python 'C:\Python312\python.exe' `
#     -JavaHome 'D:\DevEco Studio\jbr' `
#     -SdkHome 'D:\DevEco Studio\sdk' `
#     -HvigorJs 'D:\DevEco Studio\tools\hvigor\hvigor\bin\hvigor.js' `
#     -NodePath 'C:\Users\me\.hvigor\project_caches\<hash>\workspace\node_modules'
param(
    [string]$NodePath = $env:NODE_PATH,
    [string]$Python = '',
    [string]$JavaHome = 'D:\DevEco Studio\jbr',
    [string]$SdkHome = 'D:\DevEco Studio\sdk',
    [string]$HvigorJs = 'D:\DevEco Studio\tools\hvigor\hvigor\bin\hvigor.js'
)

$ErrorActionPreference = 'Stop'
$NativeDir = Split-Path -Parent $PSScriptRoot
Set-Location $NativeDir

# --- Resolve tools explicitly, with actionable messages naming what is missing ---
if ([string]::IsNullOrWhiteSpace($Python)) {
    foreach ($candidate in @('python', 'python3', 'py')) {
        $found = Get-Command $candidate -ErrorAction SilentlyContinue
        if ($null -ne $found) {
            $Python = $found.Source
            break
        }
    }
}
if ([string]::IsNullOrWhiteSpace($Python)) {
    Write-Host '[build_hap] ERROR: python not found (tried python, python3, py on PATH). Install Python or pass -Python <path-to-python.exe>.'
    exit 1
}
$pythonCmd = Get-Command $Python -ErrorAction SilentlyContinue
if ($null -ne $pythonCmd) {
    $Python = $pythonCmd.Source
}
if (-not (Test-Path -LiteralPath $Python)) {
    Write-Host "[build_hap] ERROR: python not found: $Python (pass -Python <path-to-python.exe>)."
    exit 1
}

$JavaExe = Join-Path $JavaHome 'bin\java.exe'
if (-not (Test-Path -LiteralPath $JavaExe)) {
    Write-Host "[build_hap] ERROR: java not found: $JavaExe (pass -JavaHome <dir containing bin\java.exe>)."
    exit 1
}
if (-not (Test-Path -LiteralPath $SdkHome)) {
    Write-Host "[build_hap] ERROR: HarmonyOS SDK not found: $SdkHome (pass -SdkHome <sdk-dir>)."
    exit 1
}
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
if ($null -eq $nodeCmd) {
    Write-Host '[build_hap] ERROR: node not found on PATH; install Node.js or add node.exe to PATH.'
    exit 1
}
if (-not (Test-Path -LiteralPath $HvigorJs)) {
    Write-Host "[build_hap] ERROR: hvigor.js not found: $HvigorJs (pass -HvigorJs <path-to-hvigor.js>)."
    exit 1
}

Write-Host "[build_hap] Step 1/2: L10n guard (python tools/check-l10n.py, Python=$Python)"
& $Python (Join-Path $PSScriptRoot 'check-l10n.py')
if ($LASTEXITCODE -ne 0) {
    Write-Host "[build_hap] L10n guard failed (exit $LASTEXITCODE); aborting before hvigor build."
    exit $LASTEXITCODE
}
Write-Host '[build_hap] L10n guard passed.'

Write-Host "[build_hap] Step 1/2: hardcoded-CN ledger guard (python tools/gen-hardcoded-cn-report.py --check, Python=$Python)"
& $Python (Join-Path $PSScriptRoot 'gen-hardcoded-cn-report.py') --check
if ($LASTEXITCODE -ne 0) {
    Write-Host "[build_hap] Hardcoded-CN ledger guard failed (exit $LASTEXITCODE); aborting before hvigor build."
    exit $LASTEXITCODE
}
Write-Host '[build_hap] Hardcoded-CN ledger guard passed.'

function Test-NodeModulesPath([string]$Path) {
    if ([string]::IsNullOrEmpty($Path)) {
        return $false
    }
    return Test-Path (Join-Path $Path '@ohos\hvigor-ohos-plugin')
}

if (-not (Test-NodeModulesPath $NodePath)) {
    $cachesRoot = Join-Path $env:USERPROFILE '.hvigor\project_caches'
    $NodePath = $null
    if (Test-Path $cachesRoot) {
        $candidate = Get-ChildItem -Path $cachesRoot -Directory |
            Sort-Object -Property LastWriteTime -Descending |
            ForEach-Object { Join-Path $_.FullName 'workspace\node_modules' } |
            Where-Object { Test-NodeModulesPath $_ } |
            Select-Object -First 1
        $NodePath = $candidate
    }
    if (-not (Test-NodeModulesPath $NodePath)) {
        Write-Host "[build_hap] ERROR: cannot find workspace/node_modules containing @ohos/hvigor-ohos-plugin under $cachesRoot; pass -NodePath or set NODE_PATH."
        exit 1
    }
}

$env:NODE_PATH = $NodePath
$env:HVIGOR_USER_HOME = Join-Path $NativeDir '.hvigor_home'
$env:JAVA_HOME = $JavaHome
$env:HOS_SDK_HOME = $SdkHome
$env:DEVECO_SDK_HOME = $SdkHome
$env:PATH = (Join-Path $JavaHome 'bin') + ';' + $env:PATH

Write-Host "[build_hap] Step 2/2: hvigor assembleHap (NODE_PATH=$env:NODE_PATH)"
& $nodeCmd.Source $HvigorJs assembleHap -p product=default -p buildMode=debug --no-daemon
exit $LASTEXITCODE
