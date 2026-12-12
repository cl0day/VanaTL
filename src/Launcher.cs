// VanaTL.exe: içine gömülü PowerShell uygulamasını kullanıcı klasörüne açar ve çalıştırır.
using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("VanaTL")]
[assembly: AssemblyProduct("VanaTL")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

static class Launcher
{
    [STAThread]
    static void Main()
    {
        try
        {
            string dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "VanaTL", "app");
            Directory.CreateDirectory(dir);
            foreach (string name in new[] { "UsdTl.ps1", "etiket.js", "vana.ico" })
                using (Stream src = Assembly.GetExecutingAssembly().GetManifestResourceStream(name))
                using (FileStream dst = File.Create(Path.Combine(dir, name)))
                    src.CopyTo(dst);

            var info = new ProcessStartInfo(
                Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe"),
                "-NoProfile -ExecutionPolicy Bypass -STA -File \"" + Path.Combine(dir, "UsdTl.ps1") + "\"");
            info.UseShellExecute = false;
            info.CreateNoWindow = true;
            Process.Start(info);
        }
        catch (Exception e) { MessageBox.Show("VanaTL açılamadı: " + e.Message, "VanaTL"); }
    }
}
