# PC Repair Pro

Portable Windows diagnostics and repair toolkit written in Windows PowerShell 5.1 with a Windows Forms interface. No installer or extra runtime required on compatible Windows PCs.

**Version:** 1.0.0 (initial source release; Windows runtime testing pending).

## Features

- Read-only PC, network, driver, audio, Bluetooth and performance diagnostics.
- DNS cache repair and hardware rescan.
- Advanced Winsock/TCP-IP reset with confirmation.
- DISM and SFC Windows system file repair.
- Driver export and installation from trusted local INF packages.
- System restore point creation (subject to Windows configuration).
- Local diagnostic reports.

## Quick start

1. [Download the source ZIP](https://github.com/faisalindowood-sketch/PC-Repair-Pro/archive/refs/heads/main.zip) or use **Code → Download ZIP**.
2. Extract the archive completely. Keep the two `.ps1` files and `.cmd` launcher together.
3. Review the scripts. Double-click `START-PC-REPAIR.cmd` and approve the Windows administrator prompt if you trust the code.
4. Run **Full PC Scan** first, then choose a relevant repair. Save your work before any manual restart.

## Compatibility

Designed for Windows 10 version 2004 or newer and Windows 11, Windows PowerShell 5.1, Windows Forms and administrator access. Windows runtime and hardware compatibility have not been verified; x86, x64 and ARM64 are intended targets, not certified platforms. Managed PC policies may prevent execution. Windows 7/8, Linux and macOS are not supported.

## Safety and privacy

Back up important data before making changes. Do not reset a remote, static-IP, VPN or managed office connection without appropriate approval and a recovery plan. Repair may fail because of hardware, ISP or driver issues. Only install official drivers matching your hardware and OS. The launcher uses process-scoped ExecutionPolicy Bypass; it does not change the global policy. Scripts are unsigned. Do not bypass organizational security controls.

Reports are stored locally in `%LOCALAPPDATA%\PCRepairPro\Reports` and may contain device identifiers, IP and MAC addresses. Redact them before sharing. Network diagnosis contacts public endpoints; Windows repair may use Windows Update. No automatic restart or remote report upload is implemented.

See [the full user guide](README.txt) for detailed instructions, limitations and Microsoft command references.

## Source layout

| File | Purpose |
| --- | --- |
| `PC-Repair-Pro.ps1` | Windows Forms interface and action dispatch |
| `Repair-Worker.ps1` | Diagnostic and repair operations |
| `START-PC-REPAIR.cmd` | Portable launcher |
| `README.txt` | Full operating guide |

## Contributing

Bug reports and pull requests are welcome. Include the Windows build, CPU architecture, PowerShell version and redacted error messages. Never post private diagnostic reports, credentials or product keys. Test repair changes in a disposable VM first. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). Provided as-is, without warranty.
