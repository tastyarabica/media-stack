param([string]$Machine = "podman-machine-default")
$ErrorActionPreference = "Stop"

$sh  = (Get-Content -Raw "$PSScriptRoot\machine-setup.sh") -replace "`r", ""
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($sh))

podman machine ssh $Machine "echo $b64 | base64 -d | sudo bash -s"
if ($LASTEXITCODE -ne 0) { throw "machine-setup failed (exit $LASTEXITCODE)" }