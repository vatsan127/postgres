# Drop, recreate, and reseed the sample database.
# Reads connection details from .env. Run from repo root: ./db/reset.ps1

$ErrorActionPreference = 'Stop'

$envFile = Join-Path $PSScriptRoot '..\.env'
if (-not (Test-Path $envFile)) {
    Write-Host ".env not found at $envFile. Copy .env.example to .env first." -ForegroundColor Red
    exit 1
}

# Load .env
Get-Content $envFile | ForEach-Object {
    if ($_ -match '^\s*([^#][^=]*)=(.*)$') {
        $name = $Matches[1].Trim()
        $value = $Matches[2].Trim()
        Set-Item -Path "env:$name" -Value $value
    }
}

$schema = Join-Path $PSScriptRoot 'schema.sql'
$seed   = Join-Path $PSScriptRoot 'seed.sql'

Write-Host "Applying schema.sql ..." -ForegroundColor Cyan
& psql -f $schema
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Applying seed.sql ..." -ForegroundColor Cyan
& psql -f $seed
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Done." -ForegroundColor Green
