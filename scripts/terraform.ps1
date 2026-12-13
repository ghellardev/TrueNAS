[CmdletBinding(PositionalBinding = $false)]
param(
    [string]$ConfigDirectory = "terraform",

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$TerraformArgs
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$EnvFile = Join-Path $ProjectRoot ".env"
$TerraformPath = Join-Path $ProjectRoot $ConfigDirectory

if (-not (Test-Path -LiteralPath $TerraformPath -PathType Container)) {
    throw "Terraform configuration directory not found: $ConfigDirectory"
}

if (-not (Test-Path -LiteralPath $EnvFile)) {
    throw "Missing .env file. Create it in the project root and add the required TF_VAR_* values."
}

foreach ($Line in Get-Content -LiteralPath $EnvFile) {
    $TrimmedLine = $Line.Trim()
    if (-not $TrimmedLine -or $TrimmedLine.StartsWith("#")) { continue }
    if ($TrimmedLine -notmatch '^([A-Za-z_][A-Za-z0-9_]*)=(.*)$') {
        throw "Invalid .env entry. Use KEY=value, one entry per line."
    }

    $Name = $Matches[1]
    $Value = $Matches[2].Trim()
    if ($Value.Length -ge 2 -and (($Value.StartsWith('"') -and $Value.EndsWith('"')) -or ($Value.StartsWith("'") -and $Value.EndsWith("'")))) {
        $Value = $Value.Substring(1, $Value.Length - 2)
    }
    [Environment]::SetEnvironmentVariable($Name, $Value, "Process")
}

Push-Location $TerraformPath
try {
    & terraform @TerraformArgs
    $TerraformExitCode = $LASTEXITCODE
}
finally {
    Pop-Location
}

return $TerraformExitCode
