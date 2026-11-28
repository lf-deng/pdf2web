param([switch]$BuildOnly)

$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    $python = Join-Path $PSScriptRoot '..\.venv\Scripts\python.exe'
    $config = Join-Path $PSScriptRoot 'mkdocs.yml'
    $site = Join-Path $PSScriptRoot 'site'
    $project = 'engineering-math-2026-fulltime'
    $siteUrl = "https://$project.pages.dev/"
    if (-not (Test-Path -LiteralPath $python)) { throw 'Python not found in .venv.' }
    $env:NO_MKDOCS_2_WARNING = '1'
    Write-Host 'Building site...'
    & $python -m mkdocs build --strict --config-file $config --site-dir $site
    if ($LASTEXITCODE -ne 0) { throw 'Build failed; deployment was not started.' }
    if ($BuildOnly) {
        Write-Host "Build completed: $site" -ForegroundColor Green
        return
    }

    if (-not (Get-Command npx.cmd -ErrorAction SilentlyContinue)) { throw 'Node.js/npm not found.' }
    if (Test-Path -LiteralPath '.env') {
        foreach ($line in Get-Content -LiteralPath '.env' -Encoding UTF8) {
            if ($line -match '^\s*(CLOUDFLARE_ACCOUNT_ID|CLOUDFLARE_API_TOKEN)\s*=\s*(.*?)\s*$') {
                [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2].Trim().Trim('"').Trim("'"), 'Process')
            }
        }
    }
    foreach ($name in @('CLOUDFLARE_ACCOUNT_ID', 'CLOUDFLARE_API_TOKEN')) {
        if (-not [Environment]::GetEnvironmentVariable($name, 'Process')) { throw "Set $name in course/.env or the environment." }
    }
    Write-Host "Deploying to Cloudflare Pages project: $project"
    & npx.cmd --yes wrangler@4.47.0 pages deploy $site --project-name $project --branch main --commit-dirty=true
    if ($LASTEXITCODE -ne 0) { throw 'Deployment failed. See output above.' }
    Write-Host 'Deployment completed successfully.' -ForegroundColor Green
    Write-Host $siteUrl
} catch {
    Write-Host "ERROR: $_" -ForegroundColor Red
    exit 1
} finally {
    Pop-Location
}
