[CmdletBinding(SupportsShouldProcess)]
param(
    # Build: extract the game's FX_R_Common_Tower_Loop_01, patch it for each variant and pack one container per variant.
    # Install/Uninstall: copy one variant into, or out of, the game's ~mods folder. Status: show what is installed.
    [ValidateSet('Build', 'Install', 'Uninstall', 'Status')]
    [string]$Mode = 'Build',
    # nobeam: the beam and its line sprites draw nothing. nofx: the whole looping effect draws nothing.
    # faint: the beam colours at 25 %. control: the game's package unchanged, packed the same way (a packaging check).
    [ValidateSet('nobeam', 'nofx', 'faint', 'control')]
    [string]$Variant = 'nobeam',
    # Machine paths, JSON (default tools\build-config.local.json; see build-config.example.json).
    [string]$ConfigPath = $null
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2

$ModRoot = Split-Path $PSScriptRoot -Parent
if (-not $ConfigPath) { $ConfigPath = Join-Path $PSScriptRoot 'build-config.local.json' }
$Config = [ordered]@{
    GameRoot    = $null  # FF7 Rebirth install folder
    UnrealReZen = $null  # UnrealReZen.exe
    Retoc       = $null  # FF7R retoc fork (reads the game's containers)
    Python      = 'python'
    BuildRoot   = (Join-Path $ModRoot 'build')
}
if (Test-Path -LiteralPath $ConfigPath) {
    $local = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
    foreach ($p in $local.PSObject.Properties) { $Config[$p.Name] = $p.Value }
}
if (-not $Config.GameRoot) { throw "Set GameRoot in $ConfigPath (see build-config.example.json)." }

$AllVariants = 'nobeam', 'nofx', 'faint', 'control'
function Get-PackageName([string]$Name) { 'SubtleTowers_' + (Get-Culture).TextInfo.ToTitleCase($Name) + '_P' }
$PackageName = Get-PackageName $Variant
$AssetPath = 'End\Content\Effect\Resident\Particle\Common\FX_R_Common_Tower_Loop_01.uasset'
# The package's chunk in the game's IoStore containers (ExportBundleData of /Game/Effect/Resident/Particle/Common/
# FX_R_Common_Tower_Loop_01); patch_tower_fx.py refuses any input that is not a vanilla copy it knows.
$ChunkId = '0cc47bbdf3cd3b0800000002'
$Paks = Join-Path $Config.GameRoot 'End\Content\Paks'
$ModsDir = Join-Path $Paks '~mods'
# Rebirth's own containers start with these 10 bytes. They differ per game build; an unknown header stops the build.
$HeaderSource = Join-Path $Paks 'pakchunk4optional-WindowsNoEditor.ucas'
$KnownHeaders = [ordered]@{
    'steam-2026-07' = '8C-06-00-97-A6-88-97-A4-D3-00'
    'epic-1.005'    = '8C-06-00-97-7A-88-97-78-D3-00'
}

function Get-Triplet([string]$Directory, [string]$Name) {
    '.pak', '.ucas', '.utoc' | ForEach-Object { Join-Path $Directory ($Name + $_) }
}
function Get-Sha([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash }
function Read-Bytes([string]$Path, [int]$Count) {
    $bytes = New-Object byte[] $Count
    $stream = [IO.File]::OpenRead($Path)
    try { if ($stream.Read($bytes, 0, $Count) -ne $Count) { throw "Too short: $Path" } } finally { $stream.Dispose() }
    , $bytes
}

# UnrealReZen's .utoc lists block 0, its small container header chunk at .ucas offset 0, then the package. The game
# loads such a container once Rebirth's 10 header bytes are written over the start of the .ucas (Training Dummy, No
# Popups); that spoils only block 0, so check that no other block starts inside those bytes.
function Assert-BlocksClear([string]$Toc) {
    $t = [IO.File]::ReadAllBytes($Toc)
    $entries = [BitConverter]::ToInt32($t, 24); $blocks = [BitConverter]::ToInt32($t, 28)
    $start = 144 + $entries * 22
    for ($i = 1; $i -lt $blocks; $i++) {
        $at = $start + $i * 12
        $offset = 0L; for ($j = 0; $j -lt 5; $j++) { $offset = $offset -bor ([long]$t[$at + $j] -shl (8 * $j)) }
        if ($offset -lt 10) { throw "Block $i starts at $offset, inside the 10 bytes the header step overwrites" }
    }
    $first = 0L; for ($j = 0; $j -lt 5; $j++) { $first = $first -bor ([long]$t[$start + $j] -shl (8 * $j)) }
    $usize = $t[$start + 8] -bor ($t[$start + 9] -shl 8) -bor ($t[$start + 10] -shl 16)
    if ($first -ne 0 -or $usize -gt 64) { throw "Block 0 is not UnrealReZen's small container header (offset $first, $usize bytes)" }
}

function Get-AesKey {
    # The game's AES key as FModel stores it; never printed.
    $settings = Join-Path $env:APPDATA 'FModel\AppSettings.json'
    $fmodel = Get-Content -LiteralPath $settings -Raw | ConvertFrom-Json
    ($fmodel.PerDirectory.PSObject.Properties | Select-Object -First 1).Value.AesKeys.mainKey
}

function Invoke-Build {
    foreach ($key in 'UnrealReZen', 'Retoc') {
        if (-not $Config[$key]) { throw "Set $key in $ConfigPath (see build-config.example.json)." }
    }
    $vanillaDir = Join-Path $Config.BuildRoot 'vanilla'
    New-Item -ItemType Directory -Path $vanillaDir -Force | Out-Null
    $vanilla = Join-Path $vanillaDir 'FX_R_Common_Tower_Loop_01.uasset'
    & $Config.Retoc -a (Get-AesKey) get $Paks $ChunkId $vanilla
    if ($LASTEXITCODE -ne 0) { throw "retoc get failed ($LASTEXITCODE)" }

    $header = Read-Bytes $HeaderSource 10
    $headerText = [BitConverter]::ToString($header)
    $headerBuild = ($KnownHeaders.GetEnumerator() | Where-Object { $_.Value -eq $headerText } | Select-Object -First 1).Key
    if (-not $headerBuild) { throw "$HeaderSource starts with $headerText, which is not a Rebirth header we have built against" }
    Write-Host "Container header: $headerBuild"

    foreach ($v in $AllVariants) {
        $name = Get-PackageName $v
        $root = Join-Path $Config.BuildRoot $v
        $staging = Join-Path $root 'Staging'
        $package = Join-Path $root 'Package'
        foreach ($dir in $staging, $package) {
            if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
        $asset = Join-Path $staging $AssetPath
        New-Item -ItemType Directory -Path (Split-Path $asset) -Force | Out-Null
        if ($v -eq 'control') {
            Copy-Item -LiteralPath $vanilla -Destination $asset
            & $Config.Python -I (Join-Path $PSScriptRoot 'patch_tower_fx.py') --check $vanilla
        } else {
            & $Config.Python -I (Join-Path $PSScriptRoot 'patch_tower_fx.py') $vanilla $v $asset
        }
        if ($LASTEXITCODE -ne 0) { throw "patch_tower_fx.py failed for $v ($LASTEXITCODE)" }

        # UnrealReZen must run from its own folder so it finds its Oodle DLL.
        Push-Location (Split-Path $Config.UnrealReZen -Parent)
        try {
            & $Config.UnrealReZen --content-path $staging --compression-format Zlib --engine-version GAME_UE4_26 `
                --game-dir $Paks --output-path (Join-Path $package "$name.utoc") | Out-Host
            if ($LASTEXITCODE -ne 0) { throw "UnrealReZen failed ($LASTEXITCODE)" }
        } finally { Pop-Location }
        Assert-BlocksClear (Join-Path $package "$name.utoc")
        $ucas = Join-Path $package "$name.ucas"
        $stream = [IO.File]::Open($ucas, 'Open', 'Write', 'None')
        try { $stream.Write($header, 0, 10) } finally { $stream.Dispose() }
        if ([BitConverter]::ToString((Read-Bytes $ucas 10)) -ne $headerText) { throw "Header step did not apply to $ucas" }

        [ordered]@{
            PackageName = $name
            Variant     = $v
            GameBuild   = $headerBuild
            Vanilla     = [ordered]@{ Chunk = $ChunkId; SHA256 = (Get-Sha $vanilla) }
            Asset       = [ordered]@{ Path = $AssetPath; SHA256 = (Get-Sha $asset) }
            BuiltAt     = (Get-Date).ToString('o')
            Files       = @(Get-Triplet $package $name | ForEach-Object {
                [ordered]@{ Name = Split-Path $_ -Leaf; Length = (Get-Item -LiteralPath $_).Length; SHA256 = (Get-Sha $_) } })
        } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $package 'manifest.json') -Encoding utf8
        Write-Host "Built $name in $package"
    }
}

function Assert-GameClosed {
    if (Get-Process -Name 'ff7rebirth_' -ErrorAction SilentlyContinue) { throw 'Close the game first.' }
}

function Invoke-Install {
    Assert-GameClosed
    foreach ($other in $AllVariants | Where-Object { $_ -ne $Variant }) {
        foreach ($path in Get-Triplet $ModsDir (Get-PackageName $other)) {
            if (Test-Path -LiteralPath $path) { throw "Another variant ($(Get-PackageName $other)) is installed: uninstall it first" }
        }
    }
    $package = Join-Path (Join-Path $Config.BuildRoot $Variant) 'Package'
    $manifest = Get-Content -LiteralPath (Join-Path $package 'manifest.json') -Raw | ConvertFrom-Json
    New-Item -ItemType Directory -Path $ModsDir -Force | Out-Null
    foreach ($file in $manifest.Files) {
        $source = Join-Path $package $file.Name
        if ((Get-Sha $source) -ne $file.SHA256) { throw "Built $($file.Name) does not match its manifest" }
        if ($PSCmdlet.ShouldProcess($ModsDir, "Copy $($file.Name)")) {
            Copy-Item -LiteralPath $source -Destination $ModsDir -Force
            if ((Get-Sha (Join-Path $ModsDir $file.Name)) -ne $file.SHA256) { throw "Installed $($file.Name) does not match the build" }
        }
    }
    Write-Host "Installed $PackageName"
}

function Invoke-Uninstall {
    Assert-GameClosed
    foreach ($v in $AllVariants) {
        foreach ($path in Get-Triplet $ModsDir (Get-PackageName $v)) {
            if ((Test-Path -LiteralPath $path) -and $PSCmdlet.ShouldProcess($path, 'Remove')) { Remove-Item -LiteralPath $path }
        }
    }
    Write-Host 'Removed every SubtleTowers variant'
}

function Show-Status {
    foreach ($v in $AllVariants) {
        foreach ($path in Get-Triplet $ModsDir (Get-PackageName $v)) {
            if (Test-Path -LiteralPath $path) { "$(Split-Path $path -Leaf) $(Get-Sha $path)" }
        }
    }
}

switch ($Mode) {
    'Build' { Invoke-Build }
    'Install' { Invoke-Install }
    'Uninstall' { Invoke-Uninstall }
    'Status' { Show-Status }
}
