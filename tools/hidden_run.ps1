# Starts a program on a desktop of its own that is never shown: its window draws, nothing of it comes up on the
# author's screen and it takes no focus. For every windowed Godot run of the agents (frames, probes).
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\hidden_run.ps1 -Log <file> [-TimeoutSec 600] -Exe <exe> -Line "<its arguments>"
#
# Waits for it, ends with its exit code (124: out of time, stopped). Its output goes to -Log. The environment
# (APPDATA) is the caller's.
param(
    [Parameter(Mandatory = $true)][string]$Exe,
    [string]$Line = "",
    [Parameter(Mandatory = $true)][string]$Log,
    [int]$TimeoutSec = 600
)
$ErrorActionPreference = "Stop"
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class HiddenRun {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct STARTUPINFO {
        public int cb; public string lpReserved; public string lpDesktop; public string lpTitle;
        public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
        public short wShowWindow, cbReserved2; public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError;
    }
    [StructLayout(LayoutKind.Sequential)]
    struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }
    [StructLayout(LayoutKind.Sequential)]
    struct SECURITY_ATTRIBUTES { public int nLength; public IntPtr lpSecurityDescriptor; public int bInheritHandle; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern IntPtr CreateDesktopW(string name, IntPtr device, IntPtr mode, int flags, uint access, IntPtr security);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern IntPtr CreateFileW(string name, uint access, uint share, ref SECURITY_ATTRIBUTES security, uint how, uint flags, IntPtr template);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool CreateProcessW(string app, System.Text.StringBuilder line, IntPtr a, IntPtr b, bool inherit, uint flags, IntPtr env, string dir, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
    [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr handle, uint ms);
    [DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr handle, out uint code);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateJobObjectW(IntPtr a, string name);
    [DllImport("kernel32.dll")] static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
    [DllImport("kernel32.dll")] static extern bool TerminateJobObject(IntPtr job, uint code);
    [DllImport("kernel32.dll")] static extern uint ResumeThread(IntPtr thread);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
    public static int Run(string exe, string line, string log, int sec) {
        IntPtr desk = CreateDesktopW("vysotka_hidden", IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
        if (desk == IntPtr.Zero) throw new Exception("CreateDesktop " + Marshal.GetLastWin32Error());
        var sa = new SECURITY_ATTRIBUTES(); sa.nLength = Marshal.SizeOf(sa); sa.bInheritHandle = 1;
        IntPtr file = CreateFileW(log, 0x40000000, 3, ref sa, 2, 0x80, IntPtr.Zero);
        if (file == new IntPtr(-1)) throw new Exception("log " + Marshal.GetLastWin32Error());
        var si = new STARTUPINFO(); si.cb = Marshal.SizeOf(si); si.lpDesktop = "vysotka_hidden";
        si.dwFlags = 0x100; si.hStdOutput = file; si.hStdError = file;
        PROCESS_INFORMATION pi;
        var full = new System.Text.StringBuilder("\"" + exe + "\" " + line);
        if (!CreateProcessW(null, full, IntPtr.Zero, IntPtr.Zero, true, 0x08000004, IntPtr.Zero, null, ref si, out pi))
            throw new Exception("CreateProcess " + Marshal.GetLastWin32Error());
        IntPtr job = CreateJobObjectW(IntPtr.Zero, null);
        AssignProcessToJobObject(job, pi.hProcess);
        ResumeThread(pi.hThread);
        uint code = 124;
        if (WaitForSingleObject(pi.hProcess, (uint)sec * 1000) == 0) GetExitCodeProcess(pi.hProcess, out code);
        else TerminateJobObject(job, 124);
        CloseHandle(file); CloseHandle(pi.hThread); CloseHandle(pi.hProcess); CloseHandle(job);
        return (int)code;
    }
}
'@
exit [HiddenRun]::Run((Resolve-Path $Exe).Path, $Line, [System.IO.Path]::GetFullPath($Log), $TimeoutSec)
