PC REPAIR PRO | PORTABLE WINDOWS TOOLKIT | v1.0
================================================

QUICK START (HINGLISH)
1. ZIP file ko Extract All karo. Teeno program files ek folder mein rakho.
2. START-PC-REPAIR.cmd par double-click karo.
3. Windows administrator (UAC) prompt par Yes karo, if you trust the files.
4. Pehle Full PC Scan par click karo. Report padho.
5. Problem ke hisaab se relevant repair select karo. Confirmation padho.
6. Save report se TXT report export karo. Restart advised ho to apna work
   save karke Windows manually restart karo.

COMPATIBILITY
Designed for Windows 10 version 2004 (build 19041) and newer, and Windows 11,
with Windows PowerShell 5.1, .NET Framework / Windows Forms, and administrator
access. No separate Python, PowerShell 7, internet or installer is required
for launching and most local operations. Windows 10/11 x86 (where available),
x64 and ARM64 use the Windows-supplied native PowerShell and utilities.
Not validated by executing on Windows in the creation environment. Individual
PCs can differ in hardware, policies, OS version and available drivers.
Not intended for Windows 7/8, Windows Server Core, macOS, Linux or Windows S mode.
Managed computers, Group Policy, application control and security software can
block the tool. Do not override your organization's policies.

FEATURES
- Full PC Scan: selected OS/hardware, RAM, CPU, drive space, network, driver,
  audio and Bluetooth checks. Does not modify system configuration.
- Internet / Network Scan: adapter status, IP/DNS config, TCP connectivity
  test and DNS lookup. A failed test does not establish the cause by itself.
- Driver Diagnostics: PnP problem codes and third-party driver package list.
- Safe Quick Repair: flush DNS, hardware rescan, then network diagnostics.
- DNS Cache Repair: ipconfig /flushdns.
- Hardware Rescan: pnputil /scan-devices (Windows 10 2004+).
- Advanced Network Reset: captures current settings in the report, resets
  Winsock and TCP/IP, clears DNS. Restart manually. No automatic restoration.
- Windows System Repair: DISM /RestoreHealth, then SFC /scannow if DISM
  succeeds. DISM can need internet or a valid Windows repair source.
- Create Restore Point: attempts and verifies a new Windows restore point.
  Requires System Protection enabled and is subject to Windows limits.
- Backup Drivers: exports third-party INF packages to the selected directory.
- Install Local INF Drivers: uses Windows PnPUtil to add compatible INF
  packages from an extracted official manufacturer folder. No forced driver
  replacement, driver deletion or automatic driver downloads.
- Open Device Manager and Windows Update: Windows built-in interfaces.

IMPORTANT SAFETY / LIMITS
Do not run advanced network reset over remote access or on a static-IP/VPN
or office-managed PC without IT approval. It can break connectivity. Save
network settings and create a restore point before advanced repairs. A report
is not a complete network backup. Driver export is not a full system backup.
Back up important files separately. Use only manufacturer drivers matching the
PC model, Windows release and CPU architecture. Avoid third-party driver sites.
Do not interrupt DISM, SFC, or driver installation. No automatic restart.
Hardware faults, ISP issues, damaged routers and absent compatible driver files
may need manual action. Completion of an operation is not proof of a fix.

PRIVACY AND EXECUTION POLICY
Reports are stored locally in %LOCALAPPDATA%\PCRepairPro\Reports (under the
account used to elevate the application). They may contain MAC addresses,
IP addresses, device identifiers, process names and driver details. Review
and redact before sharing. The tool does not upload reports or collect them
remotely. Network diagnostics make test connections to 1.1.1.1 and look up
www.microsoft.com. DISM may contact Windows Update when needed.
The launcher uses process-scoped -ExecutionPolicy Bypass for these supplied
scripts only. It does not change the machine/user execution policy or disable
security tools. The scripts are plain text and can be inspected in Notepad.
They are unsigned. Only run trusted files; do not bypass organization controls.

TROUBLESHOOTING
If launch fails, verify all files are extracted, Windows PowerShell 5.1 is
available and you have administrator permission. If your IT policy blocks
scripts, ask your administrator. Do not lower security settings globally.
If a worker returns an error, use Open reports / Save report and inspect it.
For an old Windows 10 version, use Device Manager > Action > Scan for hardware
changes instead of automatic hardware rescan. Update Windows where supported.

MICROSOFT COMMAND REFERENCES
https://support.microsoft.com/en-us/windows/experience/connectivity-networking/fix-wi-fi-connection-issues-in-windows
https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/pnputil-command-syntax
https://support.microsoft.com/en-us/windows/experience/backup-recovery/using-system-file-checker-in-windows
https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/checkpoint-computer?view=powershell-5.1
