$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
try {
    $mkdocs = Join-Path $PSScriptRoot '..\.venv\Scripts\mkdocs.exe'
    if (-not (Test-Path -LiteralPath $mkdocs)) { throw 'MkDocs not found in .venv.' }
    if (-not (Get-Command npx.cmd -ErrorAction SilentlyContinue)) { throw 'Node.js/npm not found.' }
    if (-not (Test-Path -LiteralPath '.env')) { throw 'course/.env not found.' }
    foreach ($line in Get-Content -LiteralPath '.env' -Encoding UTF8) {
        if ($line -match '^\s*(CLOUDFLARE_ACCOUNT_ID|CLOUDFLARE_API_TOKEN|PAGES_PROJECT)\s*=\s*(.*?)\s*$') {
            [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2].Trim().Trim('"').Trim("'"), 'Process')
        }
    }
    foreach ($name in @('CLOUDFLARE_ACCOUNT_ID', 'CLOUDFLARE_API_TOKEN', 'PAGES_PROJECT')) {
        if (-not [Environment]::GetEnvironmentVariable($name, 'Process')) { throw "Missing $name in .env." }
    }
    Write-Host 'Building site...'
    & $mkdocs build --strict
    if ($LASTEXITCODE -ne 0) { throw 'Build failed; deployment was not started.' }
    Write-Host 'Deploying to Cloudflare Pages...'
    & npx.cmd wrangler pages deploy site --project-name $env:PAGES_PROJECT --branch main --commit-dirty=true
    if ($LASTEXITCODE -ne 0) { throw 'Deployment failed. See output above.' }
    Write-Host 'Deployment completed successfully.' -ForegroundColor Green
    Write-Host 'https://engineering-math-2026.pages.dev/'
} catch {
    Write-Host "ERROR: $_" -ForegroundColor Red
    exit 1
}
