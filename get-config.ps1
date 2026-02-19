param(
    [string]$Region = "japan"
)

$configs = terraform output -json client_configs | ConvertFrom-Json
$config = $configs.$Region[0]

if (-not $config) {
    Write-Error "No config found for region: $Region"
    exit 1
}

$outFile = "$Region.conf"
[System.IO.File]::WriteAllText("$PWD\$outFile", $config, (New-Object System.Text.UTF8Encoding $false))
Write-Host "Saved to $outFile"
