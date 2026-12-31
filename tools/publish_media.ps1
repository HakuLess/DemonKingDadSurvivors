param(
    [string]$SliceId = "slice-02",
    [int]$Frames = 750,
    [string]$VerifyScript = "res://tools/verify_slice_02.gd",
    [switch]$PublishGhPages
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$GodotExe = "E:\DevTools\Godot\4.7.2\godot_console.exe"
$ArtifactsDir = Join-Path $RepoRoot ".artifacts"
$MediaOutDir = Join-Path $ArtifactsDir "media"

New-Item -ItemType Directory -Force -Path $MediaOutDir | Out-Null

Write-Host "==> [0/4] Refreshing Godot script class cache..."
& $GodotExe --headless --path $RepoRoot --import --quit | Out-Null

Write-Host "==> [1/4] Running headless acceptance verification ($VerifyScript)..."
& $GodotExe --headless --path $RepoRoot --script $VerifyScript
if ($LASTEXITCODE -ne 0) {
    throw "Acceptance verification failed with exit code $LASTEXITCODE"
}

$RawAvi = Join-Path $ArtifactsDir "$SliceId-raw.avi"
$OutMp4 = Join-Path $MediaOutDir "$SliceId.mp4"
if (Test-Path $RawAvi) { Remove-Item -Force $RawAvi }

Write-Host "==> [2/4] Recording deterministic gameplay showcase via Godot Movie Maker ($Frames frames @ 30fps)..."
& $GodotExe --path $RepoRoot "res://tools/showcase_runner.tscn" --write-movie $RawAvi --fixed-fps 30 --quit-after $Frames
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $RawAvi)) {
    throw "Godot Movie Maker failed to produce $RawAvi"
}

Write-Host "==> [3/4] Transcoding to mobile-friendly H.264 MP4..."
& ffmpeg -y -hide_banner -loglevel error -i $RawAvi -c:v libx264 -preset slow -crf 22 -pix_fmt yuv420p -movflags +faststart -an $OutMp4
if ($LASTEXITCODE -ne 0) { throw "ffmpeg MP4 transcode failed" }

$FallbackShots = @(
    @{ Path = (Join-Path $MediaOutDir "$SliceId-chronicle.png"); Time = "00:00:02.1" },
    @{ Path = (Join-Path $MediaOutDir "$SliceId-storm.png");     Time = "00:00:04.2" },
    @{ Path = (Join-Path $MediaOutDir "$SliceId-cards.png");     Time = "00:00:10.3" },
    @{ Path = (Join-Path $MediaOutDir "$SliceId-mixed.png");     Time = "00:00:16.5" }
)
foreach ($item in $FallbackShots) {
    if (-not (Test-Path $item.Path)) {
        & ffmpeg -y -hide_banner -loglevel error -ss $item.Time -i $OutMp4 -frames:v 1 $item.Path
    }
}

$Mp4Info = Get-Item $OutMp4
Write-Host ("Generated MP4: {0} ({1:N2} MB)" -f $Mp4Info.FullName, ($Mp4Info.Length / 1MB))

if ($PublishGhPages) {
    Write-Host "==> [4/4] Publishing media assets to orphan gh-pages branch..."
    $StageDir = Join-Path $ArtifactsDir "gh-pages-stage"
    if (Test-Path $StageDir) { Remove-Item -Recurse -Force $StageDir }
    New-Item -ItemType Directory -Force -Path $StageDir | Out-Null

    $RemoteUrl = (git -C $RepoRoot remote get-url origin).Trim()

    $ErrorActionPreference = "Continue"
    git -c http.version=HTTP/1.1 clone --depth 1 --branch gh-pages $RemoteUrl $StageDir 2>$null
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
    Copy-Item -Force (Join-Path $MediaOutDir "$SliceId*") $StageMedia
    Set-Content -Path (Join-Path $StageDir ".nojekyll") -Value "" -Encoding UTF8
    Set-Content -Path (Join-Path $StageDir "index.html") -Value "<!doctype html><meta charset='utf-8'><title>DemonKingDadSurvivors Media</title><p>Preview media host for DemonKingDadSurvivors.</p>" -Encoding UTF8

    git -C $StageDir checkout --orphan gh-pages | Out-Null
    git -C $StageDir add -A
    git -C $StageDir commit -m "chore(media): publish $SliceId showcase assets" | Out-Null
    $pushed = $false
    for ($attempt = 1; $attempt -le 4; $attempt++) {
        git -C $StageDir -c http.version=HTTP/1.1 push -f origin gh-pages
        if ($LASTEXITCODE -eq 0) { $pushed = $true; break }
        Write-Host "Push attempt $attempt failed, retrying in 3s..."
        Start-Sleep -Seconds 3
    }
    if (-not $pushed) { throw "Failed to push gh-pages branch after 4 attempts" }
    Write-Host "Published to gh-pages successfully."
}
