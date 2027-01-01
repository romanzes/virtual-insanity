# Uses the local standalone Cabin export setup. Keep the ordinary preset intact.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$work = Join-Path $root '.godot/quest'
$asset = Join-Path $work 'asset'
$project = Join-Path $asset 'project.godot'
$preset = Join-Path $asset 'export_presets.cfg'
$settings = [IO.File]::ReadAllText($project)
$options = [IO.File]::ReadAllText($preset)
$stamp = [DateTime]::UtcNow.ToString('yyyyMMdd.HHmmss')
$target = Join-Path $asset 'playtest'
if (Test-Path $target) {throw "Unexpected staging directory $target"}
$ordinary = Join-Path $work 'Cabin.apk'
$stash = Join-Path $work 'ordinary-backup.apk'
if (Test-Path $stash) {throw "Previous export interrupted. Check $stash"}
Push-Location $root
try {
    if (Test-Path $ordinary) {Move-Item -LiteralPath $ordinary -Destination $stash}
    Copy-Item playtest $target -Recurse
    Copy-Item openxr_action_map.tres $asset -Force
    $config = $settings.Replace('res://cabin.tscn','res://playtest/playtest.tscn').Replace('[application]',"[application]`nconfig/version=`"$stamp`"")
    $config += "`n[audio]`ndriver/enable_input=true`n"
    [IO.File]::WriteAllText($project,$config)
    $android = $options.Replace('org.virtualinsanity.cabin','org.virtualinsanity.playtest').Replace('"Alpenglow"','"Cabin Playtest"')
    [IO.File]::WriteAllText($preset,$android+"`npermissions/record_audio=true`npermissions/internet=true`n")
    & "$work/rebuild.ps1"
    if ($LASTEXITCODE -ne 0) {throw 'Android export failed'}
    $info = & "$work/sdk/build-tools/36.1.0/aapt.exe" dump badging $ordinary
    if (!($info -match "name='org.virtualinsanity.playtest'") -or !($info -match 'android.permission.RECORD_AUDIO')) {throw 'Unexpected manifest'}
    New-Item -ItemType Directory -Force "$root/builds" | Out-Null
    Move-Item -LiteralPath $ordinary -Destination "$root/builds/Cabin-Playtest.apk" -Force
    Write-Output "Cabin Playtest $stamp"
} finally {
    Pop-Location
    [IO.File]::WriteAllText($project,$settings)
    [IO.File]::WriteAllText($preset,$options)
    if (Test-Path $stash) {Move-Item -LiteralPath $stash -Destination $ordinary -Force}
    if (Test-Path $target) {
        $resolved = (Resolve-Path -LiteralPath $target).Path
        if ($resolved -eq [IO.Path]::GetFullPath("$root/.godot/quest/asset/playtest")) {
            Move-Item -LiteralPath $resolved -Destination "$work/playtest-$stamp"
        }
    }
}
