param(
    [string]$SliceId = "slice-06",
    [int]$Frames = 1050,
    [string]$VerifyScript = "res://tools/verify_slice_06.gd",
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
$TimelineWav = Join-Path $ArtifactsDir "$SliceId-audio.wav"
$OutMp4 = Join-Path $MediaOutDir "$SliceId.mp4"
if (Test-Path $RawAvi) { Remove-Item -Force $RawAvi }
if (Test-Path $TimelineWav) { Remove-Item -Force $TimelineWav }

Write-Host "==> [2/4] Recording deterministic gameplay showcase via Godot Movie Maker ($Frames frames @ 30fps)..."
& $GodotExe --path $RepoRoot "res://tools/showcase_runner.tscn" --write-movie $RawAvi --fixed-fps 30 --quit-after $Frames
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $RawAvi)) {
    throw "Godot Movie Maker failed to produce $RawAvi"
}

Write-Host "==> [3/4] Transcoding to mobile-friendly H.264 + AAC MP4..."
if (Test-Path $TimelineWav) {
    Write-Host "    Muxing frame-accurate procedural audio track ($TimelineWav)..."
    & ffmpeg -y -hide_banner -loglevel error -i $RawAvi -i $TimelineWav -c:v libx264 -preset slow -crf 22 -pix_fmt yuv420p -c:a aac -b:a 160k -shortest -movflags +faststart $OutMp4
} else {
    & ffmpeg -y -hide_banner -loglevel error -i $RawAvi -c:v libx264 -preset slow -crf 22 -pix_fmt yuv420p -movflags +faststart -an $OutMp4
}
if ($LASTEXITCODE -ne 0) { throw "ffmpeg MP4 transcode failed" }

$FallbackShots = @(
    @{ Path = (Join-Path $MediaOutDir "$SliceId-gallery.png");   Time = "00:00:01.7" },
    @{ Path = (Join-Path $MediaOutDir "$SliceId-dodge.png");     Time = "00:00:04.8" },
    @{ Path = (Join-Path $MediaOutDir "$SliceId-upgrade.png");   Time = "00:00:10.7" },
    @{ Path = (Join-Path $MediaOutDir "$SliceId-evolution.png"); Time = "00:00:15.8" },
    @{ Path = (Join-Path $MediaOutDir "$SliceId-dialogue.png");  Time = "00:00:23.6" },
    @{ Path = (Join-Path $MediaOutDir "$SliceId-boss.png");      Time = "00:00:28.0" }
)
foreach ($item in $FallbackShots) {
    if (-not (Test-Path $item.Path)) {
        & ffmpeg -y -hide_banner -loglevel error -ss $item.Time -i $OutMp4 -frames:v 1 $item.Path
    }
}

$Mp4Info = Get-Item $OutMp4
Write-Host ("Generated MP4: {0} ({1:N2} MB)" -f $Mp4Info.FullName, ($Mp4Info.Length / 1MB))

if ($PublishGhPages) {
    Write-Host "==> [4/4] Publishing media assets to gh-pages branch via GitHub Contents API..."
    $GhCmd = "C:\Users\hakul\.gemini\config\plugins\github\skills\github\scripts\gh.cmd"
    $TmpJson = Join-Path $ArtifactsDir "upload-payload.json"

    foreach ($file in (Get-ChildItem (Join-Path $MediaOutDir "$SliceId*"))) {
        $remotePath = "media/$($file.Name)"
        $existingSha = $null
        $ErrorActionPreference = "Continue"
        $shaOut = & $GhCmd api -X GET "repos/HakuLess/DemonKingDadSurvivors/contents/$remotePath" -f ref=gh-pages --jq ".sha" 2>$null
        if ($LASTEXITCODE -eq 0 -and $shaOut) { $existingSha = $shaOut.Trim() }
        $ErrorActionPreference = "Stop"

        $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($file.FullName))
        $payload = @{
            message = "chore(media): upload $($file.Name)"
            branch  = "gh-pages"
            content = $b64
        }
        if ($existingSha) { $payload["sha"] = $existingSha }
        ($payload | ConvertTo-Json -Compress) | Set-Content -Path $TmpJson -Encoding Ascii
        & $GhCmd api -X PUT "repos/HakuLess/DemonKingDadSurvivors/contents/$remotePath" --input $TmpJson --jq ".content.path" | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Failed uploading $remotePath to gh-pages" }
        Write-Host "Uploaded: $remotePath"
    }
    Remove-Item -Force $TmpJson -ErrorAction SilentlyContinue
    Write-Host "Published to gh-pages successfully."
}
