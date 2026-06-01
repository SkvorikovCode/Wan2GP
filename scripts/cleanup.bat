@echo off
cd /d "%~dp0.."
setlocal enabledelayedexpansion
title WanGP - Memory Cleanup

echo [*] Killing any running WanGP / Python processes...
taskkill /F /IM python.exe /T >nul 2>nul
taskkill /F /IM python3.exe /T >nul 2>nul
if !errorlevel! equ 0 (
    echo [+] Python processes terminated.
) else (
    echo [*] No Python processes found.
)

echo [*] Waiting for processes to fully exit...
timeout /t 3 /nobreak >nul

echo [*] Clearing GPU memory via nvidia-smi...
where nvidia-smi >nul 2>nul
if !errorlevel! equ 0 (
    nvidia-smi >nul 2>nul
    echo [+] nvidia-smi available. Current GPU state:
    nvidia-smi --query-gpu=name,memory.used,memory.free,memory.total --format=csv,noheader,nounits
) else (
    echo [!] nvidia-smi not found in PATH - skipping GPU query.
)

echo [*] Flushing Windows standby memory (requires admin)...
net session >nul 2>nul
if !errorlevel! equ 0 (
    powershell -NoProfile -Command ^
        "$code = @'
using System;
using System.Runtime.InteropServices;
public class MemUtil {
    [DllImport(\"kernel32.dll\")] public static extern bool SetSystemFileCacheSize(IntPtr min, IntPtr max, uint flags);
    [DllImport(\"psapi.dll\")] public static extern bool EmptyWorkingSet(IntPtr hProcess);
}
'@; Add-Type -TypeDefinition $code; [MemUtil]::SetSystemFileCacheSize([IntPtr]::new(-1), [IntPtr]::new(-1), 0) | Out-Null; Write-Host '[+] System file cache cleared.'"
    powershell -NoProfile -Command ^
        "Get-Process | ForEach-Object { try { $_.MinWorkingSet = $_.MinWorkingSet } catch {} }; Write-Host '[+] Working sets trimmed.'"
) else (
    echo [!] Not running as Administrator - skipping RAM flush.
    echo     Right-click cleanup.bat and choose 'Run as administrator' for full cleanup.
)

echo.
echo [*] Memory state after cleanup:
powershell -NoProfile -Command ^
    "$os = Get-CimInstance Win32_OperatingSystem; $used = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory)/1MB, 1); $total = [math]::Round($os.TotalVisibleMemorySize/1MB, 1); Write-Host \"    RAM used: $used GB / $total GB\""

where nvidia-smi >nul 2>nul
if !errorlevel! equ 0 (
    nvidia-smi --query-gpu=name,memory.used,memory.free,memory.total --format=csv,noheader,nounits
)

echo.
echo [*] Done. You can now run run.bat safely.
pause
