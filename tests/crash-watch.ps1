# Attached to the test darktable by run-layout-probe.sh (WATCH=1). On an access
# violation it writes the address and the code addresses on that thread's stack as
# module+offset. Needed because darktable's libraries swallow the crash before
# Windows can log it.
param([int]$id, [string]$out)
Add-Type @'
using System; using System.IO; using System.Text; using System.Diagnostics; using System.Runtime.InteropServices;
public class Dbg {
  [DllImport("kernel32", SetLastError=true)] static extern bool DebugActiveProcess(int p);
  [DllImport("kernel32")] static extern bool DebugSetProcessKillOnExit(bool k);
  [DllImport("kernel32", SetLastError=true)] static extern bool WaitForDebugEvent(IntPtr e, uint ms);
  [DllImport("kernel32")] static extern bool ContinueDebugEvent(int p, int t, uint s);
  [DllImport("kernel32")] static extern IntPtr OpenThread(uint a, bool i, int t);
  [DllImport("kernel32")] static extern bool GetThreadContext(IntPtr h, IntPtr c);
  [DllImport("kernel32")] static extern bool ReadProcessMemory(IntPtr h, IntPtr a, byte[] b, IntPtr n, out IntPtr r);
  static string Name(Process p, long a) {
    foreach (ProcessModule m in p.Modules) { long b = m.BaseAddress.ToInt64();
      if (a >= b && a < b + m.ModuleMemorySize) return m.ModuleName + "+0x" + (a - b).ToString("x"); }
    return null; }
  public static void Run(int id, string file) {
    var log = new StreamWriter(file) { AutoFlush = true };
    if (!DebugActiveProcess(id)) { log.WriteLine("attach failed " + Marshal.GetLastWin32Error()); return; }
    DebugSetProcessKillOnExit(false); log.WriteLine("attached");
    IntPtr e = Marshal.AllocHGlobal(256); int seen = 0;
    while (true) {
      if (!WaitForDebugEvent(e, 1000)) continue;
      int code = Marshal.ReadInt32(e), pid = Marshal.ReadInt32(e, 4), tid = Marshal.ReadInt32(e, 8); uint go = 0x00010002;
      if (code == 5) { log.WriteLine("exit 0x" + Marshal.ReadInt32(e, 16).ToString("x")); ContinueDebugEvent(pid, tid, go); return; }
      if (code == 1) {
        uint ex = (uint)Marshal.ReadInt32(e, 16);
        if (ex != 0x80000003) go = 0x80010001;
        if ((ex == 0xC0000005 || ex == 0xC0000374) && seen++ < 4) {
          var p = Process.GetProcessById(pid); long at = Marshal.ReadInt64(e, 32);
          log.WriteLine("== 0x" + ex.ToString("x") + " " + DateTime.Now.ToString("HH:mm:ss") + " thread " + tid + (tid == p.Threads[0].Id ? " (main)" : "")
            + " access " + Marshal.ReadInt64(e, 48) + " at 0x" + Marshal.ReadInt64(e, 56).ToString("x"));
          log.WriteLine("ip " + (Name(p, at) ?? "0x" + at.ToString("x")));
          IntPtr raw = Marshal.AllocHGlobal(1248), c = new IntPtr((raw.ToInt64() + 15) & ~15L);
          Marshal.WriteInt32(c, 0x30, 0x10000B);
          if (GetThreadContext(OpenThread(0x1FFFFF, false, tid), c)) {
            long sp = Marshal.ReadInt64(c, 0x98); var b = new byte[8]; IntPtr r; int n = 0;
            for (long a = sp; a < sp + 0x6000 && n < 90; a += 8) {
              if (!ReadProcessMemory(p.Handle, new IntPtr(a), b, new IntPtr(8), out r)) break;
              string s = Name(p, BitConverter.ToInt64(b, 0)); if (s != null) { log.WriteLine("  " + s); n++; } }
          }
        }
      }
      ContinueDebugEvent(pid, tid, go);
    }
  }
}
'@
[Dbg]::Run($id, $out)
