$ErrorActionPreference = "Stop"

$TerraformPath = Join-Path $PSScriptRoot "..\terraform"
$EnvLoader = Join-Path $PSScriptRoot "terraform.ps1"

if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot "..\.env"))) {
    throw "Missing .env file. Create it in the project root and add the required TF_VAR_* values."
}

Push-Location $TerraformPath

try {
    terraform fmt -recursive
    if ($LASTEXITCODE -ne 0) { throw "Terraform formatting failed." }

    & $EnvLoader init -backend=false
    if ($LASTEXITCODE -ne 0) { throw "Terraform initialization failed." }

    & $EnvLoader validate
    if ($LASTEXITCODE -ne 0) { throw "Terraform validation failed." }

    Write-Host "Validation successful." -ForegroundColor Green
}
finally {
    Pop-Location
}
