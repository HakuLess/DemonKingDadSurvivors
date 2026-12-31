param(
    [string]$CommitMessage = "docs(projects): update DemonKingDadSurvivors showcase review"
)

$ErrorActionPreference = "Stop"
$BlogRoot = "E:\WorkSpace\BLOG"
$TargetRel = "docs/Projects/DemonKingDadSurvivors"

if (-not (Test-Path (Join-Path $BlogRoot $TargetRel))) {
    throw "Blog column path not found: $BlogRoot\$TargetRel"
}

Write-Host "==> Verifying VuePress build in $BlogRoot..."
Push-Location $BlogRoot
try {
    npm run docs:build
    if ($LASTEXITCODE -ne 0) {
        throw "VuePress build failed; aborting commit."
    }

    git add $TargetRel "docs/.vuepress/config.ts" "docs/README.md"
    $diff = git diff --cached --name-only
    if (-not $diff) {
        Write-Host "No changes to commit in BLOG."
        return
    }

    git commit -m $CommitMessage
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        git -c http.version=HTTP/1.1 push origin master
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Pushed BLOG updates to origin/master."
            return
        }
        Write-Host "BLOG push attempt $attempt failed, retrying in 3s..."
        Start-Sleep -Seconds 3
    }
    throw "Failed to push BLOG after 3 attempts."
} finally {
    Pop-Location
}
