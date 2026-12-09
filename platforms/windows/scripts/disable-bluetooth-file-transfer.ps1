# Disables Bluetooth file sharing (OBEX Object Push / file transfer) on Windows.
#
# Writes the Bluetooth "ServicesAllowedList" policy: an allow-list of common
# Bluetooth services (audio, input, GATT/Low Energy, etc.) that deliberately
# leaves out the OBEX Object Push (00001105) and OBEX File Transfer (00001106)
# profiles. Other Bluetooth devices such as headsets, mice and keyboards keep working.
#
# Runs automatically when the "Windows - Bluetooth file sharing disabled"
# policy fails. Safe to run more than once.

$ErrorActionPreference = 'Stop'

$base = '0000-1000-8000-00805F9B34FB'
$allowedServices = @(
    '00001000', # Service Discovery Server
    '00001001', # Browse Group Descriptor
    '00001108', # Headset
    '0000110A', # Audio Source (A2DP)
    '0000110B', # Audio Sink (A2DP)
    '0000110C', # A/V Remote Control Target (AVRCP)
    '0000110D', # Advanced Audio Distribution
    '0000110E', # A/V Remote Control (AVRCP)
    '0000110F', # A/V Remote Control Controller
    '00001112', # Headset Audio Gateway
    '0000111E', # Handsfree
    '0000111F', # Handsfree Audio Gateway
    '00001124', # Human Interface Device (HID)
    '00001200', # PnP Information
    '00001800', # Generic Access (LE)
    '00001801', # Generic Attribute (LE)
    '0000180A', # Device Information (LE)
    '0000180F', # Battery Service (LE)
    '00001812', # HID over GATT (LE keyboards/mice)
    '00001813'  # Scan Parameters (LE)
) | ForEach-Object { "{$_-$base}" }

$value = $allowedServices -join ';'

$paths = @(
    'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Bluetooth',
    'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\Bluetooth\ServicesAllowedList'
)

$current = $paths[0]
if (-not (Test-Path $current)) { New-Item -Path $current -Force | Out-Null }
New-ItemProperty -Path $current -Name 'ServicesAllowedList' -Value $value -PropertyType String -Force | Out-Null
New-ItemProperty -Path $current -Name 'ServicesAllowedList_ProviderSet' -Value 1 -PropertyType DWord -Force | Out-Null

$default = $paths[1]
if (Test-Path $default) {
    New-ItemProperty -Path $default -Name 'value' -Value $value -PropertyType String -Force | Out-Null
}

# Restart the Bluetooth Support Service so the new allow-list takes effect.
$svc = Get-Service -Name 'bthserv' -ErrorAction SilentlyContinue
if ($svc -and $svc.Status -eq 'Running') {
    Restart-Service -Name 'bthserv' -Force
}

Write-Output "Bluetooth file sharing disabled. Allowed services: $value"
exit 0
