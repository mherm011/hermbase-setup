// HermBase.exe: opens Dashboard, the app with Claude in it. Built by build.ps1 with the compiler that comes with Windows (C# 5).
// It is the only way to open the app. It runs the installed start.ps1, which is in a folder locked against agents.
// That script shows its own message if something goes wrong, and only opens another page if the app is already running.
using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("HermBase")]
[assembly: AssemblyProduct("HermBase")]

static class Opener {
  static readonly string Project = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, @"Public\projects\full-dashboard");
  static readonly string App = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"HermBase Dashboard\app");

  [STAThread] static int Main() {
    Application.EnableVisualStyles();
    bool first;
    using (new Mutex(true, "HermBase-opener", out first)) {
      if (!first) return 0; // It is already opening.
      try { return Open(); }
      catch (Exception e) { return Fail(e.Message); }
    }
  }

  static int Open() {
    var script = Path.Combine(App, "start.ps1");
    if (!File.Exists(script)) {
      var install = Path.Combine(Project, "install.cmd");
      return Fail(File.Exists(install)
        ? "Dashboard is not installed yet. Double-click this file, then open HermBase again:\n\n" + install
        : "Dashboard is not in this HermBase folder. It belongs in\n\n" + Project);
    }
    var start = new ProcessStartInfo(Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe"),
      "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File \"" + script + "\"");
    start.UseShellExecute = false;
    start.CreateNoWindow = true;
    start.WorkingDirectory = App;
    Process.Start(start).WaitForExit(5000); // Until then, a second double-click does nothing.
    return 0;
  }

  static int Fail(string text) {
    var instead = Environment.GetEnvironmentVariable("HERMBASE_OPEN_TO"); // For tests: write the message here and show no window.
    if (string.IsNullOrEmpty(instead)) MessageBox.Show(text, "HermBase", MessageBoxButtons.OK, MessageBoxIcon.Warning);
    else File.AppendAllText(instead, "FAILED " + text + "\n");
    return 1;
  }
}
