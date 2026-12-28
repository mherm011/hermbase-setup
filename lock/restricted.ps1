# The lock on the Private folder. Used by launch.ps1, the HermBase app, and lock-private.ps1. Windows only.
# Keep this file ASCII: Windows PowerShell misreads other characters.
#
# It starts a program that Windows itself keeps out of a locked folder, along with everything that
# program starts. The program gets a "restricted" login: the person's own rights, minus any folder that
# denies restricted programs. Private denies them once lock-private.cmd has been run.
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Text;

public static class Restricted {
  [StructLayout(LayoutKind.Sequential)] struct SidAndAttributes { public IntPtr Sid; public uint Attributes; }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct StartupInfo {
    public int Size; public string Reserved, Desktop, Title; public int X, Y, Width, Height, Columns, Rows, Fill, Flags;
    public short Show, Reserved2; public IntPtr Reserved3, Input, Output, Error;
  }
  [StructLayout(LayoutKind.Sequential)] struct ProcessInfo { public IntPtr Process, Thread; public int ProcessId, ThreadId; }

  [DllImport("advapi32", SetLastError = true)] static extern bool OpenProcessToken(IntPtr process, uint access, out IntPtr token);
  [DllImport("advapi32", SetLastError = true)] static extern bool GetTokenInformation(IntPtr token, int kind, IntPtr buffer, int size, out int needed);
  [DllImport("advapi32", SetLastError = true)] static extern bool CreateRestrictedToken(IntPtr token, uint flags, uint disabledCount, IntPtr disabled,
    uint privilegeCount, IntPtr privileges, uint restrictedCount, SidAndAttributes[] restricted, out IntPtr result);
  [DllImport("advapi32", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool CreateProcessAsUser(IntPtr token, string program, StringBuilder command,
    IntPtr processAttributes, IntPtr threadAttributes, bool inherit, uint flags, IntPtr environment, string folder, ref StartupInfo startup, out ProcessInfo info);
  [DllImport("kernel32")] static extern IntPtr GetCurrentProcess();
  [DllImport("kernel32")] static extern uint WaitForSingleObject(IntPtr handle, uint milliseconds);
  [DllImport("kernel32")] static extern bool GetExitCodeProcess(IntPtr process, out int code);
  [DllImport("kernel32")] static extern bool SetConsoleCtrlHandler(IntPtr handler, bool add);

  static void Check(bool ok) { if (!ok) throw new Win32Exception(Marshal.GetLastWin32Error()); }

  static IntPtr Copy(SecurityIdentifier sid) {
    var bytes = new byte[sid.BinaryLength];
    sid.GetBinaryForm(bytes, 0);
    var memory = Marshal.AllocHGlobal(bytes.Length);
    Marshal.Copy(bytes, 0, memory, bytes.Length);
    return memory;
  }

  public static IntPtr Start(string command, string folder) {
    IntPtr token;
    Check(OpenProcessToken(GetCurrentProcess(), 0x8B, out token)); // Assign, duplicate, query and adjust defaults.
    int size;
    GetTokenInformation(token, 2, IntPtr.Zero, 0, out size); // 2 is the list of groups.
    var groups = Marshal.AllocHGlobal(size);
    Check(GetTokenInformation(token, 2, groups, size, out size));

    // Every access must now also be allowed for this list: the person, their groups, and "restricted".
    var list = new List<SidAndAttributes>();
    int step = Marshal.SizeOf(typeof(SidAndAttributes));
    for (int i = 0; i < Marshal.ReadInt32(groups); i++) {
      var group = (SidAndAttributes)Marshal.PtrToStructure(new IntPtr(groups.ToInt64() + IntPtr.Size + i * step), typeof(SidAndAttributes));
      if ((group.Attributes & 0x30) == 0) list.Add(new SidAndAttributes { Sid = group.Sid }); // Skips deny-only and integrity entries.
    }
    list.Add(new SidAndAttributes { Sid = Copy(WindowsIdentity.GetCurrent().User) });
    list.Add(new SidAndAttributes { Sid = Copy(new SecurityIdentifier("S-1-5-12")) });

    IntPtr restricted;
    Check(CreateRestrictedToken(token, 0, 0, IntPtr.Zero, 0, IntPtr.Zero, (uint)list.Count, list.ToArray(), out restricted));

    var startup = new StartupInfo();
    startup.Size = Marshal.SizeOf(startup);
    ProcessInfo info;
    Check(CreateProcessAsUser(restricted, null, new StringBuilder(command), IntPtr.Zero, IntPtr.Zero, true, 0, IntPtr.Zero, folder, ref startup, out info));
    return info.Process;
  }

  // Leaves Ctrl+C to the program that was started. Call it after starting, or that program ignores it too.
  public static void IgnoreCtrlC() { SetConsoleCtrlHandler(IntPtr.Zero, true); }
  public static bool Running(IntPtr process) { return WaitForSingleObject(process, 0) != 0; }
  public static int Wait(IntPtr process) {
    WaitForSingleObject(process, 0xFFFFFFFF);
    int code;
    GetExitCodeProcess(process, out code);
    return code;
  }
}

// The rules on a locked folder and on everything in it.
public static class FolderLock {
  static readonly SecurityIdentifier Programs = new SecurityIdentifier("S-1-5-12"); // Restricted programs.
  static readonly SecurityIdentifier Owner = new SecurityIdentifier("S-1-3-4");     // Whoever owns an item.
  static readonly SecurityIdentifier Person = WindowsIdentity.GetCurrent().User;
  static volatile bool changed;
  static FileSystemWatcher watcher;

  static bool IsFolder(string path) { return (File.GetAttributes(path) & FileAttributes.Directory) != 0; }
  static FileSystemSecurity Read(string path) {
    return IsFolder(path) ? (FileSystemSecurity)Directory.GetAccessControl(path, AccessControlSections.Access) : File.GetAccessControl(path, AccessControlSections.Access);
  }
  static void Write(string path, FileSystemSecurity rules) {
    if (rules is DirectorySecurity) Directory.SetAccessControl(path, (DirectorySecurity)rules);
    else File.SetAccessControl(path, (FileSecurity)rules);
  }

  // The folder and everything in it, parents first. Links are left alone, since what they lead to is elsewhere.
  static IEnumerable<string> Items(string folder, List<string> problems) {
    yield return folder;
    var inside = new string[0];
    try { inside = Directory.GetFileSystemEntries(folder); }
    catch (DirectoryNotFoundException) { }
    catch (Exception e) { problems.Add(folder + " (" + e.Message.Trim() + ")"); }
    foreach (var path in inside) {
      FileAttributes kind;
      try { kind = File.GetAttributes(path); }
      catch (FileNotFoundException) { continue; }
      catch (DirectoryNotFoundException) { continue; }
      catch (Exception e) { problems.Add(path + " (" + e.Message.Trim() + ")"); continue; }
      if ((kind & FileAttributes.ReparsePoint) != 0) continue;
      if ((kind & FileAttributes.Directory) == 0) yield return path;
      else foreach (var inner in Items(path, problems)) yield return inner;
    }
  }

  // Windows stops at the first rule that fits, so the refusal must come before anything that allows.
  static bool Locked(FileSystemSecurity rules) {
    bool refused = false, owner = false, allowed = false;
    foreach (FileSystemAccessRule rule in rules.GetAccessRules(true, true, typeof(SecurityIdentifier))) {
      if ((rule.PropagationFlags & PropagationFlags.InheritOnly) != 0) continue;
      if (rule.AccessControlType == AccessControlType.Allow) allowed = true;
      if (rule.IdentityReference.Equals(Owner)) owner = true;
      if (rule.IdentityReference.Equals(Programs) && rule.AccessControlType == AccessControlType.Deny && !allowed
        && (rule.FileSystemRights & FileSystemRights.FullControl) == FileSystemRights.FullControl) refused = true;
    }
    return refused && owner;
  }

  public static bool IsLocked(string path) { return Locked(Read(path)); }

  static void Refuse(string path, bool keepControl) {
    var rules = Read(path);
    var down = rules is DirectorySecurity ? InheritanceFlags.ContainerInherit | InheritanceFlags.ObjectInherit : InheritanceFlags.None;
    // The owner rule stops a program from using ownership to take the lock off. It would stop the person too
    // where an item gives them less than full control, so there they are given that right by name.
    if (keepControl) rules.AddAccessRule(new FileSystemAccessRule(Person, FileSystemRights.ChangePermissions | FileSystemRights.ReadPermissions, down, PropagationFlags.None, AccessControlType.Allow));
    rules.AddAccessRule(new FileSystemAccessRule(Owner, FileSystemRights.ReadPermissions, down, PropagationFlags.None, AccessControlType.Allow));
    rules.AddAccessRule(new FileSystemAccessRule(Programs, FileSystemRights.FullControl, down, PropagationFlags.None, AccessControlType.Deny));
    Write(path, rules);
  }

  static bool HasOwnRules(string path) {
    var rules = Read(path);
    return rules.AreAccessRulesProtected || rules.GetAccessRules(true, false, typeof(SecurityIdentifier)).Cast<FileSystemAccessRule>()
      .Any(r => !r.IdentityReference.Equals(Owner) && !r.IdentityReference.Equals(Programs));
  }

  // Locks everything and returns what could not be locked. Safe to repeat.
  public static string[] Lock(string folder) {
    Refuse(folder, HasOwnRules(folder)); // Writing it also hands the rules down to items moved in since the last time.
    var open = new List<string>();
    foreach (var path in Items(folder, open)) {
      try {
        if (!Locked(Read(path))) Refuse(path, true); // It has rules of its own that come first.
        if (!Locked(Read(path))) open.Add(path);
      }
      catch (FileNotFoundException) { }
      catch (DirectoryNotFoundException) { }
      catch (Exception e) { open.Add(path + " (" + e.Message.Trim() + ")"); }
    }
    return open.ToArray();
  }

  // Takes the lock off everything and returns what could not be unlocked.
  public static string[] Unlock(string folder) {
    var left = new List<string>();
    foreach (var path in Items(folder, left)) {
      try {
        var rules = Read(path);
        var mine = rules.GetAccessRules(true, false, typeof(SecurityIdentifier)).Cast<FileSystemAccessRule>().Any(r => r.IdentityReference.Equals(Owner) || r.IdentityReference.Equals(Programs));
        if (!mine) continue;
        rules.PurgeAccessRules(Owner);
        rules.PurgeAccessRules(Programs);
        Write(path, rules);
      } catch (Exception e) { left.Add(path + " (" + e.Message.Trim() + ")"); }
    }
    return left.ToArray();
  }

  // Notices items that are added or moved in.
  public static void Watch(string folder) {
    watcher = new FileSystemWatcher(folder) { IncludeSubdirectories = true, NotifyFilter = NotifyFilters.FileName | NotifyFilters.DirectoryName };
    FileSystemEventHandler note = (s, e) => { changed = true; };
    watcher.Created += note;
    watcher.Renamed += (s, e) => { changed = true; };
    watcher.Error += (s, e) => { changed = true; };
    watcher.EnableRaisingEvents = true;
  }
  public static bool TakeChange() { var was = changed; changed = false; return was; }
}
'@

# Locks a folder, then has a restricted program try it. Throws unless everything in it is refused.
function Lock-Folder([string]$Folder) {
  $open = [FolderLock]::Lock($Folder)
  if ($open.Count) { throw "$($open.Count) items could not be locked, starting with $($open[0])" }
  $env:HERMBASE_LOCK_TEST = $Folder
  $refused = [Restricted]::Wait([Restricted]::Start('cmd.exe /d /c dir "%HERMBASE_LOCK_TEST%" >nul 2>nul', $PSScriptRoot)) -ne 0
  $works = [Restricted]::Wait([Restricted]::Start('cmd.exe /d /c dir . >nul 2>nul', $PSScriptRoot)) -eq 0
  $env:HERMBASE_LOCK_TEST = $null
  if (-not $refused) { throw 'A test program was not refused.' }
  if (-not $works) { throw 'A test program was refused everywhere, so the test says nothing.' }
}

# Says that the person locked Private on this device, in case the folder is ever replaced.
$LockNote = Join-Path $env:USERPROFILE '.hermbase-lock'

# Runs a command as a restricted program, waits for it, and returns its exit code.
# Throws without starting it if Private should be locked but cannot be.
function Invoke-Restricted([string]$Root, [string]$Command, [string]$Folder, [scriptblock]$WhileRunning) {
  $private = Join-Path $Root 'Private'
  $on = (Test-Path -LiteralPath $LockNote) -or ((Test-Path -LiteralPath $private) -and [FolderLock]::IsLocked($private))
  if ($on) {
    [FolderLock]::Watch($private)
    Lock-Folder $private
    $env:HERMBASE_LOCKED = 'on'
  }
  else {
    $env:HERMBASE_LOCKED = 'not-set-up'
    Write-Host 'Private is not locked on this device yet. To lock it, run lock-private.cmd in HermBot\system\lock.'
  }
  $program = [Restricted]::Start($Command, $Folder)
  $env:HERMBASE_LOCKED = $null
  [Restricted]::IgnoreCtrlC()
  $problem = ''
  while ([Restricted]::Running($program)) {
    if ($WhileRunning) { . $WhileRunning }
    # A file moved into Private keeps its old permissions until the lock is put on it too.
    if ($on -and [FolderLock]::TakeChange()) {
      try { $problem = [FolderLock]::Lock($private) -join ', ' } catch { $problem = "$_" }
    }
    Start-Sleep -Milliseconds 300
  }
  # Said at the end, because the program may be using the whole window.
  if ($problem) { Write-Host "Some of Private could not be locked: $problem" }
  [Restricted]::Wait($program)
}
