# Makes a stand-in for Photoshop: program.ps1 FOLDER. The program writes the name it got to
# opened.txt, waits, and puts house.tif over the file, as if it had been changed and saved
param($folder)
Add-Type -OutputType WindowsApplication -OutputAssembly "$folder\Stand-in.exe" -TypeDefinition @'
using System; using System.IO; using System.Threading;
public class StandIn { public static void Main(string[] a) {
  string dir = AppDomain.CurrentDomain.BaseDirectory;
  File.WriteAllText(dir + "opened.txt", Path.GetFileName(a[0]));
  Thread.Sleep(5000);
  File.Copy(dir + "house.tif", a[0], true); } }
'@
