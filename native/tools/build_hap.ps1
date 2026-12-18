# StashSift native build entry (README section 2.2).
# Step 1: run the L10n generated-artifact guard and abort before hvigor on failure.
# Step 2: configure the same environment as README and run hvigor assembleHap.
param(
    [string]$NodePath = $env:NODE_PATH,
    [string]$JavaHome = 'D:\DevEco Studio\jbr',
    [string]$SdkHome = 'D:\DevEco Studio\sdk',
    [string]$HvigorJs = 'D:\DevEco Studio\tools\hvigor\hvigor\bin\hvigor.js'
)

$ErrorActionPreference = 'Stop'
$NativeDir = Split-Path -Parent $PSScriptRoot
Set-Location $NativeDir

Write-Host '[build_hap] Step 1/2: L10n guard (python tools/check-l10n.py)'
& python (Join-Path $PSScriptRoot 'check-l10n.py')
if ($LASTEXITCODE -ne 0) {
    Write-Host "[build_hap] L10n guard failed (exit $LASTEXITCODE); aborting before hvigor build."
    exit $LASTEXITCODE
}
Write-Host '[build_hap] L10n guard passed.'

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
        Write-Host "[build_hap] ERROR: cannot find workspace/node_modules containing @ohos/hvigor-ohos-plugin under $cachesRoot; set NODE_PATH."
        exit 1
    }
}

if (-not (Test-Path $HvigorJs)) {
    Write-Host "[build_hap] ERROR: hvigor.js not found: $HvigorJs"
    exit 1
}

$env:NODE_PATH = $NodePath
$env:HVIGOR_USER_HOME = Join-Path $NativeDir '.hvigor_home'
$env:JAVA_HOME = $JavaHome
$env:HOS_SDK_HOME = $SdkHome
$env:DEVECO_SDK_HOME = $SdkHome
$env:PATH = (Join-Path $JavaHome 'bin') + ';' + $env:PATH

Write-Host "[build_hap] Step 2/2: hvigor assembleHap (NODE_PATH=$env:NODE_PATH)"
& node $HvigorJs assembleHap -p product=default -p buildMode=debug --no-daemon
exit $LASTEXITCODE
