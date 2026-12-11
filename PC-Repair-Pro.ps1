# PC Repair Pro - portable Windows PowerShell 5.1 graphical launcher.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
function Alert([string]$Message) { [void][System.Windows.Forms.MessageBox]::Show($Message,'PC Repair Pro','OK','Information') }
function Confirm([string]$Message) { return ([System.Windows.Forms.MessageBox]::Show($Message,'Confirm action','YesNo','Warning','Button2') -eq [System.Windows.Forms.DialogResult]::Yes) }
if ($PSVersionTable.PSVersion.Major -lt 5 -or [Environment]::OSVersion.Platform -ne 'Win32NT') { Alert 'Windows PowerShell 5.1 on Windows 10/11 is required.'; exit 1 }
$worker = Join-Path $PSScriptRoot 'Repair-Worker.ps1'
if (-not (Test-Path -LiteralPath $worker)) { Alert 'Repair-Worker.ps1 is missing. Extract the entire ZIP before opening the launcher.'; exit 1 }
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$admin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    try {
        $argsLine = '-NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "' + $PSCommandPath + '"'
        Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -ArgumentList $argsLine -WindowStyle Hidden -ErrorAction Stop
    } catch { Alert 'Administrator approval is required. No repair has been run.'; exit 1 }
    exit 0
}
$script:process = $null
$script:logPath = $null
$script:lastText = ''
$script:runName = ''
$script:reportRoot = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PCRepairPro\Reports'
try { [void](New-Item -ItemType Directory -Path $script:reportRoot -Force) } catch { Alert ('Unable to create the local report folder: ' + $_.Exception.Message); exit 1 }
function Color([string]$hex) { return [System.Drawing.ColorTranslator]::FromHtml($hex) }
$form = New-Object System.Windows.Forms.Form
$form.Text = 'PC REPAIR PRO | Portable Windows Toolkit'
$form.StartPosition = 'CenterScreen'
$form.ClientSize = New-Object System.Drawing.Size(1030,700)
$form.MinimumSize = New-Object System.Drawing.Size(850,620)
$form.Font = New-Object System.Drawing.Font('Segoe UI',10)
$form.AutoScaleMode = 'Dpi'
$form.BackColor = Color '#0D1522'
$form.ForeColor = Color '#E7EFF9'
$layout = New-Object System.Windows.Forms.TableLayoutPanel
$layout.Dock = 'Fill'; $layout.ColumnCount = 2; $layout.RowCount = 3
[void]$layout.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Absolute,245)))
[void]$layout.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent,100)))
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,92)))
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent,100)))
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,48)))
$form.Controls.Add($layout)
$head = New-Object System.Windows.Forms.Panel; $head.Dock='Fill'; $head.BackColor=Color '#15243A'; $head.Margin=New-Object System.Windows.Forms.Padding(0)
$layout.Controls.Add($head,0,0); $layout.SetColumnSpan($head,2)
$title = New-Object System.Windows.Forms.Label; $title.Text='PC REPAIR PRO'; $title.Font=New-Object System.Drawing.Font('Segoe UI',23,[System.Drawing.FontStyle]::Bold); $title.AutoSize=$true; $title.Location=New-Object System.Drawing.Point(20,10); $head.Controls.Add($title)
$sub = New-Object System.Windows.Forms.Label; $sub.Text='PORTABLE  /  WINDOWS 10 + 11  /  ADMINISTRATOR MODE'; $sub.AutoSize=$true; $sub.ForeColor=Color '#8BC9E8'; $sub.Location=New-Object System.Drawing.Point(24,55); $head.Controls.Add($sub)
$nav = New-Object System.Windows.Forms.FlowLayoutPanel; $nav.Dock='Fill'; $nav.FlowDirection='TopDown'; $nav.WrapContents=$false; $nav.AutoScroll=$true; $nav.BackColor=Color '#142033'; $nav.Padding=New-Object System.Windows.Forms.Padding(10); $nav.Margin=New-Object System.Windows.Forms.Padding(0)
$layout.Controls.Add($nav,0,1)
$main = New-Object System.Windows.Forms.TableLayoutPanel; $main.Dock='Fill'; $main.RowCount=3; $main.ColumnCount=1; $main.Padding=New-Object System.Windows.Forms.Padding(14,10,14,10)
[void]$main.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,55)))
[void]$main.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent,100)))
[void]$main.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,48)))
$layout.Controls.Add($main,1,1)
$status = New-Object System.Windows.Forms.Label; $status.Dock='Fill'; $status.Text='Ready | Choose Full PC Scan to begin.'; $status.Font=New-Object System.Drawing.Font('Segoe UI',12,[System.Drawing.FontStyle]::Bold); $status.ForeColor=Color '#80DEC9'; $main.Controls.Add($status,0,0)
$output = New-Object System.Windows.Forms.TextBox; $output.Multiline=$true; $output.ReadOnly=$true; $output.ScrollBars='Both'; $output.WordWrap=$false; $output.Dock='Fill'; $output.Font=New-Object System.Drawing.Font('Consolas',10); $output.BackColor=Color '#0B111B'; $output.ForeColor=Color '#E0E9F2'; $output.MaxLength=0
$output.Text="WELCOME`r`n`r`n1. Run Full PC Scan (read-only).`r`n2. Review network and device findings.`r`n3. Choose a relevant repair only if needed.`r`n4. Save the report and restart manually if advised.`r`n`r`nNo drivers are deleted. No automatic reboot.`r`nReports stay on this PC. They may include network and hardware details.`r`nThe full scan checks selected Windows components, not every possible fault."
$main.Controls.Add($output,0,1)
$actions = New-Object System.Windows.Forms.FlowLayoutPanel; $actions.Dock='Fill'; $actions.WrapContents=$false; $main.Controls.Add($actions,0,2)
function MakeButton([string]$label,[int]$width,[int]$height,[string]$color) {
    $b=New-Object System.Windows.Forms.Button; $b.Text=$label; $b.Width=$width; $b.Height=$height; $b.FlatStyle='Flat'; $b.FlatAppearance.BorderSize=0; $b.BackColor=Color $color; $b.ForeColor=Color '#FFFFFF'; $b.Cursor=[System.Windows.Forms.Cursors]::Hand; return $b
}
$save = MakeButton 'Save report...' 132 34 '#29435F'; $save.Enabled=$false; $actions.Controls.Add($save)
$open = MakeButton 'Open reports' 132 34 '#29435F'; $actions.Controls.Add($open)
$devices = MakeButton 'Device Manager' 144 34 '#29435F'; $actions.Controls.Add($devices)
$update = MakeButton 'Windows Update' 144 34 '#29435F'; $actions.Controls.Add($update)
$footer = New-Object System.Windows.Forms.Label; $footer.Dock='Fill'; $footer.TextAlign='MiddleLeft'; $footer.Padding=New-Object System.Windows.Forms.Padding(16,0,0,0); $footer.ForeColor=Color '#A9BBD0'; $footer.Text='  v1.0  |  Local reports  |  Repair actions require confirmation  |  No automatic restart'; $layout.Controls.Add($footer,0,2); $layout.SetColumnSpan($footer,2)
$script:buttons = @()
function AddGroup([string]$name) { $l=New-Object System.Windows.Forms.Label; $l.Text=$name; $l.Width=205; $l.Height=25; $l.ForeColor=Color '#8BC9E8'; $l.Font=New-Object System.Drawing.Font('Segoe UI',9,[System.Drawing.FontStyle]::Bold); $nav.Controls.Add($l) }
function AddAction([string]$label,[string]$id,[string]$tone) {
    $b=MakeButton $label 205 34 $tone; $b.Tag=$id; $b.TextAlign='MiddleLeft'; $b.Padding=New-Object System.Windows.Forms.Padding(8,0,0,0)
    $b.Add_Click({ param($sender,$eventArgs) Start-Task ([string]$sender.Tag) ([string]$sender.Text) })
    $nav.Controls.Add($b); $script:buttons += $b
}
AddGroup 'DIAGNOSTICS'
AddAction 'Full PC Scan' 'FullScan' '#156A77'
AddAction 'Internet / Network Scan' 'NetworkScan' '#293E55'
AddAction 'Driver Diagnostics' 'DriverScan' '#293E55'
AddAction 'Audio Check' 'AudioCheck' '#293E55'
AddAction 'Bluetooth Check' 'BluetoothCheck' '#293E55'
AddAction 'Performance Check' 'Performance' '#293E55'
AddGroup 'REPAIR & RECOVERY'
AddAction 'Safe Quick Repair' 'SafeRepair' '#156A77'
AddAction 'DNS Cache Repair' 'DnsRepair' '#293E55'
AddAction 'Hardware Rescan' 'DriverRescan' '#293E55'
AddAction 'Advanced Network Reset' 'NetworkReset' '#895A35'
AddAction 'Windows System Repair' 'SystemRepair' '#895A35'
AddAction 'Create Restore Point' 'RestorePoint' '#293E55'
AddGroup 'DRIVER MANAGEMENT'
AddAction 'Backup Drivers' 'DriverBackup' '#293E55'
AddAction 'Install Local INF Drivers' 'DriverInstall' '#895A35'
function SetBusy([bool]$busy) { foreach($button in $script:buttons) { $button.Enabled = -not $busy }; $save.Enabled = (-not $busy -and $null -ne $script:logPath); $devices.Enabled=-not $busy; $update.Enabled=-not $busy }
function Start-Task([string]$id,[string]$label) {
    if ($null -ne $script:process) { return }
    $folder = $null
    $warning = switch ($id) {
        'SafeRepair' { 'Clear the DNS cache and rescan hardware, then run network diagnostics? Windows may automatically bind a driver already available locally.' }
        'DnsRepair' { 'Clear the local DNS cache? Saved Wi-Fi passwords and IP settings are not intentionally changed.' }
        'DriverRescan' { 'Rescan hardware? Windows may automatically bind an available driver.' }
        'NetworkReset' { 'WARNING: This resets Winsock and TCP/IP and may disrupt internet, VPN, static IP and remote sessions. Do not run on an office-managed PC without IT approval or over a remote connection. Save work, record network settings and create a restore point first. Restart will be required. Continue?' }
        'SystemRepair' { 'Run DISM and SFC? This modifies Windows system files when necessary and may take a long time. DISM may need internet. Save work and keep the PC powered on.' }
        'RestorePoint' { 'Create a restore point? System Protection must be enabled; Windows may limit creation to one per day.' }
        'DriverInstall' { 'Only choose an extracted driver folder from your PC or device manufacturer, matching this Windows version and architecture. Back up drivers and create a restore point first. Windows will attempt to install compatible INF packages. Continue?' }
        default { $null }
    }
    if ($warning -and -not (Confirm $warning)) { return }
    if ($id -in @('DriverBackup','DriverInstall')) {
        $dialog=New-Object System.Windows.Forms.FolderBrowserDialog
        $dialog.Description = if($id -eq 'DriverBackup') {'Choose a destination folder for the driver backup.'} else {'Choose the extracted official driver folder.'}
        try { if ($dialog.ShowDialog($form) -ne 'OK') { return }; $folder=$dialog.SelectedPath } finally { $dialog.Dispose() }
    }
    $newLog=Join-Path $script:reportRoot ((Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-' + $id + '-' + [guid]::NewGuid().ToString('N').Substring(0,6) + '.txt')
    try {
        [System.IO.File]::WriteAllText($newLog,'')
        $argLine = '-NoLogo -NoProfile -ExecutionPolicy Bypass -File "' + $worker + '" -Action ' + $id + ' -LogPath "' + $newLog + '"'
        if ($folder) { $argLine += ' -Folder "' + $folder.TrimEnd('\') + $(if($folder -match '^[A-Za-z]:\\$') {'\\'} else {''}) + '"' }
        $script:process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $argLine -WindowStyle Hidden -PassThru -ErrorAction Stop
        $script:logPath=$newLog; $script:lastText=''; $script:runName=$label
        $output.Text='Starting operation...'; $status.Text='Running | ' + $label; SetBusy $true; $timer.Start()
    } catch { Alert ('Unable to start the operation: ' + $_.Exception.Message); $script:process=$null; SetBusy $false }
}
function RefreshLog {
    if ($null -eq $script:logPath) { return }
    try {
        $share = [System.IO.FileShare]::ReadWrite
        $stream = [System.IO.File]::Open($script:logPath,[System.IO.FileMode]::Open,[System.IO.FileAccess]::Read,$share)
        try { $reader=New-Object System.IO.StreamReader($stream,[System.Text.Encoding]::UTF8); try { $content=$reader.ReadToEnd() } finally { $reader.Dispose() } } finally { $stream.Dispose() }
        if ($content -and $content -ne $script:lastText) { $output.Text=$content; $output.SelectionStart=$output.TextLength; $output.ScrollToCaret(); $script:lastText=$content }
    } catch { } # A simultaneous log write may temporarily prevent reading; retry on next tick.
}
$timer=New-Object System.Windows.Forms.Timer; $timer.Interval=650
$timer.Add_Tick({
    RefreshLog
    if ($null -ne $script:process -and $script:process.HasExited) {
        $timer.Stop(); RefreshLog; $exitCode=$script:process.ExitCode; $script:process.Dispose(); $script:process=$null
        if ($exitCode -eq 0 -and $script:lastText -match 'FINISHED\. Review') { $status.Text='Finished | Review findings in the report.' }
        else { $status.Text='Attention | Review warnings or errors (exit ' + $exitCode + ').'; if (-not $script:lastText) { $output.Text='Worker returned no report. Check Windows PowerShell availability, script policy and administrator access.' } }
        SetBusy $false
    }
})
$save.Add_Click({
    if (-not $script:logPath) { return }; $d=New-Object System.Windows.Forms.SaveFileDialog; $d.Filter='Text report (*.txt)|*.txt'; $d.FileName=[IO.Path]::GetFileName($script:logPath)
    try { if($d.ShowDialog($form) -eq 'OK'){ Copy-Item -LiteralPath $script:logPath -Destination $d.FileName -Force; Alert 'Report saved.' } } catch { Alert $_.Exception.Message } finally { $d.Dispose() }
})
$open.Add_Click({ try { Start-Process explorer.exe -ArgumentList ('"' + $script:reportRoot + '"') } catch { Alert $_.Exception.Message } })
$devices.Add_Click({ try { Start-Process devmgmt.msc } catch { Alert $_.Exception.Message } })
$update.Add_Click({ try { Start-Process 'ms-settings:windowsupdate' } catch { Alert $_.Exception.Message } })
$form.Add_FormClosing({ param($sender,$eventArgs) if ($null -ne $script:process -and -not $script:process.HasExited) { $eventArgs.Cancel=$true; Alert 'An operation is running. Keep the PC powered on and allow it to finish before closing.' } })
[void]$form.ShowDialog()
$timer.Dispose(); $form.Dispose()
