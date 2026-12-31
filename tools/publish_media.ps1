param(
    [string]$SliceId = "slice-01",
    [int]$Frames = 630,
    [switch]$PublishGhPages
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$GodotExe = "E:\DevTools\Godot\4.7.2\godot_console.exe"
$ArtifactsDir = Join-Path $RepoRoot ".artifacts"
$MediaOutDir = Join-Path $ArtifactsDir "media"

New-Item -ItemType Directory -Force -Path $MediaOutDir | Out-Null

Write-Host "==> [1/4] Running headless acceptance verification..."
& $GodotExe --headless --path $RepoRoot --script "res://tools/verify_slice_01.gd"
if ($LASTEXITCODE -ne 0) {
    throw "Acceptance verification failed with exit code $LASTEXITCODE"
}

$RawAvi = Join-Path $ArtifactsDir "$SliceId-raw.avi"
$OutMp4 = Join-Path $MediaOutDir "$SliceId.mp4"
$Shot1 = Join-Path $MediaOutDir "$SliceId-storm.png"
$Shot2 = Join-Path $MediaOutDir "$SliceId-upgrade.png"
$Shot3 = Join-Path $MediaOutDir "$SliceId-charger.png"

foreach ($f in @($RawAvi, $Shot1, $Shot2, $Shot3)) {
    if (Test-Path $f) { Remove-Item -Force $f }
}

Write-Host "==> [2/4] Recording deterministic gameplay showcase via Godot Movie Maker ($Frames frames @ 30fps)..."
& $GodotExe --path $RepoRoot "res://tools/showcase_runner.tscn" --write-movie $RawAvi --fixed-fps 30 --quit-after $Frames
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $RawAvi)) {
    throw "Godot Movie Maker failed to produce $RawAvi"
}

Write-Host "==> [3/4] Transcoding to mobile-friendly H.264 MP4 and ensuring keyframe screenshots..."
& ffmpeg -y -hide_banner -loglevel error -i $RawAvi -c:v libx264 -preset slow -crf 22 -pix_fmt yuv420p -movflags +faststart -an $OutMp4
if ($LASTEXITCODE -ne 0) { throw "ffmpeg MP4 transcode failed" }

if (-not (Test-Path $Shot1)) { & ffmpeg -y -hide_banner -loglevel error -ss 00:00:01.6 -i $OutMp4 -frames:v 1 $Shot1 }
if (-not (Test-Path $Shot2)) { & ffmpeg -y -hide_banner -loglevel error -ss 00:00:05.0 -i $OutMp4 -frames:v 1 $Shot2 }
if (-not (Test-Path $Shot3)) { & ffmpeg -y -hide_banner -loglevel error -ss 00:00:09.0 -i $OutMp4 -frames:v 1 $Shot3 }

$Mp4Info = Get-Item $OutMp4
Write-Host ("Generated MP4: {0} ({1:N2} MB)" -f $Mp4Info.FullName, ($Mp4Info.Length / 1MB))

if ($PublishGhPages) {
    Write-Host "==> [4/4] Publishing media assets to orphan gh-pages branch..."
    $StageDir = Join-Path $ArtifactsDir "gh-pages-stage"
    if (Test-Path $StageDir) { Remove-Item -Recurse -Force $StageDir }
    New-Item -ItemType Directory -Force -Path $StageDir | Out-Null

    $RemoteUrl = (git -C $RepoRoot remote get-url origin).Trim()

    $ErrorActionPreference = "Continue"
    git clone --depth 1 --branch gh-pages $RemoteUrl $StageDir 2>$null
    $CloneExit = $LASTEXITCODE
    $ErrorActionPreference = "Stop"

    if ($CloneExit -ne 0) {
        if (Test-Path $StageDir) { Remove-Item -Recurse -Force $StageDir }
        New-Item -ItemType Directory -Force -Path $StageDir | Out-Null
        git -C $StageDir init | Out-Null
        git -C $StageDir remote add origin $RemoteUrl
    } else {
        Remove-Item -Recurse -Force (Join-Path $StageDir ".git")
        git -C $StageDir init | Out-Null
        git -C $StageDir remote add origin $RemoteUrl
    }

    $StageMedia = Join-Path $StageDir "media"
    New-Item -ItemType Directory -Force -Path $StageMedia | Out-Null
    Copy-Item -Force (Join-Path $MediaOutDir "*") $StageMedia
    Set-Content -Path (Join-Path $StageDir ".nojekyll") -Value "" -Encoding UTF8
    Set-Content -Path (Join-Path $StageDir "index.html") -Value "<!doctype html><meta charset='utf-8'><title>DemonKingDadSurvivors Media</title><p>Preview media host for DemonKingDadSurvivors.</p>" -Encoding UTF8

    git -C $StageDir checkout --orphan gh-pages | Out-Null
    git -C $StageDir add -A
    git -C $StageDir commit -m "chore(media): publish $SliceId showcase assets" | Out-Null
    $pushed = $false
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        git -C $StageDir -c http.version=HTTP/1.1 push -f origin gh-pages
        if ($LASTEXITCODE -eq 0) { $pushed = $true; break }
        Write-Host "Push attempt $attempt failed, retrying in 3s..."
        Start-Sleep -Seconds 3
    }
    if (-not $pushed) { throw "Failed to push gh-pages branch after 3 attempts" }
    Write-Host "Published to gh-pages successfully."
}
