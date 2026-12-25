# Distinguish a failed application self-test from an unavailable desktop shell
# with an independent Win32 control using a stock window class and icon.
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class ShellControl {
    [DllImport("user32.dll", CharSet=CharSet.Unicode)]
    static extern IntPtr CreateWindowExW(int x, string cls, string name, int style, int left, int top, int w, int h, IntPtr owner, IntPtr menu, IntPtr module, IntPtr param);
    [DllImport("user32.dll")] static extern IntPtr LoadIconW(IntPtr h, IntPtr id);
    [DllImport("user32.dll")] static extern bool DestroyWindow(IntPtr h);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindowW(string cls, string name);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [StructLayout(LayoutKind.Sequential,Size=976)]
    struct IconData { public uint Size; public IntPtr Hwnd; public uint ID, Flags, Callback; public IntPtr Icon; }
    [DllImport("shell32.dll",SetLastError=true)] static extern bool Shell_NotifyIconW(uint op,ref IconData icon);
    public static bool Test() {
        uint pid;
        GetWindowThreadProcessId(FindWindowW("Shell_TrayWnd",null),out pid);
        if (pid != 0) Console.WriteLine("Shell owner: " + System.Diagnostics.Process.GetProcessById((int)pid).ProcessName);
        var none=IntPtr.Zero;
        var hwnd=CreateWindowExW(0,"STATIC","Tray check",0,0,0,0,0,none,none,none,none);
        var data=new IconData { Size=976, Hwnd=hwnd, ID=42, Flags=2, Icon=LoadIconW(none,(IntPtr)32512) };
        if(hwnd==none || data.Icon==none)throw new Exception("Invalid control window or icon");
        try {
            bool added=Shell_NotifyIconW(0,ref data);
            Console.WriteLine("Control icon registered: " + added + ", Win32 code: " + Marshal.GetLastWin32Error());
            if(added)Shell_NotifyIconW(2,ref data);
            return added;
        } finally { DestroyWindow(hwnd); }
    }
}
'@
[ShellControl]::Test()
