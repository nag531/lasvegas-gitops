# Renames a Windows EC2 instance after its AWS instance ID.
#
# Windows computer names are limited to 15 characters (NetBIOS), but instance
# IDs are 19 (e.g. i-0a1b2c3d4e5f67890). The new name is the last 15
# characters of the instance ID (e.g. 1b2c3d4e5f67890).
#
# Runs automatically when the "Windows - AWS instance named after instance ID"
# policy fails. The new name takes effect after the next restart; this script
# does NOT restart the computer. Safe to run more than once.

$ErrorActionPreference = 'Stop'

# Get the instance ID from the EC2 instance metadata service (IMDSv2).
try {
    $token = Invoke-RestMethod -Method Put -Uri 'http://169.254.169.254/latest/api/token' `
        -Headers @{ 'X-aws-ec2-metadata-token-ttl-seconds' = '60' } -TimeoutSec 5
    $instanceId = Invoke-RestMethod -Uri 'http://169.254.169.254/latest/meta-data/instance-id' `
        -Headers @{ 'X-aws-ec2-metadata-token' = $token } -TimeoutSec 5
} catch {
    Write-Output "Not an EC2 instance, or instance metadata is unreachable: $($_.Exception.Message)"
    exit 1
}

if ($instanceId -notmatch '^i-[0-9a-f]+$') {
    Write-Output "Unexpected instance ID format: '$instanceId'"
    exit 1
}

$newName = $instanceId.Substring([Math]::Max(0, $instanceId.Length - 15)).ToUpper()

$active  = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName').ComputerName
$pending = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName').ComputerName

if ($active -ieq $newName) {
    Write-Output "Already named $newName (instance $instanceId)."
    exit 0
}

if ($pending -ieq $newName) {
    Write-Output "Rename to $newName is already pending; it takes effect after the next restart."
    exit 0
}

Rename-Computer -NewName $newName -Force
Write-Output "Renamed $active to $newName (instance $instanceId). Restart to apply."
exit 0
