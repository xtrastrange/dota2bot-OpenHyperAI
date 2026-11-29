# edd's AI v0.0.2 - Windows PowerShell 5.1+
# Original directories (including symbolic links) are moved, never deleted.
$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'bots'
$version = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'EDD_VERSION.txt') -Raw).Trim()
$marker = '.edd-ai-installed'
function Exists([string]$p) {
    $parent = Split-Path -Parent $p
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) { return $false }
    return [bool](Get-ChildItem -LiteralPath $parent -Force | Where-Object { $_.Name -eq (Split-Path -Leaf $p) } | Select-Object -First 1)
}
function PlainDirectory([string]$p) {
    if (-not (Exists $p)) { return $false }
    $i = Get-Item -LiteralPath $p -Force
    return ($i.PSIsContainer -and -not ($i.Attributes -band [IO.FileAttributes]::ReparsePoint))
}
function Managed([string]$p) {
    return ((PlainDirectory $p) -and (Test-Path -LiteralPath (Join-Path $p $marker) -PathType Leaf))
}
function MoveDir([string]$from,[string]$to) {
    if (-not (Exists $from)) { throw "Missing: $from" }
    if (Exists $to) { throw "Destination already exists: $to" }
    [IO.Directory]::Move($from,$to)
    $moves.Add(@{From=$from;To=$to})
}
function Rollback {
    for ($i=$moves.Count-1; $i -ge 0; $i--) {
        $m=$moves[$i]
        try { [IO.Directory]::Move($m.To,$m.From) }
        catch { Write-Warning "Rollback failed: $($m.To) -> $($m.From). Do not retry until checked." }
    }
}
function Stage([string]$from,[string]$to) {
    if (-not (PlainDirectory $from)) { throw "Invalid source: $from" }
    Copy-Item -LiteralPath $from -Destination $to -Recurse -Force
    Set-Content -LiteralPath (Join-Path $to $marker) -Value $version -Encoding ASCII
}
try {
    if (Get-Process -Name dota2 -ErrorAction SilentlyContinue) { throw 'Close Dota 2 completely before using this installer.' }
    $default = 'C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta'
    $path=Read-Host "Dota 2 installation folder (Enter for $default)"
    if ([string]::IsNullOrWhiteSpace($path)) { $path=$default }
    $path=$path.Trim().Trim('"')
    $root=(Resolve-Path -LiteralPath $path).Path
    $vs=Join-Path $root 'game\dota\scripts\vscripts'
    if (-not (Test-Path -LiteralPath (Join-Path $root 'game\bin\win64\dota2.exe') -PathType Leaf) -or -not (PlainDirectory $vs)) { throw 'Select the actual dota 2 beta installation folder.' }
    $game=Join-Path $vs 'game'
    if (-not (Exists $game)) { New-Item -ItemType Directory -Path $game | Out-Null }
    if (-not (PlainDirectory $game)) { throw 'Unexpected game folder or symbolic link. No bot folders changed.' }
    $bots=Join-Path $vs 'bots'
    $custom=Join-Path $game 'Customize'
    $store=Join-Path $root 'game\dota\edd-ai-backups'
    if (-not (Exists $store)) { New-Item -ItemType Directory -Path $store | Out-Null }
    if (-not (PlainDirectory $store)) { throw 'Backup directory is not a regular directory.' }
    $state=Join-Path $store 'active.json'
    $oldBots=Join-Path $store 'original-bots'
    $oldCustom=Join-Path $store 'original-Customize'
    $active=Test-Path -LiteralPath $state -PathType Leaf
    if ($active) {
        $original=Get-Content -LiteralPath $state -Raw | ConvertFrom-Json
        if (-not (Managed $bots) -or -not (Managed $custom)) { throw 'Active folders do not match installer state. Stop and inspect backups.' }
        if ([bool]$original.Bots -ne (Exists $oldBots) -or [bool]$original.Custom -ne (Exists $oldCustom)) { throw 'Original backup state does not match. Stop and inspect backups.' }
        Write-Host "Active: edd's AI $(Get-Content -LiteralPath (Join-Path $bots $marker) -Raw)"
    } else {
        if ((Exists $oldBots) -or (Exists $oldCustom) -or (Managed $bots) -or (Managed $custom)) { throw 'Unexpected existing edd backup or installation. Stop and inspect backups.' }
        Write-Host 'Active: original/local setup (not managed by edd installer).'
    }
    Write-Host "Package: edd's AI $version"
    Write-Host '1. Install / update edd'
    Write-Host '2. Remove edd from active folders and restore original'
    Write-Host '3. Exit'
    $choice=Read-Host 'Choose 1, 2 or 3'
    if ($choice -eq '3') { return }
    if ($choice -notin @('1','2')) { throw 'Invalid option.' }
    if ($choice -eq '2' -and -not $active) { Write-Host 'Nothing to restore.'; return }
    $confirm=Read-Host 'Type YES to proceed'
    if ($confirm -cne 'YES') { Write-Host 'Cancelled.'; return }
    $work=Join-Path $store ([DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff')+'-'+[Guid]::NewGuid().ToString('N').Substring(0,8))
    New-Item -ItemType Directory -Path $work | Out-Null
    $moves=New-Object 'System.Collections.Generic.List[hashtable]'
    if ($choice -eq '1') {
        if (-not (Test-Path -LiteralPath (Join-Path $source 'FretBots.lua') -PathType Leaf) -or -not (Test-Path -LiteralPath (Join-Path $source 'FunLib\match_diagnostics.lua') -PathType Leaf)) { throw 'Extract the complete release ZIP before installing.' }
        $stageBots=Join-Path $work 'new-bots'
        Stage $source $stageBots
        if (-not $active) {
            $stageCustom=Join-Path $work 'new-Customize'
            Stage (Join-Path $source 'Customize') $stageCustom
            $original=@{Bots=(Exists $bots);Custom=(Exists $custom)}
            $pending=Join-Path $work 'active.json'
            $original | ConvertTo-Json | Set-Content -LiteralPath $pending -Encoding ASCII
        }
        try {
            if ($active) {
                MoveDir $bots (Join-Path $work 'previous-edd-bots')
            } else {
                if ($original.Bots) { MoveDir $bots $oldBots }
                if ($original.Custom) { MoveDir $custom $oldCustom }
            }
            MoveDir $stageBots $bots
            if (-not $active) {
                MoveDir $stageCustom $custom
                [IO.File]::Move($pending,$state)
            }
        } catch { Rollback; throw }
        Write-Host "Installed edd's AI $version. Existing original files are preserved."
        if ($active) { Write-Host 'Existing edd Customize settings retained.' }
    } else {
        try {
            MoveDir $bots (Join-Path $work 'removed-edd-bots')
            MoveDir $custom (Join-Path $work 'removed-edd-Customize')
            if ($original.Bots) { MoveDir $oldBots $bots }
            if ($original.Custom) { MoveDir $oldCustom $custom }
            [IO.File]::Move($state,(Join-Path $work 'restored-state.json'))
        } catch { Rollback; throw }
        Write-Host 'Original installation restored. edd is no longer active.'
        Write-Host 'Removed edd files are archived for recovery, not deleted.'
    }
    Write-Host "Backup/archive location: $store"
} catch {
    Write-Host ('ERROR: '+$_.Exception.Message) -ForegroundColor Red
    exit 1
}
