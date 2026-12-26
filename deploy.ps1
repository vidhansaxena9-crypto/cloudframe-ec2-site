param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9.-]+$')]
    [string]$HostName,

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$KeyPath
)

$ErrorActionPreference = "Stop"
$key = (Resolve-Path -LiteralPath $KeyPath).Path
$sitePath = Join-Path $PSScriptRoot "site"
$setupPath = Join-Path $PSScriptRoot "setup-ec2.sh"

if (-not (Test-Path -LiteralPath (Join-Path $sitePath "index.html"))) {
    throw "Website files not found in $sitePath"
}
if (-not (Test-Path -LiteralPath $setupPath)) {
    throw "Setup script not found at $setupPath"
}
if (-not (Get-Command ssh -ErrorAction SilentlyContinue) -or
    -not (Get-Command scp -ErrorAction SilentlyContinue)) {
    throw "OpenSSH client tools (ssh and scp) are required. Enable the Windows OpenSSH Client feature."
}

$remote = "ubuntu@${HostName}"
Write-Host "Preparing the remote upload directory..."
& ssh -i $key $remote "rm -rf /tmp/site && mkdir -p /tmp"
if ($LASTEXITCODE -ne 0) { throw "Could not prepare the remote server. Check the host, key, and SSH security-group rule." }

Write-Host "Uploading website and Nginx setup..."
& scp -i $key -r $sitePath $setupPath "${remote}:/tmp/"
if ($LASTEXITCODE -ne 0) { throw "Upload failed. Check your SSH connection and key permissions." }

Write-Host "Installing Nginx and publishing the site..."
& ssh -i $key $remote "sudo bash /tmp/setup-ec2.sh"
if ($LASTEXITCODE -ne 0) { throw "Remote setup failed. Connect with SSH and inspect the error before retrying." }

Write-Host "Done. Open http://${HostName}/ in your browser."
