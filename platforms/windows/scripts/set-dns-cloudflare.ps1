# Points every network adapter's IPv4 DNS at Cloudflare
# (1.1.1.1, with 1.0.0.1 as the secondary). Disconnected adapters are
# included so they're already correct when they next connect.
#
# Runs automatically when the "Windows - DNS resolves through Cloudflare
# (1.1.1.1)" policy fails. Safe to run more than once.

$ErrorActionPreference = 'Stop'

$servers = @('1.1.1.1', '1.0.0.1')

$adapters = Get-NetAdapter
if (-not $adapters) {
    Write-Output 'No network adapters found.'
    exit 0
}

foreach ($adapter in $adapters) {
    $current = (Get-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4).ServerAddresses
    if (($current -join ',') -eq ($servers -join ',')) {
        Write-Output "$($adapter.Name): already using $($servers -join ', ')"
        continue
    }
    Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ServerAddresses $servers
    Write-Output "$($adapter.Name): changed DNS from '$($current -join ', ')' to '$($servers -join ', ')'"
}

Clear-DnsClientCache
exit 0
