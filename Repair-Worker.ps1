param(
    [Parameter(Mandatory=$true)][ValidateSet('FullScan','NetworkScan','DriverScan','SafeRepair','DnsRepair','NetworkReset','DriverRescan','DriverBackup','DriverInstall','SystemRepair','RestorePoint','AudioCheck','BluetoothCheck','Performance')][string]$Action,
    [Parameter(Mandatory=$true)][string]$LogPath,
    [string]$Folder
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$script:failed = $false
$script:reboot = $false
$script:encoding = New-Object System.Text.UTF8Encoding($false)
function Log([string]$Message) {
    [System.IO.File]::AppendAllText($LogPath, $Message + [Environment]::NewLine, $script:encoding)
}
function Section([string]$Name) { Log "`r`n--- $Name ---" }
function Show-Data($Data) {
    if ($null -eq $Data) { Log '(No matching results)'; return }
    Log (($Data | Out-String -Width 180).TrimEnd())
}
function Step([string]$Name, [scriptblock]$Body) {
    Section $Name
    try { & $Body } catch { $script:failed = $true; Log ('WARNING: ' + $_.Exception.Message) }
}
function Native([string]$Exe, [string[]]$Arguments) {
    $path = Join-Path $env:SystemRoot ('System32\' + $Exe)
    if (-not (Test-Path -LiteralPath $path)) { throw "Windows command unavailable: $Exe" }
    Log ('> ' + $Exe + ' ' + ($Arguments -join ' '))
    $previous = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $path @Arguments 2>&1 | ForEach-Object { Log (([string]$_).Replace([string][char]0, '')) }
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = $previous }
    Log "Command exit code: $code"
    if ($code -eq 3010 -or $code -eq 1641) { $script:reboot = $true; return }
    if ($code -ne 0) { throw "$Exe returned $code. Review the command output." }
}
function NetworkScan {
    Step 'Network adapters' { Show-Data (Get-NetAdapter | Select-Object Name, Status, InterfaceDescription, LinkSpeed | Format-Table -AutoSize) }
    Step 'IP and DNS configuration (local network details)' { Native 'ipconfig.exe' @('/all') }
    Step 'Network services' { Show-Data (Get-Service -Name Dhcp,Dnscache,WlanSvc,NlaSvc -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize) }
    Step 'Internet TCP test (1.1.1.1:443)' {
        $client = New-Object System.Net.Sockets.TcpClient
        try {
            $pending = $client.BeginConnect('1.1.1.1',443,$null,$null)
            if ($pending.AsyncWaitHandle.WaitOne(4000)) { $client.EndConnect($pending); Log 'TCP connectivity: reachable' }
            else { Log 'TCP connectivity: timed out. Could be firewall, router, ISP or network configuration.' }
        } catch { Log ('TCP connectivity: not reachable. ' + $_.Exception.Message) } finally { $client.Close() }
    }
    Step 'DNS lookup test (www.microsoft.com)' {
        try {
            $result = Resolve-DnsName -Name 'www.microsoft.com' -DnsOnly -QuickTimeout -ErrorAction Stop
            Show-Data ($result | Select-Object Name,Type,IPAddress,NameHost | Format-Table -AutoSize)
        } catch { Log ('DNS lookup did not succeed: ' + $_.Exception.Message) }
        Log 'A failed connectivity test alone does not prove a local driver fault.'
    }
}
function DriverScan {
    Step 'Present devices with non-zero problem codes' {
        $bad = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.Present -ne $false -and $null -ne $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -ne 0 })
        if ($bad.Count -eq 0) { Log 'No device problem codes found in this scan.' }
        else {
            Show-Data ($bad | Select-Object Name,PNPClass,ConfigManagerErrorCode,PNPDeviceID | Format-List)
            Log 'Common codes: 22=disabled, 28=driver not installed, 10=device cannot start, 43=device reported a problem.'
        }
    }
    Step 'Third-party driver packages' { Native 'pnputil.exe' @('/enum-drivers') }
}
function Performance {
    Step 'Windows and hardware' { Show-Data (Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture,LastBootUpTime,@{n='RAM total GB';e={[math]::Round($_.TotalVisibleMemorySize/1MB,2)}},@{n='RAM available GB';e={[math]::Round($_.FreePhysicalMemory/1MB,2)}} | Format-List) }
    Step 'CPU snapshot' { Show-Data (Get-CimInstance Win32_Processor | Select-Object Name,NumberOfLogicalProcessors,LoadPercentage | Format-Table -AutoSize) }
    Step 'Fixed drive space' { Show-Data (Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,@{n='Total GB';e={[math]::Round($_.Size/1GB,2)}},@{n='Free GB';e={[math]::Round($_.FreeSpace/1GB,2)}} | Format-Table -AutoSize) }
    Step 'Top processes by memory (snapshot)' { Show-Data (Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 12 ProcessName,Id,@{n='RAM MB';e={[math]::Round($_.WorkingSet64/1MB)}} | Format-Table -AutoSize) }
}
function AudioCheck {
    Step 'Audio services' { Show-Data (Get-Service Audiosrv,AudioEndpointBuilder | Select-Object Name,Status,StartType | Format-Table -AutoSize) }
    Step 'Audio devices' { Show-Data (Get-CimInstance Win32_SoundDevice | Select-Object Name,Status,ConfigManagerErrorCode | Format-Table -AutoSize) }
}
function BluetoothCheck {
    Step 'Bluetooth services' { Show-Data (Get-Service -Name 'bthserv','BluetoothUserService*' -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize) }
    Step 'Bluetooth devices' { Show-Data (Get-PnpDevice -Class Bluetooth -PresentOnly -ErrorAction SilentlyContinue | Select-Object Status,FriendlyName,InstanceId | Format-List) }
}
function DriverRescan {
    Step 'Scan for hardware changes' {
        $build = [int](Get-CimInstance Win32_OperatingSystem).BuildNumber
        if ($build -lt 19041) { throw 'Automatic rescan requires Windows 10 version 2004 or newer. Use Device Manager > Action > Scan for hardware changes.' }
        Native 'pnputil.exe' @('/scan-devices')
    }
}
function DnsRepair { Step 'Flush local DNS cache' { Native 'ipconfig.exe' @('/flushdns') } }
function RequireFolder {
    if ([string]::IsNullOrWhiteSpace($Folder) -or -not (Test-Path -LiteralPath $Folder -PathType Container)) { throw 'A valid folder is required.' }
}
try {
    Log ('PC REPAIR PRO | ' + $Action + ' | ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    switch ($Action) {
        'FullScan' { Performance; NetworkScan; DriverScan; AudioCheck; BluetoothCheck }
        'NetworkScan' { NetworkScan }
        'DriverScan' { DriverScan }
        'Performance' { Performance }
        'AudioCheck' { AudioCheck }
        'BluetoothCheck' { BluetoothCheck }
        'DnsRepair' { DnsRepair }
        'SafeRepair' { DnsRepair; DriverRescan; NetworkScan }
        'DriverRescan' { DriverRescan }
        'NetworkReset' {
            Step 'Save current network configuration in this report' { Native 'ipconfig.exe' @('/all'); Native 'netsh.exe' @('interface','ip','dump'); Native 'netsh.exe' @('winhttp','show','proxy') }
            if ($script:failed) { throw 'Network configuration capture failed. Reset stopped.' }
            Step 'Winsock reset' { Native 'netsh.exe' @('winsock','reset'); $script:reboot = $true }
            Step 'TCP/IP reset' { Native 'netsh.exe' @('int','ip','reset'); $script:reboot = $true }
            DnsRepair
            Log 'Restart manually after saving your work. Reapply static IP or VPN configuration if necessary.'
        }
        'DriverBackup' {
            RequireFolder
            Step 'Export third-party driver packages' {
                $target = Join-Path $Folder ('PC-Driver-Backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + $PID)
                New-Item -ItemType Directory -Path $target -ErrorAction Stop | Out-Null
                Log "Backup folder: $target"
                Native 'pnputil.exe' @('/export-driver','*',$target)
                Log 'Export covers third-party driver packages, not full device settings or Windows inbox drivers.'
            }
        }
        'DriverInstall' {
            RequireFolder
            Step 'Install compatible local INF driver packages' {
                $inf = @(Get-ChildItem -LiteralPath $Folder -Filter '*.inf' -Recurse -File -ErrorAction Stop)
                if ($inf.Count -eq 0) { throw 'No INF files found. Extract the official manufacturer driver package first.' }
                Native 'pnputil.exe' @('/add-driver',(Join-Path $Folder '*.inf'),'/subdirs','/install')
                Log 'Windows chooses compatible drivers using its normal ranking and signature policies. No force or reboot option was used.'
            }
        }
        'SystemRepair' {
            Step 'DISM component store repair (may need internet)' { Native 'dism.exe' @('/Online','/Cleanup-Image','/RestoreHealth') }
            if ($script:failed) { Log 'DISM did not complete successfully. SFC skipped; review DISM output first.' }
            else { Step 'System File Checker' { Native 'sfc.exe' @('/scannow') } }
            Log 'Read the final DISM/SFC messages to determine whether files were repaired.'
        }
        'RestorePoint' {
            Step 'Create system restore point' {
                $before = @(Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Sort-Object SequenceNumber -Descending | Select-Object -First 1)
                Checkpoint-Computer -Description 'PC Repair Pro manual checkpoint' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
                $after = @(Get-ComputerRestorePoint -ErrorAction Stop | Sort-Object SequenceNumber -Descending | Select-Object -First 1)
                if ($after.Count -eq 0 -or ($before.Count -gt 0 -and $after[0].SequenceNumber -le $before[0].SequenceNumber)) { throw 'No new restore point was verified. System Protection may be disabled or the daily limit reached.' }
                Log ('Verified new restore point: ' + $after[0].Description)
            }
        }
    }
} catch { $script:failed = $true; Log ('ERROR: ' + $_.Exception.Message) }
if ($script:reboot) { Log 'RESTART ADVISED: save your work and restart Windows manually.' }
if ($script:failed) { Log 'FINISHED WITH WARNINGS OR ERRORS. Review the report above.'; exit 1 }
Log 'FINISHED. Review diagnostic findings; completion does not guarantee that a fault is fixed.'
exit 0
