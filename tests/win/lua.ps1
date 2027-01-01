# Uses the Lua that comes with darktable. BIN is the folder with darktable.exe.
#   lua.ps1 BIN check FILE...   syntax check
#   lua.ps1 BIN run FILE        run a file
param([string]$bin,[string]$mode,[Parameter(ValueFromRemainingArguments=$true)][string[]]$files)
Add-Type @'
using System; using System.Runtime.InteropServices;
public class L {
 [DllImport("kernel32.dll", CharSet=CharSet.Unicode)] public static extern bool SetDllDirectory(string d);
 const string D="lua54.dll"; const CallingConvention C=CallingConvention.Cdecl;
 [DllImport(D,CallingConvention=C)] public static extern IntPtr luaL_newstate();
 [DllImport(D,CallingConvention=C)] public static extern void luaL_openlibs(IntPtr l);
 [DllImport(D,CallingConvention=C)] public static extern int luaL_loadfilex(IntPtr l,[MarshalAs(UnmanagedType.LPStr)] string f,IntPtr m);
 [DllImport(D,CallingConvention=C)] public static extern int lua_pcallk(IntPtr l,int n,int r,int h,IntPtr c,IntPtr k);
 [DllImport(D,CallingConvention=C)] public static extern IntPtr lua_tolstring(IntPtr l,int i,IntPtr len);
 [DllImport(D,CallingConvention=C)] public static extern void lua_settop(IntPtr l,int i);
 public static string S(IntPtr l){ return Marshal.PtrToStringAnsi(lua_tolstring(l,-1,IntPtr.Zero)); }
}
'@
[L]::SetDllDirectory($bin)|Out-Null; $bad=0
$l=[L]::luaL_newstate(); [L]::luaL_openlibs($l)
foreach($f in $files){
  $r=[L]::luaL_loadfilex($l,$f,[IntPtr]::Zero)
  if($r -eq 0 -and $mode -eq 'run'){ $r=[L]::lua_pcallk($l,0,0,0,[IntPtr]::Zero,[IntPtr]::Zero) }
  if($r -ne 0){ Write-Output ("ERROR "+[L]::S($l)); $bad=1 } elseif($mode -eq 'check'){ Write-Output "ok $f" }
  [L]::lua_settop($l,0) }
exit $bad
