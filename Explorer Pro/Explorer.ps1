<#
 PowerShell File Explorer clone - Windows 11 style (Windows Forms)
 Run:  Explorer.bat   or   powershell -STA -File .\Explorer.ps1 [-Start C:\Folder] [-Theme Auto|Light|Dark]
#>
param([string]$Start, [switch]$Child, [switch]$CreateShortcut, [int]$PosX = -32768, [int]$PosY = -32768, [ValidateSet('Auto','Light','Dark')][string]$Theme = 'Auto')

if (-not $Child -and -not $CreateShortcut) {
    $a = @('-STA','-NoProfile','-ExecutionPolicy','Bypass','-WindowStyle','Hidden','-File',"`"$PSCommandPath`"",'-Child','-Theme',$Theme)
    if ($Start) { $a += @('-Start', "`"$Start`"") }
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList $a
    return
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing, Microsoft.VisualBasic
[System.Windows.Forms.Application]::EnableVisualStyles()

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Drawing;
public class Shell {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Auto)]
  public struct SHFILEINFO { public IntPtr hIcon; public int iIcon; public uint dwAttributes;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=260)] public string szDisplayName;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=80)] public string szTypeName; }
  [DllImport("shell32.dll", CharSet=CharSet.Auto)] static extern IntPtr SHGetFileInfo(string p, uint a, ref SHFILEINFO fi, uint cb, uint f);
  [DllImport("shell32.dll", EntryPoint="#727")] static extern int SHGetImageList(int list, ref Guid riid, out IntPtr ppv);
  [DllImport("comctl32.dll")] static extern IntPtr ImageList_GetIcon(IntPtr himl, int i, int flags);
  [DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr h);
  public static Icon GetIcon(string path, bool large, bool useAttrs, uint attrs) {
    SHFILEINFO fi = new SHFILEINFO(); uint f = 0x100 | (large ? 0u : 1u) | (useAttrs ? 0x10u : 0u);
    SHGetFileInfo(path, attrs, ref fi, (uint)Marshal.SizeOf(fi), f);
    if (fi.hIcon == IntPtr.Zero) return null;
    Icon ic = (Icon)Icon.FromHandle(fi.hIcon).Clone(); DestroyIcon(fi.hIcon); return ic;
  }
  // 48px "extra large" system icon
  public static Icon GetIconXL(string path, bool useAttrs, uint attrs) {
    try {
      SHFILEINFO fi = new SHFILEINFO(); uint f = 0x4000 | (useAttrs ? 0x10u : 0u);
      SHGetFileInfo(path, attrs, ref fi, (uint)Marshal.SizeOf(fi), f);
      Guid iid = new Guid("46EB5926-582E-4017-9FDF-E8998DAA0950"); IntPtr himl;
      if (SHGetImageList(2, ref iid, out himl) != 0) return null;
      IntPtr h = ImageList_GetIcon(himl, fi.iIcon, 0);
      if (h == IntPtr.Zero) return null;
      Icon ic = (Icon)Icon.FromHandle(h).Clone(); DestroyIcon(h); return ic;
    } catch (Exception) { return null; }
  }
  [DllImport("shell32.dll", CharSet=CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr v);
  [StructLayout(LayoutKind.Sequential)] struct POINT { public int X, Y; }
  [DllImport("user32.dll")] static extern IntPtr MonitorFromPoint(POINT pt, uint flags);
  [DllImport("shcore.dll")] static extern int GetDpiForMonitor(IntPtr hmon, int type, out uint dx, out uint dy);
  // returns true when per-monitor v2 awareness is active
  public static bool SetDpiAware() {
    try { if (SetProcessDpiAwarenessContext((IntPtr)(-4))) return true; } catch (Exception) { }
    try { SetProcessDPIAware(); } catch (Exception) { }
    return false;
  }
  public static int DpiAtPoint(int x, int y) {
    try { POINT p = new POINT(); p.X = x; p.Y = y; IntPtr m = MonitorFromPoint(p, 2); uint dx, dy; if (GetDpiForMonitor(m, 0, out dx, out dy) == 0) return (int)dx; } catch (Exception) { }
    return 96;
  }
  [DllImport("shell32.dll")] static extern int SHGetKnownFolderPath(ref Guid rfid, uint flags, IntPtr token, out IntPtr path);
  public static string KnownFolder(string guid) {
    try { Guid g = new Guid(guid); IntPtr p; if (SHGetKnownFolderPath(ref g, 0, IntPtr.Zero, out p) != 0) return null;
      string s = Marshal.PtrToStringUni(p); Marshal.FreeCoTaskMem(p); return s; } catch (Exception) { return null; }
  }
  public static Icon GetIconJumbo(string path, bool useAttrs, uint attrs) {
    try {
      SHFILEINFO fi = new SHFILEINFO(); uint f = 0x4000 | (useAttrs ? 0x10u : 0u);
      SHGetFileInfo(path, attrs, ref fi, (uint)Marshal.SizeOf(fi), f);
      Guid iid = new Guid("46EB5926-582E-4017-9FDF-E8998DAA0950"); IntPtr himl;
      if (SHGetImageList(4, ref iid, out himl) != 0) return null;
      IntPtr h = ImageList_GetIcon(himl, fi.iIcon, 0);
      if (h == IntPtr.Zero) return null;
      Icon ic = (Icon)Icon.FromHandle(h).Clone(); DestroyIcon(h); return ic;
    } catch (Exception) { return null; }
  }
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
  struct SHSTOCKICONINFO { public uint cbSize; public IntPtr hIcon; public int iSysImageIndex; public int iIcon; [MarshalAs(UnmanagedType.ByValTStr, SizeConst=260)] public string szPath; }
  [DllImport("shell32.dll", CharSet=CharSet.Unicode)] static extern int SHGetStockIconInfo(uint siid, uint flags, ref SHSTOCKICONINFO sii);
  public static Icon GetStockIcon(uint id, bool large) {
    try {
      SHSTOCKICONINFO sii = new SHSTOCKICONINFO(); sii.cbSize = (uint)Marshal.SizeOf(typeof(SHSTOCKICONINFO));
      if (SHGetStockIconInfo(id, 0x100 | (large ? 0u : 1u), ref sii) != 0 || sii.hIcon == IntPtr.Zero) return null;
      Icon ic = (Icon)Icon.FromHandle(sii.hIcon).Clone(); DestroyIcon(sii.hIcon); return ic;
    } catch (Exception) { return null; }
  }
  [DllImport("user32.dll", CharSet=CharSet.Unicode, EntryPoint="SystemParametersInfoW")] static extern bool SystemParametersInfo(uint a, uint b, string p, uint f);
  public static bool SetWallpaper(string path) { try { return SystemParametersInfo(20, 0, path, 3); } catch (Exception) { return false; } }
  public static string GetTypeName(string path, uint attrs) {
    SHFILEINFO fi = new SHFILEINFO(); SHGetFileInfo(path, attrs, ref fi, (uint)Marshal.SizeOf(fi), 0x400 | 0x10); return fi.szTypeName;
  }
}
'@
$script:pmv2 = [Shell]::SetDpiAware()

Add-Type -ReferencedAssemblies System.Drawing, System.Windows.Forms -TypeDefinition @'
using System; using System.Collections.Generic; using System.IO; using System.Threading; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Runtime.InteropServices; using System.Windows.Forms;
public class ItemTag { public DateTime Date; public string Path; public bool Dir; public string Key; public long Len; public string Sub; public double Free; public double Total; }
public static class UI {
  static readonly string[] PerFile = { ".exe", ".lnk", ".ico", ".msi", ".scr" };
  static readonly HashSet<string> CodeNames = new HashSet<string> { "src", "source", "sources", "code", "repos", "repo", "projects", "project", "dev", "development", "git", "github", "workspace", "scripts", "node_modules", ".git", ".vscode" };
  public static string[] DistinctExts(FileSystemInfo[] infos) {
    HashSet<string> h = new HashSet<string>();
    foreach (FileSystemInfo i in infos) { if (!(i is DirectoryInfo)) h.Add(i.Extension.ToLowerInvariant()); }
    string[] r = new string[h.Count]; h.CopyTo(r); return r;
  }
  // builds every row in compiled code (thousands of files in milliseconds); "special" gets rows that need their own icon
  public static ListViewItem[] MakeItems(FileSystemInfo[] infos, bool showExt, Dictionary<string, string> extKey, Dictionary<string, string> extType, string dirKey, Color dim, string[] cut, List<ListViewItem> special) {
    HashSet<string> cutSet = new HashSet<string>(cut, StringComparer.OrdinalIgnoreCase);
    List<ListViewItem> r = new List<ListViewItem>(infos.Length);
    foreach (FileSystemInfo i in infos) {
      bool dir = i is DirectoryInfo; string name = i.Name; string key = dirKey; string type = "File folder"; string size = ""; long len = 0; bool sp = false;
      if (dir) { if ((i.Attributes & (FileAttributes.ReadOnly | FileAttributes.System)) != 0 || CodeNames.Contains(name.ToLowerInvariant())) sp = true; }
      else {
        string ext = i.Extension.ToLowerInvariant();
        try { len = ((FileInfo)i).Length; } catch (Exception) { len = 0; }
        if (Array.IndexOf(PerFile, ext) >= 0) sp = true; else if (extKey.ContainsKey(ext)) key = extKey[ext];
        type = extType.ContainsKey(ext) ? extType[ext] : "File";
        size = string.Format("{0:N0} KB", (len + 1023) / 1024);
        if (!showExt && ext.Length > 0) { string b = Path.GetFileNameWithoutExtension(name); if (b.Length > 0) name = b; }
      }
      ListViewItem it = new ListViewItem(name); it.ImageKey = key;
      it.SubItems.Add(i.LastWriteTime.ToString("g")); it.SubItems.Add(type); it.SubItems.Add(size);
      ItemTag t = new ItemTag(); t.Path = i.FullName; t.Dir = dir; t.Key = key; t.Len = len; t.Date = i.LastWriteTime; it.Tag = t;
      if ((i.Attributes & FileAttributes.Hidden) != 0 || cutSet.Contains(i.FullName)) it.ForeColor = dim;
      if (sp) special.Add(it);
      r.Add(it);
    }
    return r.ToArray();
  }
  public static double S = 1.0;
  [StructLayout(LayoutKind.Sequential)] struct HDITEM { public int mask; public int cxy; public IntPtr pszText; public IntPtr hbm; public int cchTextMax; public int fmt; public IntPtr lParam; public int iImage; public int iOrder; public uint type; public IntPtr pvFilter; public uint state; }
  [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
  [DllImport("uxtheme.dll", CharSet=CharSet.Unicode)] static extern int SetWindowTheme(IntPtr h, string a, string b);
  [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, ref HDITEM l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, string l);
  public static GraphicsPath Round(Rectangle r, int d) {
    GraphicsPath p = new GraphicsPath(); int dd = d * 2;
    p.AddArc(r.X, r.Y, dd, dd, 180, 90); p.AddArc(r.Right - dd, r.Y, dd, dd, 270, 90);
    p.AddArc(r.Right - dd, r.Bottom - dd, dd, dd, 0, 90); p.AddArc(r.X, r.Bottom - dd, dd, dd, 90, 90);
    p.CloseFigure(); return p;
  }
  public static void Chrome(IntPtr h, bool dark, int color) {
    try { int v = dark ? 1 : 0; DwmSetWindowAttribute(h, 20, ref v, 4); DwmSetWindowAttribute(h, 19, ref v, 4); int c = color; DwmSetWindowAttribute(h, 35, ref c, 4); } catch (Exception) { }
  }
  public static void Theme(IntPtr h, bool dark) { try { SetWindowTheme(h, dark ? "DarkMode_Explorer" : "Explorer", null); } catch (Exception) { } }
  [DllImport("shlwapi.dll", CharSet=CharSet.Unicode)] static extern int StrCmpLogicalW(string a, string b);
  static int Cmp(int col, FileSystemInfo a, FileSystemInfo b) {
    if (col == 1) return DateTime.Compare(a.LastWriteTime, b.LastWriteTime);
    if (col == 2) return string.Compare(a.Extension, b.Extension, StringComparison.OrdinalIgnoreCase);
    if (col == 3) { long la = (a is FileInfo) ? ((FileInfo)a).Length : 0; long lb = (b is FileInfo) ? ((FileInfo)b).Length : 0; return la.CompareTo(lb); }
    return StrCmpLogicalW(a.Name, b.Name);
  }
  public static FileSystemInfo[] SortInfos(FileSystemInfo[] items, int col, bool asc) {
    List<FileSystemInfo> d = new List<FileSystemInfo>(); List<FileSystemInfo> f = new List<FileSystemInfo>();
    foreach (FileSystemInfo i in items) { if (i is DirectoryInfo) d.Add(i); else f.Add(i); }
    int dir = asc ? 1 : -1; int dcol = (col == 1) ? 1 : 0;
    d.Sort(delegate(FileSystemInfo a, FileSystemInfo b) { int r = Cmp(dcol, a, b); if (r != 0) return r * dir; return StrCmpLogicalW(a.Name, b.Name); });
    f.Sort(delegate(FileSystemInfo a, FileSystemInfo b) { int r = Cmp(col, a, b); if (r != 0) return r * dir; return StrCmpLogicalW(a.Name, b.Name); });
    List<FileSystemInfo> all = new List<FileSystemInfo>(d); all.AddRange(f); return all.ToArray();
  }
  public static FileSystemInfo[] ListDir(string path, bool showHidden) {
    List<FileSystemInfo> r = new List<FileSystemInfo>();
    foreach (FileSystemInfo i in new DirectoryInfo(path).GetFileSystemInfos()) {
      if (!showHidden && (i.Attributes & (FileAttributes.Hidden | FileAttributes.System)) != 0) continue;
      r.Add(i);
    }
    return r.ToArray();
  }
  public static void RoundCorners(IntPtr h) { try { int v = 2; DwmSetWindowAttribute(h, 33, ref v, 4); } catch (Exception) { } }
  [DllImport("uxtheme.dll", EntryPoint="#135")] static extern int SetPreferredAppMode(int m);
  [DllImport("uxtheme.dll", EntryPoint="#136")] static extern void FlushMenuThemes();
  public static void AppMode(bool dark) { try { SetPreferredAppMode(dark ? 2 : 0); FlushMenuThemes(); } catch (Exception) { } }
  public static void ThemeList(IntPtr lv, bool dark) {
    try { Theme(lv, dark); IntPtr hdr = SendMessage(lv, 0x101F, IntPtr.Zero, IntPtr.Zero);
      if (hdr != IntPtr.Zero) SetWindowTheme(hdr, dark ? "DarkMode_ItemsView" : "ItemsView", null); } catch (Exception) { }
  }
  public static void SelectName(IntPtr lv, int len) { try { IntPtr ed = SendMessage(lv, 0x1018, IntPtr.Zero, IntPtr.Zero); if (ed != IntPtr.Zero) SendMessage(ed, 0xB1, IntPtr.Zero, (IntPtr)len); } catch (Exception) { } }
  [DllImport("user32.dll")] static extern bool ReleaseCapture();
  public static void DragWindow(IntPtr h) { ReleaseCapture(); SendMessage(h, 0xA1, (IntPtr)2, IntPtr.Zero); }
  public static void Cue(IntPtr h, string t) { try { SendMessage(h, 0x1501, (IntPtr)1, t); } catch (Exception) { } }
  public static void SortArrow(IntPtr lv, int col, int dir) {
    try {
      IntPtr hdr = SendMessage(lv, 0x101F, IntPtr.Zero, IntPtr.Zero); if (hdr == IntPtr.Zero) return;
      int n = (int)SendMessage(hdr, 0x1200, IntPtr.Zero, IntPtr.Zero);
      for (int i = 0; i < n; i++) {
        HDITEM it = new HDITEM(); it.mask = 0x4; SendMessage(hdr, 0x120B, (IntPtr)i, ref it);
        it.fmt &= ~0x600; if (i == col && dir != 0) it.fmt |= (dir > 0 ? 0x400 : 0x200);
        SendMessage(hdr, 0x120C, (IntPtr)i, ref it);
      }
    } catch (Exception) { }
  }
}
public class ThumbLoader {
  [ComImport, Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IShellItemImageFactory { [PreserveSig] int GetImage(SIZE size, int flags, out IntPtr phbm); }
  [StructLayout(LayoutKind.Sequential)] struct SIZE { public int cx, cy; }
  [DllImport("shell32.dll", CharSet=CharSet.Unicode, PreserveSig=false)]
  static extern void SHCreateItemFromParsingName(string path, IntPtr pbc, ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out IShellItemImageFactory ppv);
  [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr h);
  // Windows' own thumbnail (same cache/handlers as File Explorer): images, video, PDF, Office files...
  public static Bitmap Get(string path, int size) {
    IntPtr hbm = IntPtr.Zero;
    try {
      Guid iid = new Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b"); IShellItemImageFactory f;
      SHCreateItemFromParsingName(path, IntPtr.Zero, ref iid, out f);
      SIZE sz; sz.cx = size; sz.cy = size;
      int hr = f.GetImage(sz, 0x8 | 0x1, out hbm);          // THUMBNAILONLY | BIGGERSIZEOK
      Marshal.ReleaseComObject(f);
      if (hr != 0 || hbm == IntPtr.Zero) return null;
      Bitmap b = Bitmap.FromHbitmap(hbm);
      if (Image.GetPixelFormatSize(b.PixelFormat) < 32) return b;
      Rectangle r = new Rectangle(0, 0, b.Width, b.Height);
      BitmapData d = b.LockBits(r, ImageLockMode.ReadOnly, b.PixelFormat);
      Bitmap res = new Bitmap(b.Width, b.Height, PixelFormat.Format32bppArgb);
      using (Bitmap wrap = new Bitmap(d.Width, d.Height, d.Stride, PixelFormat.Format32bppPArgb, d.Scan0))
      using (Graphics g = Graphics.FromImage(res)) { g.DrawImage(wrap, 0, 0, d.Width, d.Height); }
      b.UnlockBits(d); b.Dispose(); return res;
    } catch (Exception) { return null; }
    finally { if (hbm != IntPtr.Zero) DeleteObject(hbm); }
  }
  static readonly string[] ImgExt = { ".jpg", ".jpeg", ".png", ".gif", ".bmp", ".webp" };
  static string FirstImage(string dir) {
    try { int n = 0; foreach (string f in Directory.EnumerateFiles(dir)) { if (++n > 300) break; if (Array.IndexOf(ImgExt, Path.GetExtension(f).ToLowerInvariant()) >= 0) return f; } } catch (Exception) { }
    return null;
  }
  public event Action<string, Bitmap> Ready;
  Control host; Thread t; Queue<string[]> q = new Queue<string[]>(); object lk = new object();
  AutoResetEvent ev = new AutoResetEvent(false); volatile bool stop; int gen;
  public ThumbLoader(Control h) { host = h; t = new Thread(Run); t.SetApartmentState(ApartmentState.STA); t.IsBackground = true; t.Start(); }
  public void Clear() { lock (lk) { q.Clear(); gen++; } }
  public void Request(string key, string path, int size) { lock (lk) { q.Enqueue(new string[] { key, path, size.ToString(), gen.ToString() }); } ev.Set(); }
  public void Stop() { stop = true; ev.Set(); }
  void Run() {
    while (!stop) {
      string[] r = null; lock (lk) { if (q.Count > 0) r = q.Dequeue(); }
      if (r == null) { ev.WaitOne(); continue; }
      string target = r[1];
      if (r[0].StartsWith("folder:")) { target = FirstImage(r[1]); if (target == null) continue; }
      Bitmap b = Get(target, int.Parse(r[2])); if (b == null) continue;
      int g = int.Parse(r[3]); string key = r[0]; Bitmap bb = b;
      try { host.BeginInvoke(new Action(delegate { if (g != gen || Ready == null) { bb.Dispose(); return; } Ready(key, bb); })); }
      catch (Exception) { bb.Dispose(); }
    }
  }
}
public static class ShellCtx {
  [StructLayout(LayoutKind.Sequential)] struct PT { public int x, y; }
  [StructLayout(LayoutKind.Sequential)]
  struct CMINVOKECOMMANDINFOEX {
    public int cbSize; public int fMask; public IntPtr hwnd; public IntPtr lpVerb;
    [MarshalAs(UnmanagedType.LPStr)] public string lpParameters; [MarshalAs(UnmanagedType.LPStr)] public string lpDirectory;
    public int nShow; public int dwHotKey; public IntPtr hIcon; [MarshalAs(UnmanagedType.LPStr)] public string lpTitle;
    public IntPtr lpVerbW; [MarshalAs(UnmanagedType.LPWStr)] public string lpParametersW; [MarshalAs(UnmanagedType.LPWStr)] public string lpDirectoryW;
    [MarshalAs(UnmanagedType.LPWStr)] public string lpTitleW; public PT ptInvoke;
  }
  [ComImport, Guid("000214e6-0000-0000-c000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IShellFolder {
    [PreserveSig] int ParseDisplayName(IntPtr hwnd, IntPtr pbc, [MarshalAs(UnmanagedType.LPWStr)] string name, out uint eaten, out IntPtr pidl, ref uint attrs);
    [PreserveSig] int EnumObjects(IntPtr hwnd, int flags, out IntPtr ppenum);
    [PreserveSig] int BindToObject(IntPtr pidl, IntPtr pbc, ref Guid riid, out IntPtr ppv);
    [PreserveSig] int BindToStorage(IntPtr pidl, IntPtr pbc, ref Guid riid, out IntPtr ppv);
    [PreserveSig] int CompareIDs(IntPtr lparam, IntPtr pidl1, IntPtr pidl2);
    [PreserveSig] int CreateViewObject(IntPtr hwndOwner, ref Guid riid, out IntPtr ppv);
    [PreserveSig] int GetAttributesOf(uint cidl, IntPtr apidl, ref uint attrs);
    [PreserveSig] int GetUIObjectOf(IntPtr hwndOwner, uint cidl, [MarshalAs(UnmanagedType.LPArray)] IntPtr[] apidl, ref Guid riid, IntPtr rgfReserved, out IntPtr ppv);
  }
  [ComImport, Guid("000214e4-0000-0000-c000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IContextMenu {
    [PreserveSig] int QueryContextMenu(IntPtr hmenu, uint indexMenu, uint idCmdFirst, uint idCmdLast, uint uFlags);
    [PreserveSig] int InvokeCommand(ref CMINVOKECOMMANDINFOEX pici);
    [PreserveSig] int GetCommandString(UIntPtr idCmd, uint uType, IntPtr pReserved, IntPtr pszName, uint cchMax);
  }
  [ComImport, Guid("000214f4-0000-0000-c000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IContextMenu2 : IContextMenu { [PreserveSig] int HandleMenuMsg(uint uMsg, IntPtr wParam, IntPtr lParam); }
  [DllImport("shell32.dll", CharSet=CharSet.Unicode)] static extern int SHParseDisplayName(string name, IntPtr pbc, out IntPtr pidl, uint sfgaoIn, out uint sfgaoOut);
  [DllImport("shell32.dll")] static extern int SHBindToParent(IntPtr pidl, ref Guid riid, out IntPtr ppv, out IntPtr ppidlLast);
  [DllImport("shell32.dll")] static extern IntPtr ILFindLastID(IntPtr pidl);
  [DllImport("shell32.dll")] static extern void ILFree(IntPtr pidl);
  [DllImport("user32.dll")] static extern IntPtr CreatePopupMenu();
  [DllImport("user32.dll")] static extern bool DestroyMenu(IntPtr h);
  [DllImport("user32.dll")] static extern uint TrackPopupMenuEx(IntPtr hmenu, uint flags, int x, int y, IntPtr hwnd, IntPtr tpm);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  static IContextMenu2 Cm2;
  // lets the shell menu populate "Send to", "Open with" etc. (owner-drawn / lazily filled submenus)
  public static bool Forward(int msg, IntPtr w, IntPtr l) {
    try { if (Cm2 != null) { Cm2.HandleMenuMsg((uint)msg, w, l); return true; } } catch (Exception) { }
    return false;
  }
  // paths: items in ONE folder (background=false) or the folder itself (background=true). Returns true if a command ran.
  public static bool Show(IntPtr hwnd, string[] paths, bool background, int x, int y, bool extended) {
    List<IntPtr> pidls = new List<IntPtr>(); IntPtr hmenu = IntPtr.Zero; object cmObj = null; bool ran = false;
    try {
      Guid iidSF = new Guid("000214e6-0000-0000-c000-000000000046"); Guid iidCM = new Guid("000214e4-0000-0000-c000-000000000046");
      IShellFolder parent = null; IntPtr[] children = new IntPtr[paths.Length]; IntPtr cm = IntPtr.Zero;
      for (int i = 0; i < paths.Length; i++) {
        IntPtr pidl; uint att;
        if (SHParseDisplayName(paths[i], IntPtr.Zero, out pidl, 0, out att) != 0) return false;
        pidls.Add(pidl);
        if (i == 0) {
          IntPtr pf, last;
          if (SHBindToParent(pidl, ref iidSF, out pf, out last) != 0) return false;
          parent = (IShellFolder)Marshal.GetObjectForIUnknown(pf); Marshal.Release(pf); children[0] = last;
        } else { children[i] = ILFindLastID(pidl); }
      }
      if (background) {
        IntPtr pf2;
        if (parent.BindToObject(children[0], IntPtr.Zero, ref iidSF, out pf2) != 0) return false;
        IShellFolder folder = (IShellFolder)Marshal.GetObjectForIUnknown(pf2); Marshal.Release(pf2);
        if (folder.CreateViewObject(hwnd, ref iidCM, out cm) != 0) return false;
      } else {
        if (parent.GetUIObjectOf(hwnd, (uint)children.Length, children, ref iidCM, IntPtr.Zero, out cm) != 0) return false;
      }
      cmObj = Marshal.GetObjectForIUnknown(cm); Marshal.Release(cm);
      IContextMenu icm = (IContextMenu)cmObj;
      hmenu = CreatePopupMenu();
      if (icm.QueryContextMenu(hmenu, 0, 1, 0x7FFF, 0x10 | (extended ? 0x100u : 0u)) < 0) return false;
      Cm2 = cmObj as IContextMenu2;
      SetForegroundWindow(hwnd);
      uint cmd = TrackPopupMenuEx(hmenu, 0x100 | 0x2, x, y, hwnd, IntPtr.Zero);
      Cm2 = null;
      if (cmd != 0) {
        CMINVOKECOMMANDINFOEX ci = new CMINVOKECOMMANDINFOEX();
        ci.cbSize = Marshal.SizeOf(typeof(CMINVOKECOMMANDINFOEX)); ci.fMask = 0x4000 | 0x20000000; ci.hwnd = hwnd;
        ci.lpVerb = (IntPtr)((int)cmd - 1); ci.lpVerbW = (IntPtr)((int)cmd - 1); ci.nShow = 1; ci.ptInvoke.x = x; ci.ptInvoke.y = y;
        icm.InvokeCommand(ref ci); ran = true;
      }
    } catch (Exception) { return false; }
    finally {
      Cm2 = null; if (hmenu != IntPtr.Zero) DestroyMenu(hmenu);
      foreach (IntPtr pd in pidls) ILFree(pd);
      if (cmObj != null) { try { Marshal.ReleaseComObject(cmObj); } catch (Exception) { } }
    }
    return ran;
  }
}
public class Searcher {
  Control host; volatile int gen;
  public event Action<string[], int> Batch;
  public event Action<int> Done;
  public Searcher(Control h) { host = h; }
  public void Cancel() { gen++; }
  public void Start(string root, string term, bool showHidden) {
    int g = ++gen;
    Thread th = new Thread(delegate() { Run(root, term, null, showHidden, g, 3000); }); th.IsBackground = true; th.Start();
  }
  public void StartExt(string root, string[] exts, bool showHidden, int max) {
    int g = ++gen;
    Thread th = new Thread(delegate() { Run(root, null, exts, showHidden, g, max); }); th.IsBackground = true; th.Start();
  }
  void Post(string[] items, int g) {
    try { host.BeginInvoke(new Action(delegate { if (g == gen && Batch != null) Batch(items, g); })); } catch (Exception) { }
  }
  void Run(string root, string term, string[] exts, bool showHidden, int g, int max) {
    List<string> buf = new List<string>(); int total = 0; DateTime last = DateTime.UtcNow;
    Stack<string> st = new Stack<string>(); st.Push(root);
    while (st.Count > 0 && g == gen && total < max) {
      string d = st.Pop(); string[] entries;
      try { entries = Directory.GetFileSystemEntries(d); } catch (Exception) { continue; }
      foreach (string e in entries) {
        if (g != gen) return;
        FileAttributes a;
        try { a = File.GetAttributes(e); } catch (Exception) { continue; }
        if (!showHidden && (a & (FileAttributes.Hidden | FileAttributes.System)) != 0) continue;
        bool isDir = (a & FileAttributes.Directory) != 0;
        bool match = (term != null) ? (Path.GetFileName(e).IndexOf(term, StringComparison.OrdinalIgnoreCase) >= 0)
                                    : (!isDir && Array.IndexOf(exts, Path.GetExtension(e).ToLowerInvariant()) >= 0);
        if (match) { buf.Add(e); total++; if (total >= max) break; }
        if (isDir && (a & FileAttributes.ReparsePoint) == 0) st.Push(e);
        if (buf.Count >= 30 || (buf.Count > 0 && (DateTime.UtcNow - last).TotalMilliseconds > 150)) { Post(buf.ToArray(), g); buf.Clear(); last = DateTime.UtcNow; }
      }
    }
    if (g != gen) return;
    if (buf.Count > 0) Post(buf.ToArray(), g);
    int tt = total; int gg = g;
    try { host.BeginInvoke(new Action(delegate { if (gg == gen && Done != null) Done(tt); })); } catch (Exception) { }
  }
}
public class TransLabel : Label {
  protected override void WndProc(ref Message m) { if (m.Msg == 0x84) { m.Result = (IntPtr)(-1); return; } base.WndProc(ref m); }
}
public class TransPanel : Panel {
  protected override void WndProc(ref Message m) { if (m.Msg == 0x84) { m.Result = (IntPtr)(-1); return; } base.WndProc(ref m); }
}
public class ChromeForm : Form {
  [StructLayout(LayoutKind.Sequential)] struct RECT { public int L, T, R, B; }
  [StructLayout(LayoutKind.Sequential)] struct MARGINS { public int l, r, t, b; }
  [DllImport("user32.dll")] static extern int GetSystemMetrics(int i);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  [DllImport("dwmapi.dll")] static extern int DwmExtendFrameIntoClientArea(IntPtr h, ref MARGINS m);
  public int StripHeight = 40;
  public event Action<int> TabKey;
  public event Action<int> AppCmd;
  public event Action<int, int, int, int, int> DpiChangedEx;
  public Rectangle MaxBtn; public event Action<bool> MaxHover; bool maxHot;
  [StructLayout(LayoutKind.Sequential)] struct TME { public int cbSize; public uint dwFlags; public IntPtr hwndTrack; public uint dwHoverTime; }
  [DllImport("user32.dll")] static extern bool TrackMouseEvent(ref TME t);
  void SetHot(bool h) { if (maxHot != h) { maxHot = h; if (MaxHover != null) MaxHover(h); } }
  protected override bool ProcessCmdKey(ref Message msg, Keys k) {
    if (k == (Keys.Control | Keys.Tab)) { if (TabKey != null) TabKey(1); return true; }
    if (k == (Keys.Control | Keys.Shift | Keys.Tab)) { if (TabKey != null) TabKey(-1); return true; }
    return base.ProcessCmdKey(ref msg, k);
  }
  protected override void OnHandleCreated(EventArgs e) {
    base.OnHandleCreated(e);
    try { MARGINS mg = new MARGINS(); mg.t = 1; DwmExtendFrameIntoClientArea(Handle, ref mg); SetWindowPos(Handle, IntPtr.Zero, 0, 0, 0, 0, 0x37); } catch (Exception) { }
  }
  protected override void WndProc(ref Message m) {
    if ((m.Msg == 0x117 || m.Msg == 0x2B || m.Msg == 0x2C) && ShellCtx.Forward(m.Msg, m.WParam, m.LParam)) { m.Result = (m.Msg == 0x117) ? IntPtr.Zero : (IntPtr)1; return; }
    if (m.Msg == 0x02E0) {
      int dpi = (int)(m.WParam.ToInt64() & 0xFFFF);
      RECT rc = (RECT)Marshal.PtrToStructure(m.LParam, typeof(RECT));
      SetWindowPos(Handle, IntPtr.Zero, rc.L, rc.T, rc.R - rc.L, rc.B - rc.T, 0x14);
      if (DpiChangedEx != null) DpiChangedEx(dpi, rc.L, rc.T, rc.R - rc.L, rc.B - rc.T);
      m.Result = IntPtr.Zero; return;
    }
    if (m.Msg == 0x83 && m.WParam != IntPtr.Zero) {
      RECT r0 = (RECT)Marshal.PtrToStructure(m.LParam, typeof(RECT));
      base.WndProc(ref m);
      RECT r = (RECT)Marshal.PtrToStructure(m.LParam, typeof(RECT));
      r.T = r0.T;
      if (WindowState == FormWindowState.Maximized) r.T += GetSystemMetrics(33) + GetSystemMetrics(92);
      Marshal.StructureToPtr(r, m.LParam, false);
      return;
    }
    if (m.Msg == 0xA0) {                       // WM_NCMOUSEMOVE: hovering the maximize button (HTMAXBUTTON = 9)
      if ((int)m.WParam == 9) {
        if (!maxHot) { TME t = new TME(); t.cbSize = Marshal.SizeOf(typeof(TME)); t.dwFlags = 0x12; t.hwndTrack = Handle; t.dwHoverTime = 0; TrackMouseEvent(ref t); }
        SetHot(true);
      } else { SetHot(false); }
      base.WndProc(ref m); return;
    }
    if (m.Msg == 0x2A2) { SetHot(false); base.WndProc(ref m); return; }       // WM_NCMOUSELEAVE
    if (m.Msg == 0xA1 && (int)m.WParam == 9) { m.Result = IntPtr.Zero; return; }
    if (m.Msg == 0xA2 && (int)m.WParam == 9) {
      WindowState = (WindowState == FormWindowState.Maximized) ? FormWindowState.Normal : FormWindowState.Maximized;
      SetHot(false); m.Result = IntPtr.Zero; return;
    }
    if (m.Msg == 0x84) {
      base.WndProc(ref m);
      if ((int)m.Result == 1) {
        long lp = m.LParam.ToInt64(); int x = (short)(lp & 0xFFFF); int y = (short)((lp >> 16) & 0xFFFF);
        Point p = PointToClient(new Point(x, y));
        if (MaxBtn.Width > 0 && MaxBtn.Contains(p)) { m.Result = (IntPtr)9; return; }
        int g6 = (int)Math.Round(6 * UI.S), g8 = (int)Math.Round(8 * UI.S);
        if (WindowState == FormWindowState.Normal && p.Y < g6) { m.Result = (IntPtr)(p.X < g8 ? 13 : (p.X > Width - g8 ? 14 : 12)); }
        else if (p.Y < StripHeight) { m.Result = (IntPtr)2; }
      }
      return;
    }
    if (m.Msg == 0x319) {
      int cmd = (int)((m.LParam.ToInt64() >> 16) & 0xFFF);
      if ((cmd == 1 || cmd == 2) && AppCmd != null) { AppCmd(cmd); m.Result = (IntPtr)1; return; }
    }
    base.WndProc(ref m);
  }
}
public class W11Table : ProfessionalColorTable {
  public Color Bg = Color.White, Hover = Color.Gainsboro, Sep = Color.Gainsboro, Border = Color.Gainsboro;
  public override Color ToolStripDropDownBackground { get { return Bg; } }
  public override Color ImageMarginGradientBegin { get { return Bg; } }
  public override Color ImageMarginGradientMiddle { get { return Bg; } }
  public override Color ImageMarginGradientEnd { get { return Bg; } }
  public override Color MenuBorder { get { return Border; } }
  public override Color MenuItemBorder { get { return Hover; } }
  public override Color MenuItemSelected { get { return Hover; } }
  public override Color CheckBackground { get { return Hover; } }
  public override Color CheckSelectedBackground { get { return Hover; } }
  public override Color CheckPressedBackground { get { return Hover; } }
  public override Color SeparatorDark { get { return Sep; } }
  public override Color SeparatorLight { get { return Sep; } }
}
public class W11Renderer : ToolStripProfessionalRenderer {
  W11Table t; public Color Fore;
  static int P(int v) { return (int)Math.Round(v * UI.S); }
  public W11Renderer(W11Table table, Color fore) : base(table) { t = table; Fore = fore; RoundedEdges = false; }
  void Pill(Graphics g, Rectangle r, int rad) {
    g.SmoothingMode = SmoothingMode.AntiAlias;
    using (GraphicsPath p = UI.Round(r, rad)) using (SolidBrush b = new SolidBrush(t.Hover)) g.FillPath(b, p);
  }
  protected override void OnRenderToolStripBorder(ToolStripRenderEventArgs e) { if (e.ToolStrip is ToolStripDropDown) base.OnRenderToolStripBorder(e); }
  protected override void OnRenderToolStripBackground(ToolStripRenderEventArgs e) {
    Color c = (e.ToolStrip is ToolStripDropDown) ? t.Bg : e.BackColor;
    using (SolidBrush b = new SolidBrush(c)) e.Graphics.FillRectangle(b, e.AffectedBounds);
  }
  protected override void OnRenderImageMargin(ToolStripRenderEventArgs e) { }
  protected override void OnRenderButtonBackground(ToolStripItemRenderEventArgs e) {
    if (e.Item.Enabled && (e.Item.Selected || e.Item.Pressed)) Pill(e.Graphics, new Rectangle(P(1), P(2), e.Item.Width - P(3), e.Item.Height - P(5)), P(5));
  }
  protected override void OnRenderDropDownButtonBackground(ToolStripItemRenderEventArgs e) {
    if (e.Item.Enabled && (e.Item.Selected || e.Item.Pressed)) Pill(e.Graphics, new Rectangle(P(1), P(2), e.Item.Width - P(3), e.Item.Height - P(5)), P(5));
  }
  protected override void OnRenderMenuItemBackground(ToolStripItemRenderEventArgs e) {
    if (e.Item.IsOnDropDown) { if (e.Item.Selected && e.Item.Enabled) Pill(e.Graphics, new Rectangle(P(4), P(1), e.Item.Width - P(8), e.Item.Height - P(3)), P(4)); }
    else base.OnRenderMenuItemBackground(e);
  }
  protected override void OnRenderSeparator(ToolStripSeparatorRenderEventArgs e) {
    using (Pen p = new Pen(t.Sep)) {
      if (e.Vertical) { int x = e.Item.Width / 2; e.Graphics.DrawLine(p, x, P(8), x, e.Item.Height - P(8)); }
      else { int y = e.Item.Height / 2; e.Graphics.DrawLine(p, P(10), y, e.Item.Width - P(10), y); }
    }
  }
  protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e) { e.TextColor = e.Item.Enabled ? Fore : Color.FromArgb(128, 128, 128); base.OnRenderItemText(e); }
  protected override void OnRenderArrow(ToolStripArrowRenderEventArgs e) { e.ArrowColor = Fore; base.OnRenderArrow(e); }
}
'@

# ---------- DPI scaling ----------
$g0 = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero); $script:dpiScale = $g0.DpiX / 96.0; $g0.Dispose()
[UI]::S = $script:dpiScale
function Fnt([string]$name, [double]$pt, [string]$style = 'Regular') {
    New-Object System.Drawing.Font($name, [single]($pt * 96.0 / 72.0 * $script:dpiScale), [System.Drawing.FontStyle]$style, [System.Drawing.GraphicsUnit]::Pixel)
}
function D($v) { [int][Math]::Round([double]$v * $script:dpiScale) }
function Sz([string]$t) { $a = $t.Split(','); New-Object System.Drawing.Size((D $a[0]), (D $a[1])) }
function Pd([string]$t) { $a = $t.Split(','); New-Object System.Windows.Forms.Padding((D $a[0]), (D $a[1]), (D $a[2]), (D $a[3])) }

# ---------- icon art (Explorer-icons.zip next to the script; falls back to the built-in icons) ----------
$script:art = @{}; $script:iconOverride = @{}
function Import-IconArt {
    $zip = Join-Path (Split-Path $PSCommandPath -Parent) 'Explorer-icons.zip'
    if (-not (Test-Path -LiteralPath $zip)) { return }
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $za = [System.IO.Compression.ZipFile]::OpenRead($zip)
        try {
            foreach ($en in $za.Entries) {
                if ($en.Name -notlike '*.png') { continue }
                $st = $en.Open(); $ms = New-Object System.IO.MemoryStream; $st.CopyTo($ms); $st.Dispose()
                $tmp = New-Object System.Drawing.Bitmap($ms); $bm = New-Object System.Drawing.Bitmap($tmp); $tmp.Dispose(); $ms.Dispose()
                $script:art[[IO.Path]::GetFileNameWithoutExtension($en.Name)] = $bm
            }
        } finally { $za.Dispose() }
    } catch {}
}
function Get-ArtBitmap([string]$name, [int]$px) {
    $src = $script:art[$name]; if (-not $src) { return $null }
    $b = New-Object System.Drawing.Bitmap($px, $px); $g = [System.Drawing.Graphics]::FromImage($b)
    $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'HighQuality'; $g.PixelOffsetMode = 'HighQuality'
    $g.DrawImage($src, 0, 0, $px, $px); $g.Dispose(); $b
}
function Init-ArtMap {
    if ($script:art.Count -eq 0) { return }
    $o = $script:iconOverride
    $o['::dir'] = 'folder'; $o['::network'] = 'network'; $o['::code'] = 'code'; $o['::home'] = 'favorites'; $o['::gallery'] = 'pictures'; $o['::recycle'] = 'trash'
    foreach ($z in '.zip', '.7z', '.rar', '.gz', '.tgz', '.tar', '.cab', '.bz2', '.xz') { $o["ext$z"] = 'archive' }
    $kfm = @{ 'FDD39AD0-238F-46AF-ADB4-6C85480369C7' = 'documents'; '374DE290-123F-4565-9164-39C4925E467B' = 'downloads'; '33E28130-4E1E-4676-835A-98395C3BC3BB' = 'pictures'
              '4BD8D571-6D19-48D3-BE97-422220080E43' = 'audio'; '18989B1D-99B5-455B-841C-AB7C74E4DDFC' = 'videos'; 'B4BFCC3A-DB2C-424C-B029-7FE99A87C641' = 'folder' }
    foreach ($gd in $kfm.Keys) { $p0 = [Shell]::KnownFolder($gd); if ($p0) { $o[$p0] = $kfm[$gd] } }
    foreach ($ev in 'OneDrive', 'OneDriveConsumer', 'OneDriveCommercial') { $p0 = [Environment]::GetEnvironmentVariable($ev); if ($p0) { $o[$p0] = 'cloud' } }
    foreach ($dv in [IO.DriveInfo]::GetDrives()) { $o[$dv.Name] = $(if ($dv.DriveType -eq 'Network') { 'network' } else { 'disk' }) }
}
Import-IconArt; Init-ArtMap
$script:codeNames = 'src', 'source', 'sources', 'code', 'repos', 'repo', 'projects', 'project', 'dev', 'development', 'git', 'github', 'workspace', 'scripts', 'node_modules', '.git', '.vscode'

# ---------- app icon (drawn in code, multi-size) ----------
function Draw-AppIcon([int]$px) {
    if ($script:art['app']) { return (Get-ArtBitmap 'app' $px) }
    $u = $px / 64.0
    $R = { param($x, $y, $w, $h) New-Object System.Drawing.Rectangle([int][Math]::Round($x * $u), [int][Math]::Round($y * $u), [int][Math]::Round($w * $u), [int][Math]::Round($h * $u)) }
    $rad = { param($r) [int][Math]::Max(1, [Math]::Round($r * $u)) }
    $bmp = New-Object System.Drawing.Bitmap($px, $px); $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'
    $back = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#E0A024'))
    $p = [UI]::Round((& $R 4 10 56 44), (& $rad 6)); $g.FillPath($back, $p); $p.Dispose()
    $p = [UI]::Round((& $R 4 6 26 14), (& $rad 4)); $g.FillPath($back, $p); $p.Dispose(); $back.Dispose()
    $page = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $p = [UI]::Round((& $R 10 15 44 28), (& $rad 3)); $g.FillPath($page, $p); $p.Dispose(); $page.Dispose()
    if ($px -ge 32) {
        $pen = New-Object System.Drawing.Pen([System.Drawing.ColorTranslator]::FromHtml('#7FB2F0'), [single][Math]::Max(1, 2 * $u))
        foreach ($yy in 21, 27, 33) { $g.DrawLine($pen, [single](15 * $u), [single]($yy * $u), [single](49 * $u), [single]($yy * $u)) }
        $pen.Dispose()
    }
    $fr = & $R 4 24 56 34
    $grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush($fr, [System.Drawing.ColorTranslator]::FromHtml('#FFD866'), [System.Drawing.ColorTranslator]::FromHtml('#F2AC27'), [single]90)
    $p = [UI]::Round($fr, (& $rad 6)); $g.FillPath($grad, $p); $p.Dispose(); $grad.Dispose()
    if ($px -ge 32) {
        $hl = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(120, 255, 255, 255), [single][Math]::Max(1, 1.5 * $u))
        $g.DrawLine($hl, [single](9 * $u), [single](26.5 * $u), [single](55 * $u), [single](26.5 * $u)); $hl.Dispose()
    }
    $g.Dispose(); $bmp
}
function New-IconBytes {
    $sizes = 16, 32, 48, 256; $pngs = @()
    foreach ($sz in $sizes) { $b = Draw-AppIcon $sz; $ms = New-Object System.IO.MemoryStream; $b.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png); $pngs += , ($ms.ToArray()); $b.Dispose() }
    $out = New-Object System.IO.MemoryStream; $w = New-Object System.IO.BinaryWriter($out)
    $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    for ($i = 0; $i -lt $sizes.Count; $i++) {
        $d = if ($sizes[$i] -ge 256) { 0 } else { $sizes[$i] }
        $w.Write([byte]$d); $w.Write([byte]$d); $w.Write([byte]0); $w.Write([byte]0); $w.Write([uint16]1); $w.Write([uint16]32)
        $w.Write([uint32]$pngs[$i].Length); $w.Write([uint32]$offset); $offset += $pngs[$i].Length
    }
    foreach ($d in $pngs) { $w.Write([byte[]]$d) }
    $w.Flush(); , $out.ToArray()
}
if ($CreateShortcut) {
    $dir = Split-Path $PSCommandPath -Parent; $icoPath = Join-Path $dir 'Explorer.ico'
    [IO.File]::WriteAllBytes($icoPath, (New-IconBytes))
    $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'PS Explorer.lnk'
    $sh = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
    $sh.TargetPath = "$env:WINDIR\System32\wscript.exe"      # starts with no console window at all
    $sh.Arguments = "`"$(Join-Path $dir 'Explorer.vbs')`""
    $sh.WorkingDirectory = $dir; $sh.IconLocation = $icoPath; $sh.Description = 'PowerShell File Explorer'; $sh.Save()
    Write-Host "Shortcut created on your Desktop: $lnk"; return
}
try { [void][Shell]::SetCurrentProcessExplicitAppUserModelID('PSExplorer.Clone') } catch {}
$script:icoStream = New-Object System.IO.MemoryStream(, (New-IconBytes))
$script:appIcon = New-Object System.Drawing.Icon($script:icoStream)

# ---------- theme ----------
function Get-ThemePref {
    try { $o = Get-Content -Raw -LiteralPath (Join-Path $env:APPDATA 'PSExplorer\settings.json') -ErrorAction Stop | ConvertFrom-Json; if ($o.ThemePref) { return [string]$o.ThemePref } } catch {}
    'Auto'
}
function Set-ThemeVars([string]$mode) {
    $d = switch ($mode) {
        'Dark'  { $true }
        'Light' { $false }
        default { try { (Get-ItemPropertyValue -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name AppsUseLightTheme -ErrorAction Stop) -eq 0 } catch { $false } }
    }
    $script:dark = $d
    if ($d) { $hx = @{ Strip='#181818'; Chrome='#202020'; Content='#191919'; Box='#2B2B2B'; Border='#3A3A3A'; Hover='#333333'; Press='#3D3D3D'; Fore='#FFFFFF'; Sub='#A0A0A0'; Menu='#2C2C2C'; Sep='#2E2E2E'; Accent='#60CDFF' } }
    else    { $hx = @{ Strip='#EBEBEB'; Chrome='#F9F9F9'; Content='#FFFFFF'; Box='#FFFFFF'; Border='#D6D6D6'; Hover='#E6E6E6'; Press='#DADADA'; Fore='#1A1A1A'; Sub='#6B6B6B'; Menu='#FCFCFC'; Sep='#E3E3E3'; Accent='#0067C0' } }
    [UI]::AppMode($d)
    $k2 = @{}; foreach ($cn in @($hx.Keys)) { $k2[$cn] = [System.Drawing.ColorTranslator]::FromHtml($hx[$cn]) }
    $script:K = $k2
    $script:crChrome = [int]$k2.Strip.R + ([int]$k2.Strip.G -shl 8) + ([int]$k2.Strip.B -shl 16)
    if ($script:tbl) { $script:tbl.Bg = $k2.Menu; $script:tbl.Hover = $k2.Hover; $script:tbl.Sep = $k2.Sep; $script:tbl.Border = $k2.Border; $script:rend.Fore = $k2.Fore }
}
$script:themeSaved = Get-ThemePref
$script:themeMode = if ($Theme -ne 'Auto') { $Theme } else { $script:themeSaved }
Set-ThemeVars $script:themeMode

$fonts = (New-Object System.Drawing.Text.InstalledFontCollection).Families | ForEach-Object { $_.Name }
$uiName = if ($fonts -contains 'Segoe UI Variable Text') { 'Segoe UI Variable Text' } else { 'Segoe UI' }
$iconFam = if ($fonts -contains 'Segoe Fluent Icons') { 'Segoe Fluent Icons' } else { 'Segoe MDL2 Assets' }

# ---------- helpers ----------
function N([string]$t, $a = $null) {
    if ($null -ne $a) { New-Object "System.Windows.Forms.$t" -ArgumentList $a } else { New-Object "System.Windows.Forms.$t" }
}
$script:logPath = Join-Path $env:APPDATA 'PSExplorer\error.log'; $script:lastErr = $null; $script:errSeen = @{}
function Write-Log([string]$m) {
    try {
        $d = Split-Path $script:logPath -Parent; if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
        if ((Test-Path -LiteralPath $script:logPath) -and (Get-Item -LiteralPath $script:logPath).Length -gt 524288) { Move-Item -LiteralPath $script:logPath -Destination "$($script:logPath).old" -Force }
        Add-Content -LiteralPath $script:logPath -Value ("[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) -Encoding UTF8
    } catch {}
}
# copies PowerShell's silent (non-terminating) errors into the log
function Flush-Errors {
    if ($Error.Count -eq 0) { return }
    $new = New-Object System.Collections.ArrayList
    foreach ($er in $Error) { if ([object]::ReferenceEquals($er, $script:lastErr)) { break }; [void]$new.Add($er) }
    if ($new.Count -eq 0) { return }
    $script:lastErr = $Error[0]; $new.Reverse()
    foreach ($er in $new) {
        # missing / inaccessible files are routine in a file manager - not worth logging; everything else is logged once per distinct message
        if ("$($er.CategoryInfo.Category)" -in 'ObjectNotFound', 'PermissionDenied') { continue }
        $msg = $er.ToString()
        if ($script:errSeen.ContainsKey($msg)) { $script:errSeen[$msg]++; continue }
        $script:errSeen[$msg] = 1
        Write-Log ("ERROR: " + $msg + " | at " + ($er.InvocationInfo.PositionMessage -replace '\s+', ' '))
    }
}
function Show-Err([string]$m, [string]$title = 'File Explorer') {
    Write-Log "DIALOG [$title]: $m" [void][System.Windows.Forms.MessageBox]::Show($m, $title, 'OK', 'Warning') }
function Set-DB($c) { $c.GetType().GetProperty('DoubleBuffered', [Reflection.BindingFlags]'Instance,NonPublic').SetValue($c, $true) }
function Format-Bytes([double]$b) {
    if ($b -lt 1KB) { return "$([int]$b) bytes" }
    $u = 'KB','MB','GB','TB'; $i = -1
    do { $b /= 1024; $i++ } while ($b -ge 1024 -and $i -lt 3)
    '{0:N2} {1}' -f $b, $u[$i]
}
function Fmt-Gb([double]$b) { if ($b -ge 1TB) { '{0:N1} TB' -f ($b / 1TB) } elseif ($b -ge 10GB) { '{0:N0} GB' -f ($b / 1GB) } else { '{0:N1} GB' -f ($b / 1GB) } }
$FS = [Microsoft.VisualBasic.FileIO.FileSystem]
$script:cur = ''; $script:hist = New-Object 'System.Collections.Generic.List[string]'; $script:hi = -1
$script:sortCol = 0; $script:sortAsc = $true; $script:showHidden = $false; $script:showExt = $false
$script:cutPaths = @(); $script:typeCache = @{}; $script:prevView = 'Details'; $script:groupBy = 'None'; $script:iconPx = 96; $script:iconSrc = @{}; $script:thumbItems = @{}; $script:xlActive = $false; $script:prevPath = ''; $script:undo = New-Object 'System.Collections.Generic.Stack[object]'; $script:redo = New-Object 'System.Collections.Generic.Stack[object]'; $script:pendingTheme = $null; $script:gallery = $false; $script:prevPx = 0; $script:content = $false; $script:pinned = New-Object System.Collections.ArrayList
$script:settingsPath = Join-Path $env:APPDATA 'PSExplorer\settings.json'
function Load-Settings { try { if (Test-Path -LiteralPath $script:settingsPath) { return (Get-Content -Raw -LiteralPath $script:settingsPath | ConvertFrom-Json) } } catch {}; return $null }
$script:settings = Load-Settings
if ($script:settings) {
    $s0 = $script:settings
    if ($null -ne $s0.SortCol) { $script:sortCol = [int]$s0.SortCol }
    if ($null -ne $s0.SortAsc) { $script:sortAsc = [bool]$s0.SortAsc }
    if ($s0.GroupBy) { $script:groupBy = [string]$s0.GroupBy }
    if ($s0.IconPx) { $script:iconPx = [int]$s0.IconPx }
    if ($null -ne $s0.Content) { $script:content = [bool]$s0.Content }
    foreach ($pp in @($s0.Pinned)) { if ($pp) { [void]$script:pinned.Add([string]$pp) } }
    if ($null -ne $s0.ShowHidden) { $script:showHidden = [bool]$s0.ShowHidden }
    if ($null -ne $s0.ShowExt) { $script:showExt = [bool]$s0.ShowExt }
}
function Get-StateHash {
    $vm = if ((Test-Virt)) { $script:prevView } else { "$($lv.View)" }
    $wb = if ($form.WindowState -eq 'Normal') { $form.Bounds } else { $form.RestoreBounds }
    [ordered]@{ Left = $wb.Left; Top = $wb.Top; Width = [int]($wb.Width / $script:dpiScale); Height = [int]($wb.Height / $script:dpiScale)
        Maximized = ($form.WindowState -eq 'Maximized'); View = $vm; SortCol = $script:sortCol; SortAsc = $script:sortAsc; GroupBy = $script:groupBy; IconPx = $script:iconPx; Content = $script:content; Pinned = @($script:pinned)
        ThemePref = $script:themeSaved; ShowHidden = $script:showHidden; ShowExt = $script:showExt; DetailsPane = $dpane.Visible; NavWidth = [int]($split.SplitterDistance / $script:dpiScale) }
}
function Save-Settings {
    try {
        $o = Get-StateHash
        New-Item -ItemType Directory -Force -Path (Split-Path $script:settingsPath) | Out-Null
        ($o | ConvertTo-Json) | Set-Content -LiteralPath $script:settingsPath -Encoding UTF8
    } catch {}
}
function Prepare-Rebuild($r) {
    try { $script:thumbLoader.Stop(); $script:prevLoader.Stop(); $script:searcher.Cancel(); $script:searchTimer.Stop(); $script:errTimer.Stop() } catch {}
    $st = Get-StateHash
    $script:restoreTabs = New-Object System.Collections.ArrayList
    foreach ($t in $script:tabs) {
        if ($t.Active) { $c = $script:cur; $h = $script:hist; $hx = $script:hi } else { $c = $t.Cur; $h = $t.Hist; $hx = $t.HI }
        [void]$script:restoreTabs.Add([pscustomobject]@{ Cur = $c; Hist = $h; HI = $hx })
    }
    $script:restoreActive = $script:ti
    $script:dpiScale = $r.Dpi / 96.0; [UI]::S = $script:dpiScale
    $st['Left'] = $r.X; $st['Top'] = $r.Y; $st['Width'] = [int]($r.W / $script:dpiScale); $st['Height'] = [int]($r.H / $script:dpiScale)
    $script:settings = [pscustomobject]$st
    $script:oldForm = $form
    $script:cur = ''; $script:hist = New-Object 'System.Collections.Generic.List[string]'; $script:hi = -1
    $script:PosX = -32768; $script:PosY = -32768
}
function Get-StartPoint {
    if ($PosX -ne -32768) { return (New-Object System.Drawing.Point(($PosX + 60), ($PosY + 20))) }
    if ($script:settings -and $script:settings.Width) {
        $rc = New-Object System.Drawing.Rectangle([int]$script:settings.Left, [int]$script:settings.Top, 200, 100)
        foreach ($scr in [System.Windows.Forms.Screen]::AllScreens) { if ($scr.WorkingArea.IntersectsWith($rc)) { return (New-Object System.Drawing.Point(($rc.X + 60), ($rc.Y + 20))) } }
    }
    $wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    New-Object System.Drawing.Point(($wa.X + [int]($wa.Width / 2)), ($wa.Y + [int]($wa.Height / 2)))
}

function New-Glyph([int]$cp, $color, [int]$px = 16, [int]$box = 20) {
    $px = D $px; $box = D $box
    $bmp = New-Object System.Drawing.Bitmap($box, $box)
    $g = [System.Drawing.Graphics]::FromImage($bmp); $g.TextRenderingHint = 'AntiAlias'
    $f = New-Object System.Drawing.Font($iconFam, [single]$px, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $b = New-Object System.Drawing.SolidBrush($color)
    $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
    $g.DrawString([string][char]$cp, $f, $b, (New-Object System.Drawing.RectangleF(0, 0, $box, $box)), $sf)
    $g.Dispose(); $f.Dispose(); $b.Dispose(); $bmp
}

# ---------- icons ----------
function Add-ArtIcon($key, $name) {
    $sb = New-Object System.Drawing.Bitmap((D 24), (D 24)); $g = [System.Drawing.Graphics]::FromImage($sb)
    $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'; $g.DrawImage($script:art[$name], (D 1), (D 1), (D 22), (D 22)); $g.Dispose()
    $small.Images.Add($key, $sb); $large.Images.Add($key, (Get-ArtBitmap $name (D 48)))
}
function Add-Icon($key, $path, $useAttrs, $attrs) {
    if (-not $small.Images.ContainsKey($key)) {
        $ov = $script:iconOverride[$key]
        if ($ov -and $script:art[$ov]) { Add-ArtIcon $key $ov; return $key }
        $s = [Shell]::GetIcon($path, $false, $useAttrs, [uint32]$attrs)
        $l = [Shell]::GetIconXL($path, $useAttrs, [uint32]$attrs)
        if (-not $l) { $l = [Shell]::GetIcon($path, $true, $useAttrs, [uint32]$attrs) }
        if (-not $s) { $s = [System.Drawing.SystemIcons]::Application }
        if (-not $l) { $l = [System.Drawing.SystemIcons]::Application }
        $bs = New-Object System.Drawing.Bitmap((D 24), (D 24)); $g = [System.Drawing.Graphics]::FromImage($bs)
        $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($s.ToBitmap(), (D 4), (D 4), (D 16), (D 16)); $g.Dispose()
        $bl = New-Object System.Drawing.Bitmap((D 48), (D 48)); $g = [System.Drawing.Graphics]::FromImage($bl)
        $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($l.ToBitmap(), 0, 0, (D 48), (D 48)); $g.Dispose()
        $script:iconSrc[$key] = @($path, $useAttrs, $attrs)
        $small.Images.Add($key, $bs); $large.Images.Add($key, $bl)
    }
    $key
}
function Add-StockIcon($key, [uint32]$id, [int]$fallbackCp = 0xE74D) {
    if (-not $small.Images.ContainsKey($key)) {
        $ov = $script:iconOverride[$key]
        if ($ov -and $script:art[$ov]) { Add-ArtIcon $key $ov; return $key }
        $s = [Shell]::GetStockIcon($id, $false); $l = [Shell]::GetStockIcon($id, $true)
        if (-not $s -or -not $l) { return (Add-GlyphIcon $key $fallbackCp $K.Sub) }
        $bs = New-Object System.Drawing.Bitmap((D 24), (D 24)); $g = [System.Drawing.Graphics]::FromImage($bs)
        $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($s.ToBitmap(), (D 4), (D 4), (D 16), (D 16)); $g.Dispose()
        $bl = New-Object System.Drawing.Bitmap((D 48), (D 48)); $g = [System.Drawing.Graphics]::FromImage($bl)
        $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($l.ToBitmap(), 0, 0, (D 48), (D 48)); $g.Dispose()
        $small.Images.Add($key, $bs); $large.Images.Add($key, $bl)
    }
    $key
}
function Add-GlyphIcon($key, [int]$cp, $color) {
    if (-not $small.Images.ContainsKey($key)) {
        $ov = $script:iconOverride[$key]
        if ($ov -and $script:art[$ov]) { Add-ArtIcon $key $ov; return $key }
        $small.Images.Add($key, (New-Glyph $cp $color 16 24)); $large.Images.Add($key, (New-Glyph $cp $color 32 48))
    }
    $key
}
function Get-TypeName($ext) {
    if (-not $script:typeCache.ContainsKey($ext)) {
        $t = if ($ext) { [Shell]::GetTypeName("x$ext", 0x80) } else { '' }
        if (-not $t) { $t = if ($ext) { ($ext.TrimStart('.').ToUpper() + ' File') } else { 'File' } }
        $script:typeCache[$ext] = $t
    }
    $script:typeCache[$ext]
}

# ---------- icon sizes (Medium / Large / Extra large) with real thumbnails ----------
function New-XlList {
    $px = [Math]::Min(256, (D $script:iconPx))
    if ($script:xl -and $script:xl.ImageSize.Width -eq $px) { return }
    $l = New-Object System.Windows.Forms.ImageList; $l.ColorDepth = 'Depth32Bit'; $l.ImageSize = New-Object System.Drawing.Size($px, $px)
    $script:xl = $l
}
function Ensure-Xl([string]$key) {
    if ($xl.Images.ContainsKey($key)) { return }
    $px = $xl.ImageSize.Width; $bmp = New-Object System.Drawing.Bitmap($px, $px); $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = 'HighQualityBicubic'; $drawn = $false; $src = $script:iconSrc[$key]
    $an = $script:iconOverride[$key]
    if ($an -and $script:art[$an]) { $g.DrawImage($script:art[$an], 0, 0, $px, $px); $drawn = $true }
    if (-not $drawn -and $src -and $px -gt (D 48)) { $ic = [Shell]::GetIconJumbo($src[0], [bool]$src[1], [uint32]$src[2]); if ($ic) { $g.DrawImage($ic.ToBitmap(), 0, 0, $px, $px); $drawn = $true } }
    if (-not $drawn) { $im = $large.Images[$key]; if ($im) { $g.DrawImage($im, 0, 0, $px, $px) } }
    $g.Dispose(); $xl.Images.Add($key, $bmp)
}
function Add-FolderPreview([string]$key, $bmp) {
    $it = $script:thumbItems[$key]
    if (-not ($it -and $it.ListView -and $script:xlActive)) { return }
    $nk = 'thumb:' + $key.Substring(7)
    if ($xl.Images.ContainsKey($nk)) { return }
    $px = $xl.ImageSize.Width
    $canvas = New-Object System.Drawing.Bitmap($px, $px); $g = [System.Drawing.Graphics]::FromImage($canvas)
    $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'
    $base = $xl.Images[$it.Tag.Key]; if ($base) { $g.DrawImage($base, 0, 0, $px, $px) }
    $box = $px * 0.52; $sc = [Math]::Min($box / $bmp.Width, $box / $bmp.Height)
    $w = [Math]::Max(4, [int]($bmp.Width * $sc)); $h = [Math]::Max(4, [int]($bmp.Height * $sc)); $bw = [Math]::Max(2, [int]($px / 40))
    $g.TranslateTransform([single]($px * 0.5), [single]($px * 0.58)); $g.RotateTransform(-5)
    $sh = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(70, 0, 0, 0))
    $g.FillRectangle($sh, [single](-$w / 2 + $bw), [single](-$h / 2 + $bw), [single]($w + 2 * $bw), [single]($h + 2 * $bw)); $sh.Dispose()
    $g.FillRectangle([System.Drawing.Brushes]::White, [single](-$w / 2 - $bw), [single](-$h / 2 - $bw), [single]($w + 2 * $bw), [single]($h + 2 * $bw))
    $g.DrawImage($bmp, [int](-$w / 2), [int](-$h / 2), $w, $h); $g.ResetTransform(); $g.Dispose()
    $xl.Images.Add($nk, $canvas); $it.ImageKey = $nk
}
function Request-Thumbs {
    $script:thumbLoader.Clear(); $script:thumbItems = @{}
    foreach ($tk in @($xl.Images.Keys)) { if ($tk -like 'thumb:*') { $xl.Images.RemoveByKey($tk) } }
    $px = $xl.ImageSize.Width; $n = 0; $nd = 0
    foreach ($it in $lv.Items) {
        $t = $it.Tag
        if ($t.Dir) {
            if ($nd -lt 120 -and -not (Test-Virt)) { $nd++; $fk = "folder:$($t.Path)"; $script:thumbItems[$fk] = $it; $script:thumbLoader.Request($fk, $t.Path, [Math]::Max(64, [int]($px * 0.6))) }
            continue
        }
        $n++; if ($n -gt $(if ($script:cur -eq 'Gallery') { 1000 } else { 600 })) { break }
        $tk = "thumb:$($t.Path)"; $script:thumbItems[$tk] = $it; $script:thumbLoader.Request($tk, $t.Path, $px)
    }
}
function Apply-Images {
    if (($lv.View -eq 'LargeIcon') -or ($script:content -and $lv.View -eq 'Tile' -and -not (Test-Virt))) {
        $lv.BeginUpdate()
        if ($lv.LargeImageList -ne $xl) { $lv.LargeImageList = $xl }
        foreach ($it in $lv.Items) { Ensure-Xl $it.Tag.Key; $it.ImageKey = $it.Tag.Key }
        $lv.EndUpdate(); $script:xlActive = $true; Request-Thumbs
    } else {
        if ($script:thumbLoader) { $script:thumbLoader.Clear() }
        if ($lv.LargeImageList -ne $large) { $lv.LargeImageList = $large }
        if ($script:xlActive) { foreach ($it in $lv.Items) { $it.ImageKey = $it.Tag.Key }; $script:xlActive = $false }
    }
}
$script:viewModes = @('Extra large icons', 'Large icons', 'Medium icons', 'Small icons', 'List', 'Details', 'Tiles', 'Content')
function Get-ViewMode {
    switch ("$($lv.View)") {
        'LargeIcon' { if ($script:iconPx -ge 200) { 'Extra large icons' } elseif ($script:iconPx -ge 80) { 'Large icons' } else { 'Medium icons' } }
        'SmallIcon' { 'Small icons' } 'List' { 'List' } 'Tile' { if ($script:content) { 'Content' } else { 'Tiles' } } default { 'Details' }
    }
}
function Update-ContentTile {
    $w = [Math]::Max((D 320), $lv.ClientSize.Width - [System.Windows.Forms.SystemInformation]::VerticalScrollBarWidth - (D 6))
    $lv.TileSize = New-Object System.Drawing.Size($w, (D 64))
}
function Set-ViewMode([string]$mode) {
    $script:content = $false
    $v = switch ($mode) {
        'Extra large icons' { $script:iconPx = 256; 'LargeIcon' }
        'Large icons' { $script:iconPx = 96; 'LargeIcon' }
        'Medium icons' { $script:iconPx = 48; 'LargeIcon' }
        'Small icons' { 'SmallIcon' } 'List' { 'List' } 'Tiles' { 'Tile' }
        'Content' { $script:iconPx = 48; $script:content = $true; 'Tile' }
        default { 'Details' }
    }
    if ($v -eq 'LargeIcon' -or $script:content) { New-XlList }
    $lv.View = $v
    if ($script:content) { Update-ContentTile } elseif ($v -eq 'Tile') { $lv.TileSize = (Sz '240,60') }
    Fit-Dummy; Apply-Images
}

# ---------- renderer (Windows 11 pill hover, rounded menus) ----------
$tbl = New-Object W11Table; $tbl.Bg = $K.Menu; $tbl.Hover = $K.Hover; $tbl.Sep = $K.Sep; $tbl.Border = $K.Border
$rend = New-Object W11Renderer($tbl, $K.Fore)
[System.Windows.Forms.ToolStripManager]::Renderer = $rend

$script:BuildUI = {
$uiFont = (Fnt $uiName 9)
$navFont = (Fnt $iconFam 11)
$chevFont = (Fnt $iconFam 7)
$boxFont = (Fnt $uiName 9.5)
$smallFont = (Fnt $uiName 8.5)
$small = New-Object System.Windows.Forms.ImageList; $small.ColorDepth = 'Depth32Bit'; $small.ImageSize = (Sz '24,24')
$large = New-Object System.Windows.Forms.ImageList; $large.ColorDepth = 'Depth32Bit'; $large.ImageSize = (Sz '48,48')
New-XlList
# ---------- form ----------
$form = New-Object ChromeForm; $form.AutoScaleMode = 'None'; $form.StripHeight = (D 38)
$form.Text = 'File Explorer'; $form.Size = (Sz '1180,740'); $form.MinimumSize = (Sz '760,420')
$form.StartPosition = 'CenterScreen'; $form.Font = $uiFont; $form.BackColor = $K.Strip; $form.ForeColor = $K.Fore; $form.KeyPreview = $true
if ($script:settings -and $script:settings.Width) {
    try {
        $sz0 = New-Object System.Drawing.Size((D $script:settings.Width), (D $script:settings.Height))
        $rc0 = New-Object System.Drawing.Rectangle([int]$script:settings.Left, [int]$script:settings.Top, $sz0.Width, $sz0.Height)
        $vis0 = $false; foreach ($scr in [System.Windows.Forms.Screen]::AllScreens) { if ($scr.WorkingArea.IntersectsWith($rc0)) { $vis0 = $true } }
        $form.Size = $sz0
        if ($vis0) { $form.StartPosition = 'Manual'; $form.Location = $rc0.Location }
        if ($script:settings.Maximized) { $form.WindowState = 'Maximized' }
    } catch {}
}
if ($PosX -ne -32768) { $form.WindowState = 'Normal'; $form.StartPosition = 'Manual'; $form.Location = New-Object System.Drawing.Point($PosX, $PosY) }
if ($form.StartPosition -eq 'CenterScreen') {
    $pt0 = Get-StartPoint; $wa0 = [System.Windows.Forms.Screen]::FromPoint($pt0).WorkingArea
    $form.StartPosition = 'Manual'
    $form.Location = New-Object System.Drawing.Point(($wa0.X + [int](($wa0.Width - $form.Width) / 2)), ($wa0.Y + [int](($wa0.Height - $form.Height) / 2)))
}
$form.Icon = $script:appIcon
try { $script:errTimer.Stop(); $script:errTimer.Dispose() } catch {}
$script:errTimer = New-Object System.Windows.Forms.Timer; $script:errTimer.Interval = 3000; $script:errTimer.add_Tick({ Flush-Errors }); $script:errTimer.Start()
$script:thumbLoader = New-Object ThumbLoader($form); $script:prevLoader = New-Object ThumbLoader($form); $script:searcher = New-Object Searcher($form)

$split = N 'SplitContainer'; $split.Dock = 'Fill'; $split.FixedPanel = 'Panel1'; $split.BorderStyle = 'None'
$split.BackColor = $K.Content; $split.SplitterWidth = (D 4)
$split.Panel1.BackColor = $K.Content; $split.Panel1.Padding = (Pd '6,2,0,0'); $split.Panel2.BackColor = $K.Content

$tree = N 'TreeView'; $tree.Dock = 'Fill'; $tree.BorderStyle = 'None'; $tree.ImageList = $small; $tree.BackColor = $K.Content; $tree.ForeColor = $K.Fore
$tree.ShowLines = $false; $tree.HideSelection = $false; $tree.ItemHeight = (D 28); $tree.FullRowSelect = $true; $tree.Indent = (D 16)
$tree.add_HandleCreated({ [UI]::Theme($this.Handle, $dark) })
$split.Panel1.Controls.Add($tree)

$lv = N 'ListView'; $lv.Dock = 'Fill'; $lv.View = 'Details'; $lv.FullRowSelect = $true; $lv.HideSelection = $false
$lv.BorderStyle = 'None'; $lv.LabelEdit = $true; $lv.SmallImageList = $small; $lv.LargeImageList = $large
$lv.BackColor = $K.Content; $lv.ForeColor = $K.Fore; $lv.TileSize = (Sz '240,60'); $lv.AllowColumnReorder = $false
[void]$lv.Columns.Add('Name', (D 320)); [void]$lv.Columns.Add('Date modified', (D 160))
[void]$lv.Columns.Add('Type', (D 150)); [void]$lv.Columns.Add('Size', (D 100), 'Right')
[void]$lv.Columns.Add('', (D 20))     # filler column: gives the header's empty right-hand area our own colours
$script:realCols = 4
function Fit-Dummy {
    if ($lv.Columns.Count -lt 5) { return }
    $sum = 0; for ($i = 0; $i -lt 4; $i++) { $sum += $lv.Columns[$i].Width }
    $w = [Math]::Max(1, $lv.ClientSize.Width - $sum)
    if ($lv.Columns[4].Width -ne $w) { $lv.Columns[4].Width = $w }
}
$lv.add_HandleCreated({ [UI]::ThemeList($this.Handle, $dark) })
if ($script:settings -and $script:settings.View) { try { $lv.View = [string]$script:settings.View } catch {} }
Set-DB $lv
$split.Panel2.Controls.Add($lv)
$emptyLbl = N 'Label'; $emptyLbl.TextAlign = 'MiddleCenter'; $emptyLbl.BackColor = $K.Content; $emptyLbl.ForeColor = $K.Sub; $emptyLbl.Visible = $false
$emptyLbl.Text = 'This folder is empty'; $lv.Controls.Add($emptyLbl)
$lv.add_Resize({ $emptyLbl.Width = $lv.ClientSize.Width; Fit-Dummy; if ($script:content) { Update-ContentTile } })
$lv.add_ColumnWidthChanged({ Fit-Dummy })
$lv.add_ColumnWidthChanging({ param($s, $e) if ($e.ColumnIndex -ge 4) { $e.Cancel = $true; $e.NewWidth = $lv.Columns[4].Width } })

# ---------- status bar ----------
$status = N 'StatusStrip'; $status.ImageScalingSize = (Sz '20,20'); $status.SizingGrip = $false; $status.BackColor = $K.Content; $status.ForeColor = $K.Fore; $status.Padding = (Pd '8,0,8,0')
$stCount = N 'ToolStripStatusLabel'; $stCount.Text = '0 items'
$stSel = N 'ToolStripStatusLabel'; $stSel.Spring = $true; $stSel.TextAlign = 'MiddleLeft'
$vDet = N 'ToolStripButton'; $vDet.Image = New-Glyph 0xE8FD $K.Fore 16 20; $vDet.ToolTipText = 'Details view'
$vLrg = N 'ToolStripButton'; $vLrg.Image = New-Glyph 0xE80A $K.Fore 16 20; $vLrg.ToolTipText = 'Large icons view'
$vDet.add_Click({ Set-ViewMode 'Details' }); $vLrg.add_Click({ Set-ViewMode 'Large icons' })
[void]$status.Items.AddRange(@($stCount, $stSel, $vDet, $vLrg))

# ---------- command bar ----------
$cmd = N 'ToolStrip'; $cmd.GripStyle = 'Hidden'; $cmd.BackColor = $K.Chrome; $cmd.ForeColor = $K.Fore
$cmd.AutoSize = $false; $cmd.Height = (D 42); $cmd.Padding = (Pd '8,3,8,3'); $cmd.ImageScalingSize = (Sz '20,20')
function New-LineIcon([string]$kind) {
    $bmp = New-Object System.Drawing.Bitmap((D 20), (D 20)); $g = [System.Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'
    $g.ScaleTransform($script:dpiScale, $script:dpiScale)
    $pen = New-Object System.Drawing.Pen($K.Fore, [single]1.3)
    switch ($kind) {
        'new'     { $g.DrawEllipse($pen, 2, 2, 16, 16); $g.DrawLine($pen, 10, 6, 10, 14); $g.DrawLine($pen, 6, 10, 14, 10) }
        'view'    { foreach ($yy in 5, 8, 11, 14) { $g.DrawLine($pen, 3, $yy, 17, $yy) } }
        'details' { $g.DrawRectangle($pen, 2, 4, 16, 12); $g.DrawLine($pen, 11, 4, 11, 16); $g.DrawLine($pen, 13, 7, 16, 7); $g.DrawLine($pen, 13, 10, 16, 10); $g.DrawLine($pen, 13, 13, 16, 13) }
    }
    $g.Dispose(); $pen.Dispose(); $bmp
}
function Add-CmdSep { $sp = N 'ToolStripSeparator'; $sp.Margin = (Pd '6,0,6,0'); [void]$cmd.Items.Add($sp) }
function Add-Btn([int]$cp, $tip, [scriptblock]$sb, $color = $null) {
    if (-not $color) { $color = $K.Fore }
    $b = N 'ToolStripButton'; $b.Image = New-Glyph $cp $color 16 20; $b.ToolTipText = $tip; $b.DisplayStyle = 'Image'
    $b.Padding = (Pd '11,5,11,5'); $b.Margin = (Pd '0,0,1,0'); $b.add_Click($sb); [void]$cmd.Items.Add($b); $b
}
function New-DD($img, $label) {
    $d = N 'ToolStripDropDownButton'; $d.Image = $img; $d.Padding = (Pd '8,5,8,5'); $d.Margin = (Pd '0,0,1,0')
    if ($label) { $d.Text = $label; $d.DisplayStyle = 'ImageAndText' } else { $d.DisplayStyle = 'Image'; $d.ShowDropDownArrow = $false; $d.Padding = (Pd '11,5,11,5') }
    [void]$cmd.Items.Add($d); $d
}
function Add-Menu($menu, $text, $tag, [scriptblock]$sb, [int]$cp = 0) {
    $m = N 'ToolStripMenuItem' $text; $m.Tag = $tag; $m.add_Click($sb); $menu.DropDown.ImageScalingSize = (Sz '20,20')
    if (-not $menu.DropDown.Tag) { $menu.DropDown.Tag = 'r'; $menu.DropDown.add_HandleCreated({ [UI]::RoundCorners($this.Handle) }) }
    if ($cp) { $m.Image = New-Glyph $cp $K.Fore 16 20 }
    [void]$menu.DropDownItems.Add($m); $m
}
function Copy-Path {
    $paths = Get-SelPaths; if (-not $paths) { $paths = @($script:cur) }
    [System.Windows.Forms.Clipboard]::SetText((($paths | ForEach-Object { '"' + $_ + '"' }) -join "`r`n"))
}
$mNew = New-DD (New-LineIcon 'new') 'New'
[void](Add-Menu $mNew 'Folder' 'folder' { New-Entry 'folder' } 0xE8B7)
[void](Add-Menu $mNew 'Text Document' 'txt' { New-Entry 'txt' } 0xE8A5)
Add-CmdSep
$bCut = Add-Btn 0xE8C6 'Cut (Ctrl+X)' { Set-Clip $true } $K.Accent
$bCopy = Add-Btn 0xE8C8 'Copy (Ctrl+C)' { Set-Clip $false } $K.Accent
$bPaste = Add-Btn 0xE77F 'Paste (Ctrl+V)' { Invoke-Paste } $K.Accent
$bRen = Add-Btn 0xE8AC 'Rename (F2)' { Start-Rename } $K.Accent
$bShare = Add-Btn 0xE72D 'Copy as path' { Copy-Path } $K.Accent
$bDel = Add-Btn 0xE74D 'Delete (Del)' { Remove-Selected }
function New-ContextBtn($cp, $label, [scriptblock]$sb) {
    $b = N 'ToolStripButton' $label; $b.Image = New-Glyph $cp $K.Accent 16 20; $b.DisplayStyle = 'ImageAndText'; $b.Padding = (Pd '8,5,8,5'); $b.Margin = (Pd '0,0,1,0')
    $b.Visible = $false; $b.add_Click($sb); [void]$cmd.Items.Add($b); $b
}
$bWall = New-ContextBtn 0xE91B 'Set as background' { $wp = (Get-SelPaths)[0]; if (-not [Shell]::SetWallpaper($wp)) { Show-Err 'Windows could not set this picture as the desktop background.' } }
$bExtract = New-ContextBtn 0xE8B7 'Extract all' { Invoke-Extract }
$bEdit = New-ContextBtn 0xE70F 'Edit' { Start-Process notepad.exe -ArgumentList ('"' + (Get-SelPaths)[0] + '"') }
$bPlay = New-ContextBtn 0xE768 'Play' { Open-Selected }
Add-CmdSep
$mSort = New-DD (New-Glyph 0xE8CB $K.Fore 16 20) 'Sort'
$sortNames = @('Name', 'Date modified', 'Type', 'Size')
for ($ci = 0; $ci -lt 4; $ci++) { [void](Add-Menu $mSort $sortNames[$ci] $ci { Set-Sort $this.Tag }) }
[void]$mSort.DropDownItems.Add((N 'ToolStripSeparator'))
[void](Add-Menu $mSort 'Ascending' 'asc' { $script:sortAsc = $true; Update-View })
[void](Add-Menu $mSort 'Descending' 'desc' { $script:sortAsc = $false; Update-View })
[void]$mSort.DropDownItems.Add((N 'ToolStripSeparator'))
$mGrp = N 'ToolStripMenuItem' 'Group by'; $mGrp.Tag = 'grp'; [void]$mSort.DropDownItems.Add($mGrp)
foreach ($gname in 'None', 'Name', 'Type', 'Size', 'Date modified') { [void](Add-Menu $mGrp $gname $gname { $script:groupBy = $this.Tag; Update-View }) }
$mSort.DropDown.add_Opening({
    foreach ($mi in $mSort.DropDownItems) {
        if ($mi -isnot [System.Windows.Forms.ToolStripMenuItem]) { continue }
        if ($mi.Tag -is [int]) { $mi.Checked = ($mi.Tag -eq $script:sortCol) }
        elseif ($mi.Tag -eq 'asc') { $mi.Checked = $script:sortAsc }
        elseif ($mi.Tag -eq 'desc') { $mi.Checked = -not $script:sortAsc }
        elseif ($mi.Tag -eq 'grp') { foreach ($gi in $mi.DropDownItems) { $gi.Checked = ($gi.Tag -eq $script:groupBy) } }
    }
})
$mView = New-DD (New-LineIcon 'view') 'View'
foreach ($vm in $script:viewModes) { [void](Add-Menu $mView $vm $vm { Set-ViewMode $this.Tag }) }
$mView.DropDown.add_Opening({
    $cm = Get-ViewMode
    foreach ($mi in $mView.DropDownItems) { if ($mi -is [System.Windows.Forms.ToolStripMenuItem] -and $mi.Tag -is [string] -and $script:viewModes -contains $mi.Tag) { $mi.Checked = ($mi.Tag -eq $cm) } }
})
[void]$mView.DropDownItems.Add((N 'ToolStripSeparator'))
$mShow = N 'ToolStripMenuItem' 'Show'; [void]$mView.DropDownItems.Add($mShow)
$mh = Add-Menu $mShow 'Hidden items' 'hid' { $script:showHidden = $this.Checked; Update-View }; $mh.CheckOnClick = $true; $mh.Checked = $script:showHidden
$me = Add-Menu $mShow 'File name extensions' 'ext' { $script:showExt = $this.Checked; Update-View }; $me.CheckOnClick = $true; $me.Checked = $script:showExt
Add-CmdSep
$mMore = New-DD (New-Glyph 0xE712 $K.Fore 16 20) ''
[void](Add-Menu $mMore 'Open' '' { Open-Selected } 0xE8E5)
[void](Add-Menu $mMore 'Properties' '' { Show-Properties } 0xE946)
[void]$mMore.DropDownItems.Add((N 'ToolStripSeparator'))
[void](Add-Menu $mMore 'Select all' '' { foreach ($i in $lv.Items) { $i.Selected = $true } } 0xE8B3)
[void](Add-Menu $mMore 'Select none' '' { $lv.SelectedItems.Clear() } 0xE8E6)
[void](Add-Menu $mMore 'Invert selection' '' { foreach ($i in $lv.Items) { $i.Selected = -not $i.Selected } } 0xE8EF)
[void]$mMore.DropDownItems.Add((N 'ToolStripSeparator'))
[void](Add-Menu $mMore 'Undo' '' { Invoke-Undo } 0xE7A7)
[void](Add-Menu $mMore 'Redo' '' { Invoke-Redo } 0xE7A6)
[void]$mMore.DropDownItems.Add((N 'ToolStripSeparator'))
[void](Add-Menu $mMore 'Options' '' { Show-Options } 0xE713)
$bDet = N 'ToolStripButton' 'Details'; $bDet.Image = New-LineIcon 'details'; $bDet.DisplayStyle = 'ImageAndText'; $bDet.Alignment = 'Right'
$bDet.Padding = (Pd '8,5,8,5'); $bDet.Margin = (Pd '0,0,0,0'); $bDet.ToolTipText = 'Details pane'
$bDet.add_Click({ $dpane.Visible = -not $dpane.Visible; Update-Details })
[void]$cmd.Items.Add($bDet)

# ---------- navigation bar ----------
$nav = N 'Panel'; $nav.Dock = 'Top'; $nav.Height = (D 46); $nav.BackColor = $K.Chrome
function New-NavBtn([int]$cp, $x) {
    $b = N 'Button'; $b.Text = [string][char]$cp; $b.Font = $navFont; $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0
    $b.FlatAppearance.MouseOverBackColor = $K.Hover; $b.FlatAppearance.MouseDownBackColor = $K.Press
    $b.BackColor = $K.Chrome; $b.ForeColor = $K.Fore; $b.UseVisualStyleBackColor = $false; $b.TabStop = $false; $b.SetBounds((D $x), (D 6), (D 38), (D 34)); $b
}
$bBack = New-NavBtn 0xE72B 6; $bFwd = New-NavBtn 0xE72A 49; $bUp = New-NavBtn 0xE74A 92; $bRef = New-NavBtn 0xE72C 135

function New-RoundBox {
    $p = N 'Panel'; $p.BackColor = $K.Chrome; $p.Padding = (Pd '3,3,3,3')
    $p.add_Paint({ param($s, $e)
        $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'
        $r = New-Object System.Drawing.Rectangle(0, 0, ($s.Width - 1), ($s.Height - 1))
        $path = [UI]::Round($r, (D 6))
        $br = New-Object System.Drawing.SolidBrush($K.Box); $pen = New-Object System.Drawing.Pen($K.Border)
        $g.FillPath($br, $path); $g.DrawPath($pen, $path); $br.Dispose(); $pen.Dispose(); $path.Dispose()
    })
    Set-DB $p; $p
}
$addrBox = New-RoundBox
$crumbs = N 'FlowLayoutPanel'; $crumbs.Dock = 'Fill'; $crumbs.WrapContents = $false; $crumbs.BackColor = $K.Box; $crumbs.Padding = (Pd '2,0,0,0')
$editHost = N 'Panel'; $editHost.Dock = 'Fill'; $editHost.BackColor = $K.Box; $editHost.Padding = (Pd '8,6,4,0'); $editHost.Visible = $false
$addr = N 'TextBox'; $addr.Dock = 'Fill'; $addr.BorderStyle = 'None'; $addr.Font = $boxFont; $addr.BackColor = $K.Box; $addr.ForeColor = $K.Fore
$addr.AutoCompleteMode = 'SuggestAppend'; $addr.AutoCompleteSource = 'FileSystemDirectories'
$editHost.Controls.Add($addr)
$addrBox.Controls.Add($crumbs); $addrBox.Controls.Add($editHost)
$searchBox = New-RoundBox
$search = N 'TextBox'; $search.Dock = 'Fill'; $search.BorderStyle = 'None'; $search.Font = $boxFont; $search.BackColor = $K.Box; $search.ForeColor = $K.Fore
$sHost = N 'Panel'; $sHost.Dock = 'Fill'; $sHost.BackColor = $K.Box; $sHost.Padding = (Pd '8,6,0,0'); $sHost.Controls.Add($search)
$sIcon = N 'Label'; $sIcon.Dock = 'Right'; $sIcon.Width = (D 32); $sIcon.Font = (Fnt $iconFam 10)
$sIcon.Text = [string][char]0xE721; $sIcon.TextAlign = 'MiddleCenter'; $sIcon.BackColor = $K.Box; $sIcon.ForeColor = $K.Sub
$searchBox.Controls.Add($sHost); $searchBox.Controls.Add($sIcon)
$nav.Controls.AddRange(@($bBack, $bFwd, $bUp, $bRef, $addrBox, $searchBox))
function Layout-Nav {
    $w = $nav.ClientSize.Width; $sw = D 300
    $searchBox.SetBounds($w - $sw - (D 14), (D 6), $sw, (D 34))
    $addrBox.SetBounds((D 184), (D 6), [Math]::Max((D 120), $w - (D 184) - $sw - (D 30)), (D 34))
}
$nav.add_Resize({ Layout-Nav })
$addrBox.add_Resize({ if ($script:cur) { Update-Crumbs $script:cur } })
$sepLine = N 'Panel'; $sepLine.Dock = 'Top'; $sepLine.Height = (D 1); $sepLine.BackColor = $K.Sep

# ---------- details pane ----------
$dpane = N 'Panel'; $dpane.Dock = 'Right'; $dpane.Width = (D 300); $dpane.BackColor = $K.Content; $dpane.Visible = $false
$dline = N 'Panel'; $dline.Dock = 'Left'; $dline.Width = (D 1); $dline.BackColor = $K.Sep
$dpic = N 'PictureBox'; $dpic.SetBounds((D 24), (D 24), (D 252), (D 190)); $dpic.SizeMode = 'CenterImage'; $dpic.BackColor = $K.Content
$dname = N 'Label'; $dname.SetBounds((D 24), (D 224), (D 256), (D 46)); $dname.AutoEllipsis = $true; $dname.BackColor = $K.Content
$dname.Font = (Fnt $uiName 12 'Bold')
$dinfo = N 'Label'; $dinfo.SetBounds((D 24), (D 276), (D 256), (D 220)); $dinfo.ForeColor = $K.Sub; $dinfo.BackColor = $K.Content
$dpane.Controls.AddRange(@($dline, $dpic, $dname, $dinfo)); $split.Panel2.Controls.Add($dpane)
function Update-Details {
    if (-not $dpane.Visible) { return }
    $n = $lv.SelectedItems.Count; $script:prevPath = ''
    if ($n -eq 1) {
        $sel = $lv.SelectedItems[0]; $dname.Text = $sel.Text; $dpic.Image = $large.Images[$sel.Tag.Key]
        $info = "Type:  $($sel.SubItems[2].Text)`r`nDate modified:  $($sel.SubItems[1].Text)"
        if ($sel.SubItems[3].Text) { $info += "`r`nSize:  $($sel.SubItems[3].Text)" }
        $dinfo.Text = $info + "`r`nPath:  $($sel.Tag.Path)"
        if (-not $sel.Tag.Dir) { $script:prevPath = $sel.Tag.Path; $script:prevLoader.Clear(); $script:prevLoader.Request($sel.Tag.Path, $sel.Tag.Path, [Math]::Min(256, (D 256))) }
    } elseif ($n -gt 1) { $dpic.Image = $null; $dname.Text = "$n items selected"; $dinfo.Text = '' }
    else { $dpic.Image = $null; $dname.Text = $form.Text; $dinfo.Text = "$($lv.Items.Count) items" }
}

# ---------- title bar: tab + window controls (custom caption) ----------
$strip = New-Object TransPanel; $strip.Dock = 'Top'; $strip.Height = (D 38); $strip.BackColor = $K.Strip
$script:tabs = New-Object 'System.Collections.Generic.List[object]'; $script:ti = -1
$newTab = N 'Label'; $newTab.SetBounds((D 268), (D 8), (D 28), (D 28)); $newTab.Font = (Fnt $iconFam 9)
$newTab.Text = [string][char]0xE710; $newTab.TextAlign = 'MiddleCenter'; $newTab.BackColor = $K.Strip; $newTab.ForeColor = $K.Fore
$newTab.add_MouseEnter({ $this.BackColor = $K.Hover }); $newTab.add_MouseLeave({ $this.BackColor = $K.Strip })
$newTab.add_Click({ New-Tab 'Home' })

$tabEnter = { $t = $this.Tag; if (-not $t.Hover) { $t.Hover = $true; Style-Tab $t } }
$tabLeave = {
    $t = $this.Tag; $p = $t.Panel
    if (-not $p.ClientRectangle.Contains($p.PointToClient([System.Windows.Forms.Cursor]::Position))) { $t.Hover = $false; Style-Tab $t }
}
$script:drag = $null
$tabDown = { param($s, $e)
    if ($e.Button -ne 'Left') { return }
    $t = $s.Tag; if (-not $t.Active) { Select-Tab $t }
    $pos = [System.Windows.Forms.Cursor]::Position
    $script:drag = [pscustomobject]@{ T = $t; X0 = $pos.X; Y0 = $pos.Y; Off = ($strip.PointToClient($pos).X - $t.Panel.Left); Moved = $false }
}
$tabMove = { param($s, $e)
    $d = $script:drag; if (-not $d -or $e.Button -ne 'Left') { return }
    $pos = [System.Windows.Forms.Cursor]::Position
    if (-not $d.Moved -and [Math]::Abs($pos.X - $d.X0) -lt (D 5) -and [Math]::Abs($pos.Y - $d.Y0) -lt (D 5)) { return }
    $d.Moved = $true; $pt = $strip.PointToClient($pos)
    if ($script:tabs.Count -eq 1) { $script:drag = $null; [UI]::DragWindow($form.Handle); return }
    if ($pt.Y -gt (D 70) -or $pt.Y -lt -(D 30)) {
        $script:drag = $null; $tt = $d.T; $tp = if ($tt.Active) { $script:cur } else { $tt.Cur }
        New-Window $tp ($pos.X - (D 120)) ($pos.Y - (D 20)); Close-Tab $tt; return
    }
    $t = $d.T; $w = $t.Panel.Width; $step = $w + (D 2); $x0 = D 10
    $left = [Math]::Max($x0, [Math]::Min($x0 + $step * ($script:tabs.Count - 1), $pt.X - $d.Off))
    $t.Panel.Left = $left; $t.Panel.BringToFront()
    $target = [int][Math]::Floor(($left + $w / 2 - $x0) / $step); $target = [Math]::Max(0, [Math]::Min($script:tabs.Count - 1, $target))
    $ci = $script:tabs.IndexOf($t)
    if ($target -ne $ci) {
        $script:tabs.RemoveAt($ci); $script:tabs.Insert($target, $t)
        for ($k2 = 0; $k2 -lt $script:tabs.Count; $k2++) { if ($script:tabs[$k2].Active) { $script:ti = $k2 } }
        Layout-Tabs $t
    }
}
$tabUp = { param($s, $e)
    if ($e.Button -eq 'Middle') { Close-Tab $s.Tag; return }
    $d = $script:drag; $script:drag = $null
    if ($d -and $d.Moved) { Layout-Tabs }
}

function Style-Tab($t) {
    $fill = if ($t.Active) { $K.Chrome } elseif ($t.Hover) { $K.Hover } else { $K.Strip }
    $t.Fill = $fill
    foreach ($c in @($t.Icon, $t.Text, $t.Close)) { $c.BackColor = $fill }
    $t.Text.ForeColor = if ($t.Active) { $K.Fore } else { $K.Sub }
    $t.Close.Visible = ($t.Active -or $t.Hover -or $t.Panel.Width -ge (D 110))
    $t.Panel.Invalidate()
}
function Layout-Tabs($skip = $null) {
    $n = $script:tabs.Count; if ($n -eq 0) { return }
    $avail = $strip.ClientSize.Width - (D 10) - (D 138) - (D 44) - (D 16)
    $w = [Math]::Max((D 70), [Math]::Min((D 240), [int]($avail / $n) - (D 2))); $x = D 10
    foreach ($t in $script:tabs) {
        if ($t -ne $skip) { $t.Panel.SetBounds($x, (D 6), $w, (D 32)) } else { $t.Panel.Width = $w; $t.Panel.Height = (D 32); $t.Panel.Top = (D 6) }
        $t.Icon.SetBounds((D 12), (D 4), (D 24), (D 24))
        $t.Text.SetBounds((D 42), (D 4), [Math]::Max((D 10), $w - (D 42) - (D 32)), (D 24))
        $t.Close.SetBounds($w - (D 30), (D 4), (D 24), (D 24))
        Style-Tab $t; $x += $w + (D 2)
    }
    $newTab.Left = $x + (D 2); $newTab.Top = (D 8)
}
function New-Tab([string]$path, $hist = $null, [int]$hi = 0) {
    $t = [pscustomobject]@{ Cur = $path; Hist = (New-Object 'System.Collections.Generic.List[string]'); HI = 0; Fill = $K.Strip
                            Active = $false; Hover = $false; Panel = $null; Icon = $null; Text = $null; Close = $null }
    if ($null -ne $hist) { $t.Hist = $hist; $t.HI = $hi } else { $t.Hist.Add($path) }
    $p = N 'Panel'; $p.BackColor = $K.Strip; $p.Tag = $t; Set-DB $p
    $p.add_Paint({ param($s, $e)
        $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $w = $s.Width - 1; $h = $s.Height
        $path = New-Object System.Drawing.Drawing2D.GraphicsPath
        $r16 = D 16; $path.AddArc(0, 0, $r16, $r16, 180, 90); $path.AddArc($w - $r16, 0, $r16, $r16, 270, 90); $path.AddLine($w, $h, 0, $h); $path.CloseFigure()
        $br = New-Object System.Drawing.SolidBrush($s.Tag.Fill); $g.FillPath($br, $path); $br.Dispose(); $path.Dispose()
    })
    $ic = N 'Label'; $ic.ImageAlign = 'MiddleCenter'
    $tx = N 'Label'; $tx.TextAlign = 'MiddleLeft'; $tx.AutoEllipsis = $true; $tx.Text = Split-Path $path -Leaf
    $cl = N 'Label'; $cl.Font = (Fnt $iconFam 8); $cl.Text = [string][char]0xE711; $cl.TextAlign = 'MiddleCenter'; $cl.ForeColor = $K.Fore
    foreach ($c in @($p, $ic, $tx, $cl)) { $c.Tag = $t; $c.add_MouseEnter($tabEnter); $c.add_MouseLeave($tabLeave) }
    foreach ($c in @($p, $ic, $tx)) { $c.add_MouseDown($tabDown); $c.add_MouseMove($tabMove); $c.add_MouseUp($tabUp) }
    $cl.add_MouseEnter({ $this.BackColor = $K.Press }); $cl.add_MouseLeave({ $this.BackColor = $this.Tag.Fill })
    $cl.add_Click({ Close-Tab $this.Tag })
    $p.Controls.AddRange(@($ic, $tx, $cl))
    $t.Panel = $p; $t.Icon = $ic; $t.Text = $tx; $t.Close = $cl
    [void]$strip.Controls.Add($p); [void]$script:tabs.Add($t)
    Layout-Tabs; Select-Tab $t
}
function Select-Tab($t) {
    $old = if ($script:ti -ge 0 -and $script:ti -lt $script:tabs.Count) { $script:tabs[$script:ti] } else { $null }
    if ($old -eq $t) { return }
    if ($old) { $old.Cur = $script:cur; $old.Hist = $script:hist; $old.HI = $script:hi; $old.Active = $false; Style-Tab $old }
    $script:ti = $script:tabs.IndexOf($t); $t.Active = $true; Style-Tab $t
    $script:hist = $t.Hist; $script:hi = $t.HI
    Navigate $t.Cur $false
}
function Close-Tab($t) {
    if (-not $t) { return }
    if ($script:tabs.Count -le 1) { $form.Close(); return }
    $idx = $script:tabs.IndexOf($t); $was = $t.Active
    [void]$script:tabs.Remove($t); $strip.Controls.Remove($t.Panel); $t.Panel.Dispose()
    if ($was) { $script:ti = -1; Select-Tab $script:tabs[[Math]::Min($idx, $script:tabs.Count - 1)] }
    else { for ($i = 0; $i -lt $script:tabs.Count; $i++) { if ($script:tabs[$i].Active) { $script:ti = $i } } }
    Layout-Tabs
}
function Next-Tab([int]$d) {
    if ($script:tabs.Count -lt 2) { return }
    Select-Tab $script:tabs[($script:ti + $d + $script:tabs.Count) % $script:tabs.Count]
}
function New-Window([string]$path = '', [int]$x = -32768, [int]$y = -32768) {
    if (-not $path) { $path = $script:cur }
    $a = @('-STA','-NoProfile','-ExecutionPolicy','Bypass','-WindowStyle','Hidden','-File',"`"$PSCommandPath`"",'-Child','-Theme',$Theme)
    if ($path -and -not (Test-Virt $path)) { $a += @('-Start', "`"$path`"") }
    if ($x -ne -32768) { $a += @('-PosX', "$x", '-PosY', "$y") }
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList $a
}
function New-CapBtn([int]$cp, [bool]$isClose, [bool]$trans = $false) {
    $b = if ($trans) { New-Object TransLabel } else { N 'Label' }; $b.Dock = 'Right'; $b.Width = (D 46); $b.Font = (Fnt $iconFam 10)
    $b.Text = [string][char]$cp; $b.TextAlign = 'MiddleCenter'; $b.BackColor = $K.Strip; $b.ForeColor = $K.Fore; $b.Tag = $isClose
    $b.add_MouseEnter({
        if ($this.Tag) { $this.BackColor = [System.Drawing.ColorTranslator]::FromHtml('#C42B1C'); $this.ForeColor = [System.Drawing.Color]::White }
        else { $this.BackColor = $K.Hover }
    })
    $b.add_MouseLeave({ $this.BackColor = $K.Strip; $this.ForeColor = $K.Fore })
    $b
}
$bMin = New-CapBtn 0xE921 $false; $bMax = New-CapBtn 0xE922 $false $true; $bClose = New-CapBtn 0xE8BB $true
$bMin.add_Click({ $form.WindowState = 'Minimized' })
$bMax.add_Click({ if ($form.WindowState -eq 'Maximized') { $form.WindowState = 'Normal' } else { $form.WindowState = 'Maximized' } })
$bClose.add_Click({ $form.Close() })
$form.add_Resize({ $bMax.Text = [string][char]$(if ($form.WindowState -eq 'Maximized') { 0xE923 } else { 0xE922 }) })
$strip.Controls.AddRange(@($newTab, $bMin, $bMax, $bClose)); $strip.add_Resize({ Layout-Tabs; $form.MaxBtn = $bMax.Bounds })
function Update-Tab($leaf, $path) {
    if ($script:ti -lt 0 -or $script:ti -ge $script:tabs.Count) { return }
    $t = $script:tabs[$script:ti]; $t.Cur = $path; $t.Text.Text = $leaf
    $k2 = if ($path -eq 'This PC') { Add-GlyphIcon '::pc' 0xE7F8 $K.Accent } elseif ($path -eq 'Home') { Add-GlyphIcon '::home' 0xE80F $K.Accent } elseif ($path -eq 'Gallery') { Add-GlyphIcon '::gallery' 0xE91B $K.Accent } else { Add-Icon $path $path $false 0 }
    $t.Icon.Image = $small.Images[$k2]
}

$form.Controls.Add($split); $form.Controls.Add($status); $form.Controls.Add($cmd); $form.Controls.Add($sepLine); $form.Controls.Add($nav); $form.Controls.Add($strip)

# ---------- breadcrumbs ----------
$crumbMenu = N 'ContextMenuStrip'; $crumbMenu.add_HandleCreated({ [UI]::RoundCorners($this.Handle) })
function Add-CrumbItem($text, $path) {
    $m = N 'ToolStripMenuItem' $text; $m.Tag = $path; $m.add_Click({ Navigate $this.Tag }); [void]$crumbMenu.Items.Add($m)
}
function Show-CrumbMenu($btn) {
    $crumbMenu.Items.Clear(); $p = $btn.Tag; $n = 0
    try {
        if ($p -is [array]) { foreach ($sg in $p) { Add-CrumbItem $sg.T $sg.P } }
        elseif ($p -eq 'This PC') { foreach ($d in [IO.DriveInfo]::GetDrives()) { if ($d.IsReady) { Add-CrumbItem "$($d.Name.TrimEnd('\'))" $d.Name } } }
        else {
            foreach ($d in (New-Object IO.DirectoryInfo $p).GetDirectories()) {
                if ($d.Attributes -band 6) { continue }
                Add-CrumbItem $d.Name $d.FullName; $n++; if ($n -ge 80) { break }
            }
        }
    } catch {}
    if ($crumbMenu.Items.Count -eq 0) { $e = N 'ToolStripMenuItem' '(empty)'; $e.Enabled = $false; [void]$crumbMenu.Items.Add($e) }
    $crumbMenu.Show($btn, (New-Object System.Drawing.Point(0, $btn.Height)))
}
function New-Crumb($text, $tag, [bool]$chev) {
    $b = N 'Button'; $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0
    $b.FlatAppearance.MouseOverBackColor = $K.Hover; $b.FlatAppearance.MouseDownBackColor = $K.Press
    $b.BackColor = $K.Box; $b.ForeColor = $K.Fore; $b.Margin = (Pd '0,1,0,1'); $b.TabStop = $false; $b.Tag = $tag; $b.UseVisualStyleBackColor = $false
    if ($chev) { $b.Font = $chevFont; $b.Text = $text; $b.Size = (Sz '16,26'); $b.ForeColor = $K.Sub; $b.add_Click({ Show-CrumbMenu $this }) }
    else { $b.Font = $boxFont; $b.AutoSize = $true; $b.AutoSizeMode = 'GrowAndShrink'; $b.MinimumSize = (Sz '0,26'); $b.Padding = (Pd '4,0,4,0'); $b.Text = $text; $b.add_Click({ Navigate $this.Tag }) }
    $b
}
function Get-Segments([string]$path) {
    $list = New-Object 'System.Collections.Generic.List[object]'
    if ($path -eq 'Home' -or $path -eq 'Gallery') { $list.Add([pscustomobject]@{ T = $path; P = $path }); return $list }
    $list.Add([pscustomobject]@{ T = 'This PC'; P = 'This PC' })
    if ($path -ne 'This PC') {
        $root = [IO.Path]::GetPathRoot($path); $label = $root.TrimEnd('\')
        try { $di = New-Object IO.DriveInfo $root; $vl = if ($di.VolumeLabel) { $di.VolumeLabel } else { 'Local Disk' }; $label = "$vl ($($root.TrimEnd('\')))" } catch {}
        $list.Add([pscustomobject]@{ T = $label; P = $root })
        $acc = $root.TrimEnd('\')
        foreach ($r in $path.Substring($root.Length).Split('\', [StringSplitOptions]::RemoveEmptyEntries)) {
            $acc = "$acc\$r"; $list.Add([pscustomobject]@{ T = $r; P = $acc })
        }
    }
    $list
}
function Update-Crumbs([string]$path) {
    $crumbs.SuspendLayout(); $crumbs.Controls.Clear()
    $ic = N 'Label'; $ic.AutoSize = $false; $ic.Size = (Sz '30,26'); $ic.Margin = (Pd '0,1,0,1'); $ic.BackColor = $K.Box; $ic.ImageAlign = 'MiddleCenter'
    $ic.Image = $(if ($path -eq 'Home' -and $script:art['favorites']) { Get-ArtBitmap 'favorites' (D 22) } elseif ($path -eq 'Gallery' -and $script:art['pictures']) { Get-ArtBitmap 'pictures' (D 22) } else { New-Glyph $(if ($path -eq 'Home') { 0xE80F } elseif ($path -eq 'Gallery') { 0xE91B } else { 0xE7F8 }) $K.Fore 16 24 }); $ic.add_Click({ Edit-Address })
    [void]$crumbs.Controls.Add($ic)
    if ($path -ne 'Home' -and $path -ne 'Gallery') { [void]$crumbs.Controls.Add((New-Crumb ([string][char]0xE76C) 'This PC' $true)) }
    $segs = @(Get-Segments $path); $avail = $crumbs.ClientSize.Width - (D 82); $start = 0; $tot = 0
    for ($i = $segs.Count - 1; $i -ge 0; $i--) {
        $wd = [System.Windows.Forms.TextRenderer]::MeasureText($segs[$i].T, $boxFont).Width + (D 26)
        if ($i -lt $segs.Count - 1 -and ($tot + $wd) -gt $avail) { $start = $i + 1; break }
        $tot += $wd
    }
    if ($start -gt 0) {
        $eb = New-Crumb ([string][char]0xE76C) $null $true; $eb.Text = '...'; $eb.Font = $boxFont; $eb.Size = (Sz '30,26'); $eb.Tag = @($segs[0..($start - 1)])
        [void]$crumbs.Controls.Add($eb)
    }
    for ($i = $start; $i -lt $segs.Count; $i++) {
        [void]$crumbs.Controls.Add((New-Crumb $segs[$i].T $segs[$i].P $false))
        [void]$crumbs.Controls.Add((New-Crumb ([string][char]0xE76C) $segs[$i].P $true))
    }
    $crumbs.ResumeLayout()
}
function Edit-Address { $crumbs.Visible = $false; $editHost.Visible = $true; $addr.Text = $script:cur; $addr.Focus(); $addr.SelectAll() }
function Show-Crumbs { $editHost.Visible = $false; $crumbs.Visible = $true }
$crumbs.add_Click({ Edit-Address }); $addr.add_Leave({ Show-Crumbs })

# ---------- listing ----------
function Sort-Infos($infos) { [UI]::SortInfos([System.IO.FileSystemInfo[]]$infos, $script:sortCol, [bool]$script:sortAsc) }
function Test-Virt([string]$p = $script:cur) { $p -eq 'This PC' -or $p -eq 'Home' -or $p -eq 'Gallery' }
function New-ListItem($i) {
    $dir = $i -is [IO.DirectoryInfo]; $name = $i.Name
    if ($dir) {
        # folders with a custom icon (desktop.ini / OneDrive / special folders) carry ReadOnly or System: give them their real icon
        if ($i.Attributes -band 5) { $key = Add-Icon $i.FullName $i.FullName $false 0 } else { $key = Add-Icon '::dir' 'folder' $true 0x10 }
        $type = 'File folder'; $size = ''
    } else {
        $ext = $i.Extension.ToLower()
        if ($ext -in '.exe','.lnk','.ico','.msi','.scr') { $key = Add-Icon $i.FullName $i.FullName $false 0 }
        else { $key = Add-Icon "ext$ext" "x$ext" $true 0x80 }
        $type = Get-TypeName $ext; $size = '{0:N0} KB' -f [Math]::Ceiling($i.Length / 1KB)
        if (-not $script:showExt -and $ext) { $b = [IO.Path]::GetFileNameWithoutExtension($name); if ($b) { $name = $b } }
    }
    $it = N 'ListViewItem' $name; $it.ImageKey = $key
    [void]$it.SubItems.Add($i.LastWriteTime.ToString('g')); [void]$it.SubItems.Add($type); [void]$it.SubItems.Add($size)
    $it.Tag = [pscustomobject]@{ Path = $i.FullName; Dir = $dir; Key = $key; Len = $(if ($dir) { 0 } else { $i.Length }); Date = $i.LastWriteTime }
    if ($i.Attributes -band 2) { $it.ForeColor = $K.Sub }
    if ($script:cutPaths -contains $i.FullName) { $it.ForeColor = $K.Sub }
    $it
}
function Get-GroupKey($i, [string]$mode) {
    $dir = $i -is [IO.DirectoryInfo]
    switch ($mode) {
        'Date modified' {
            $d = $i.LastWriteTime.Date; $today = [DateTime]::Today
            $fd = [int][System.Globalization.CultureInfo]::CurrentCulture.DateTimeFormat.FirstDayOfWeek
            $wk = $today.AddDays(-((7 + [int]$today.DayOfWeek - $fd) % 7)); $mo = New-Object DateTime($today.Year, $today.Month, 1); $yr = New-Object DateTime($today.Year, 1, 1)
            if ($d -ge $today) { return @('Today', 0) }
            if ($d -ge $today.AddDays(-1)) { return @('Yesterday', 1) }
            if ($d -ge $wk) { return @('Earlier this week', 2) }
            if ($d -ge $wk.AddDays(-7)) { return @('Last week', 3) }
            if ($d -ge $mo) { return @('Earlier this month', 4) }
            if ($d -ge $mo.AddMonths(-1)) { return @('Last month', 5) }
            if ($d -ge $yr) { return @('Earlier this year', 6) }
            return @('A long time ago', 7)
        }
        'Name' {
            $c = "$($i.Name[0])".ToUpper()
            if ([char]::IsLetter($c[0])) { return @($c, (10 + [int][char]$c[0])) }
            if ([char]::IsDigit($c[0])) { return @('0 - 9', 5) }
            return @('&', 1)
        }
        'Type' { if ($dir) { return @('File folder', 0) } else { return @((Get-TypeName $i.Extension.ToLower()), 1) } }
        'Size' {
            if ($dir) { return @('Unspecified', 0) }
            $l = $i.Length
            if ($l -eq 0) { return @('Empty', 1) }
            if ($l -le 16KB) { return @('Tiny (0 - 16 KB)', 2) }
            if ($l -le 1MB) { return @('Small (16 KB - 1 MB)', 3) }
            if ($l -le 128MB) { return @('Medium (1 - 128 MB)', 4) }
            if ($l -le 1GB) { return @('Large (128 MB - 1 GB)', 5) }
            if ($l -le 4GB) { return @('Huge (1 - 4 GB)', 6) }
            return @('Gigantic (> 4 GB)', 7)
        }
    }
}
function Show-Items($infos) {
    $lv.BeginUpdate(); $lv.Items.Clear(); $lv.Groups.Clear()
    $mode = $script:groupBy; $gmap = @{}; $gkey = @{}
    if ($mode -ne 'None') {
        $gdata = @{}
        foreach ($i in $infos) {
            $gr = Get-GroupKey $i $mode; $gkey[$i.FullName] = $gr[0]
            if (-not $gdata.ContainsKey($gr[0])) { $gdata[$gr[0]] = [pscustomobject]@{ Key = $gr[0]; Ord = $gr[1]; Count = 0 } }
            $gdata[$gr[0]].Count++
        }
        $ord = @($gdata.Values | Sort-Object Ord, Key)
        if ((-not $script:sortAsc) -and $mode -ne 'Date modified') { [array]::Reverse($ord) }
        foreach ($gd in $ord) { $grp = New-Object System.Windows.Forms.ListViewGroup("$($gd.Key) ($($gd.Count))"); [void]$lv.Groups.Add($grp); $gmap[$gd.Key] = $grp }
        $lv.ShowGroups = $true
    } else { $lv.ShowGroups = $false }
    $arr = New-Object 'System.Collections.Generic.List[System.IO.FileSystemInfo]'
    foreach ($x in $infos) { $arr.Add($x) }
    $fsi = $arr.ToArray()
    $extKey = New-Object 'System.Collections.Generic.Dictionary[string,string]'; $extType = New-Object 'System.Collections.Generic.Dictionary[string,string]'
    foreach ($ex in [UI]::DistinctExts($fsi)) {
        $extType[$ex] = Get-TypeName $ex
        if ($ex -notin '.exe', '.lnk', '.ico', '.msi', '.scr') { $extKey[$ex] = Add-Icon "ext$ex" "x$ex" $true 0x80 }
    }
    $dirKey = Add-Icon '::dir' 'folder' $true 0x10
    $special = New-Object 'System.Collections.Generic.List[System.Windows.Forms.ListViewItem]'
    $items = [UI]::MakeItems($fsi, [bool]$script:showExt, $extKey, $extType, $dirKey, $K.Sub, [string[]]@($script:cutPaths), $special)
    foreach ($sp in $special) {
        if ($sp.Tag.Dir -and ($script:codeNames -contains $sp.Text.ToLower())) { $kk = Add-Icon '::code' 'folder' $true 0x10 }
        else { $pth0 = $sp.Tag.Path; $kk = Add-Icon $pth0 $pth0 $false 0 }
        $sp.ImageKey = $kk; $sp.Tag.Key = $kk
    }
    if ($mode -ne 'None') { foreach ($it in $items) { $it.Group = $gmap[$gkey[$it.Tag.Path]] } }
    $lv.Items.AddRange($items)
    $lv.EndUpdate(); $emptyLbl.Image = $null; $emptyLbl.TextAlign = 'MiddleCenter'; $emptyLbl.Text = 'This folder is empty'; $emptyLbl.SetBounds((D 0), (D 46), $lv.ClientSize.Width, (D 30))
    $emptyLbl.Visible = ($lv.Items.Count -eq 0); $emptyLbl.BringToFront(); Apply-Images
}
function Show-Drives {
    $lv.BeginUpdate(); $lv.Items.Clear(); $lv.Groups.Clear()
    $grpF = New-Object System.Windows.Forms.ListViewGroup('Folders'); $grpD = New-Object System.Windows.Forms.ListViewGroup('Devices and drives')
    [void]$lv.Groups.Add($grpF); [void]$lv.Groups.Add($grpD); $nf = 0; $nd = 0
    foreach ($f in $kf.Keys) {
        $p = [Shell]::KnownFolder($kf[$f]); if (-not $p) { $p = Join-Path $env:USERPROFILE $f }
        if (-not (Test-Path -LiteralPath $p)) { continue }
        $it = N 'ListViewItem' $f; $it.ImageKey = (Add-Icon $p $p $false 0)
        [void]$it.SubItems.Add(''); [void]$it.SubItems.Add('System Folder'); [void]$it.SubItems.Add('')
        $it.Group = $grpF; $it.Tag = [pscustomobject]@{ Path = $p; Dir = $true; Key = $it.ImageKey; Free = 0; Total = 0 }
        [void]$lv.Items.Add($it); $nf++
    }
    $names = @{ Fixed = 'Local Disk'; Removable = 'Removable Drive'; Network = 'Network Drive'; CDRom = 'DVD Drive' }
    foreach ($d in [IO.DriveInfo]::GetDrives()) {
        if (-not $d.IsReady) { continue }
        $tn = $names["$($d.DriveType)"]; $label = if ($d.VolumeLabel) { $d.VolumeLabel } else { $tn }
        $it = N 'ListViewItem' "$label ($($d.Name.TrimEnd('\')))"; $it.ImageKey = (Add-Icon $d.Name $d.Name $false 0)
        [void]$it.SubItems.Add("$(Fmt-Gb $d.AvailableFreeSpace) free of $(Fmt-Gb $d.TotalSize)"); [void]$it.SubItems.Add($tn); [void]$it.SubItems.Add((Fmt-Gb $d.TotalSize))
        $it.Group = $grpD; $it.Tag = [pscustomobject]@{ Path = $d.Name; Dir = $true; Key = $it.ImageKey; Free = [double]$d.AvailableFreeSpace; Total = [double]$d.TotalSize }
        [void]$lv.Items.Add($it); $nd++
    }
    $grpF.Header = "Folders ($nf)"; $grpD.Header = "Devices and drives ($nd)"; $lv.ShowGroups = $true
    $lv.EndUpdate(); $emptyLbl.Visible = $false; Apply-Images
}
function Test-DefaultPin([string]$p) {
    if ($p -eq $env:USERPROFILE) { return $true }
    foreach ($f in $kf.Keys) { if ([Shell]::KnownFolder($kf[$f]) -eq $p) { return $true } }
    $false
}
function Add-PinNode([string]$p) {
    $nm = Split-Path $p -Leaf; if (-not $nm) { $nm = $p }
    $n = New-Node $nm $p (Add-Icon $p $p $false 0); Add-Dummy $n; $tree.Nodes.Insert($pc.Index, $n)
}
function Remove-PinNode([string]$p) { foreach ($n in @($tree.Nodes)) { if ($n.Tag -eq $p) { $tree.Nodes.Remove($n) } } }
function Set-Pin([string]$p, [bool]$pin) {
    if (-not $p) { return }
    if ($pin) { if (-not $script:pinned.Contains($p)) { [void]$script:pinned.Add($p); Add-PinNode $p } }
    else { $script:pinned.Remove($p); Remove-PinNode $p }
    if ($script:cur -eq 'Home') { Update-View }
}
function Add-PinCtx {
    if ($lv.SelectedItems.Count -ne 1 -or -not $lv.SelectedItems[0].Tag.Dir) { return }
    $pp = $lv.SelectedItems[0].Tag.Path
    if (Test-DefaultPin $pp) { return }
    if ($script:pinned.Contains($pp)) { Add-Ctx 'Unpin from Quick access' { Set-Pin ((Get-SelPaths)[0]) $false } $false $true 0xE77A }
    else { Add-Ctx 'Pin to Quick access' { Set-Pin ((Get-SelPaths)[0]) $true } $false $true 0xE718 }
}
function Add-HomeTile($name, $path, $group, $sub) {
    $it = N 'ListViewItem' $name; $it.ImageKey = (Add-Icon $path $path $false 0)
    [void]$it.SubItems.Add(''); [void]$it.SubItems.Add('File folder'); [void]$it.SubItems.Add('')
    $it.Group = $group; $it.Tag = [pscustomobject]@{ Path = $path; Dir = $true; Key = $it.ImageKey; Len = 0; Free = 0; Total = 0; Sub = $sub }
    [void]$lv.Items.Add($it)
}
function Show-Home {
    $lv.BeginUpdate(); $lv.Items.Clear(); $lv.Groups.Clear()
    $grpQ = New-Object System.Windows.Forms.ListViewGroup('Quick access'); $grpR = New-Object System.Windows.Forms.ListViewGroup('Recent')
    [void]$lv.Groups.Add($grpQ); [void]$lv.Groups.Add($grpR); $nq = 0; $nr = 0
    Add-HomeTile $env:USERNAME $env:USERPROFILE $grpQ 'Home folder'; $nq++
    foreach ($f in $kf.Keys) {
        $p = [Shell]::KnownFolder($kf[$f]); if (-not $p) { $p = Join-Path $env:USERPROFILE $f }
        if (Test-Path -LiteralPath $p) { Add-HomeTile $f $p $grpQ (Split-Path $p -Parent); $nq++ }
    }
    foreach ($pp in @($script:pinned)) {
        if (Test-Path -LiteralPath $pp -PathType Container) { $nm = Split-Path $pp -Leaf; if (-not $nm) { $nm = $pp }; Add-HomeTile $nm $pp $grpQ 'Pinned'; $nq++ }
    }
    try {
        $sh = New-Object -ComObject WScript.Shell; $seen = @{}
        $links = Get-ChildItem -LiteralPath ([Environment]::GetFolderPath('Recent')) -Filter '*.lnk' -Force -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 80
        foreach ($l in $links) {
            if ($nr -ge 30) { break }
            $tgt = $sh.CreateShortcut($l.FullName).TargetPath
            if (-not $tgt -or $seen.ContainsKey($tgt) -or -not (Test-Path -LiteralPath $tgt)) { continue }
            $seen[$tgt] = 1
            $fi = Get-Item -LiteralPath $tgt -Force -ErrorAction SilentlyContinue; if (-not $fi) { continue }
            $it = New-ListItem $fi; $it.Group = $grpR
            $it.Tag | Add-Member -NotePropertyName Sub -NotePropertyValue "$($l.LastWriteTime.ToString('g'))   $(Split-Path $tgt -Parent)"
            [void]$lv.Items.Add($it); $nr++
        }
    } catch {}
    $grpQ.Header = "Quick access ($nq)"; $grpR.Header = "Recent ($nr)"; if ($nr -eq 0) { $lv.Groups.Remove($grpR) }
    $lv.ShowGroups = $true; $lv.EndUpdate(); $emptyLbl.Visible = $false; Apply-Images
}
function Show-Gallery {
    $lv.BeginUpdate(); $lv.Items.Clear(); $lv.Groups.Clear(); $lv.ShowGroups = $false; $lv.EndUpdate()
    $emptyLbl.Visible = $false; Apply-Images
}
function Start-Gallery {
    $pics = [Shell]::KnownFolder('33E28130-4E1E-4676-835A-98395C3BC3BB'); if (-not $pics) { $pics = Join-Path $env:USERPROFILE 'Pictures' }
    $script:gallery = $true; $script:searching = $true; $stCount.Text = 'Loading pictures...'; $stSel.Text = ''
    $script:searcher.StartExt($pics, [string[]]@('.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp', '.heic', '.tif', '.tiff'), [bool]$script:showHidden, 1000)
}
function Finish-Gallery {
    $sorted = @($lv.Items | ForEach-Object { $_ } | Sort-Object { $_.Tag.Date } -Descending)
    $lv.BeginUpdate(); $lv.Items.Clear(); $lv.Groups.Clear(); $gm = @{}
    foreach ($it in $sorted) {
        $lab = $it.Tag.Date.ToString('MMMM yyyy')
        if (-not $gm.ContainsKey($lab)) { $gg = New-Object System.Windows.Forms.ListViewGroup($lab); [void]$lv.Groups.Add($gg); $gm[$lab] = $gg }
        $it.Group = $gm[$lab]
    }
    $lv.ShowGroups = $true; $lv.Items.AddRange([System.Windows.Forms.ListViewItem[]]$sorted); $lv.EndUpdate()
}
function Set-Cols([bool]$pc) {
    if ($pc) { $t = 'Name','Free space','Type','Total size'; $lv.Columns[1].Width = (D 200); $lv.TileSize = (Sz '300,86') } else { $t = 'Name','Date modified','Type','Size'; $lv.Columns[1].Width = (D 160); $lv.TileSize = (Sz '240,60') }
    for ($i = 0; $i -lt 4; $i++) { $lv.Columns[$i].Text = $t[$i] }
}
function Update-Buttons {
    $has = ($lv.SelectedItems.Count -gt 0) -and ((-not (Test-Virt))); $ok = (-not (Test-Virt))
    $bCut.Enabled = $has; $bCopy.Enabled = $has; $bDel.Enabled = $has; $bShare.Enabled = $ok; $bRen.Enabled = ($lv.SelectedItems.Count -eq 1) -and $ok
    $bPaste.Enabled = $ok -and [System.Windows.Forms.Clipboard]::ContainsFileDropList(); $mNew.Enabled = $ok
    $one = ($lv.SelectedItems.Count -eq 1) -and $ok; $sp1 = if ($one) { $lv.SelectedItems[0] } else { $null }
    $bWall.Visible = [bool]($one -and -not $sp1.Tag.Dir -and ($sp1.Tag.Path -match '\.(jpe?g|png|bmp|gif)$'))
    $bExtract.Visible = [bool]($one -and -not $sp1.Tag.Dir -and ($sp1.Tag.Path -like '*.zip'))
    $bEdit.Visible = [bool]($one -and -not $sp1.Tag.Dir -and ($sp1.Tag.Path -match '\.(txt|md|json|xml|ps1|bat|cmd|ini|log|csv|cs|py|js|ts|css|html?|ya?ml|cfg|conf|sql|sh)$'))
    $bPlay.Visible = [bool]($one -and -not $sp1.Tag.Dir -and ($sp1.Tag.Path -match '\.(mp3|wav|flac|m4a|aac|ogg|wma|mp4|mkv|avi|mov|wmv|webm|m4v)$'))
}
function Update-Status {
    $stCount.Text = "$($lv.Items.Count) items"
    $n = $lv.SelectedItems.Count
    if ($n -eq 0) { $stSel.Text = '' } else {
        $bytes = 0; foreach ($s in $lv.SelectedItems) { if (-not $s.Tag.Dir) { $bytes += $s.Tag.Len } }
        $plural = if ($n -gt 1) { 's' } else { '' }
        $stSel.Text = if ($bytes -gt 0) { "|   $n item$plural selected   $(Format-Bytes $bytes)" } else { "|   $n item$plural selected" }
    }
    Update-Buttons; Update-Details
}
function Update-View { if ($script:cur) { Navigate $script:cur $false } }
function Set-Sort($col) {
    if ($script:sortCol -eq $col) { $script:sortAsc = -not $script:sortAsc } else { $script:sortCol = $col; $script:sortAsc = ($col -ne 1) }
    Update-View
}
function Find-Node($nodes, $path) {
    foreach ($n in $nodes) { if ($n.Tag -eq $path) { return $n }; $r = Find-Node $n.Nodes $path; if ($r) { return $r } }
}
function Navigate([string]$path, [bool]$hist = $true) {
    Stop-Search; $script:gallery = $false
    if ($path -eq 'This PC' -or $path -eq 'Home' -or $path -eq 'Gallery') {
        if (-not (Test-Virt)) { $script:prevView = "$($lv.View)"; $script:prevPx = $script:iconPx }
        if ($path -eq 'Gallery') {
            $script:iconPx = [Math]::Max(96, $script:iconPx); New-XlList; $lv.View = 'LargeIcon'; Show-Gallery
        } else {
            $lv.View = 'Tile'
            if ($path -eq 'Home') { Set-Cols $false; $lv.TileSize = (Sz '300,86'); Show-Home } else { Set-Cols $true; Show-Drives }
        }
        [UI]::SortArrow($lv.Handle, 0, 0)
    } else {
        try { $path = [IO.Path]::GetFullPath($path); if ($path.Length -gt 3) { $path = $path.TrimEnd('\') } } catch {}
        if (-not (Test-Path -LiteralPath $path -PathType Container)) { Show-Err "Windows can't find '$path'. Check the spelling and try again."; return }
        try { $infos = [UI]::ListDir($path, [bool]$script:showHidden) } catch { Show-Err "You don't have permission to access $path"; return }
        if (Test-Virt) { if ($script:prevPx) { $script:iconPx = $script:prevPx }; $lv.View = $script:prevView; if ($lv.View -eq 'LargeIcon') { New-XlList }; Set-Cols $false; if ($script:content -and $lv.View -eq 'Tile') { Update-ContentTile } }
        Show-Items (Sort-Infos $infos)
        [UI]::SortArrow($lv.Handle, $script:sortCol, $(if ($script:sortAsc) { 1 } else { -1 }))
    }
    $script:cur = $path
    if ($hist) {
        if ($script:hi -lt $script:hist.Count - 1) { $script:hist.RemoveRange($script:hi + 1, $script:hist.Count - $script:hi - 1) }
        $script:hist.Add($path); $script:hi = $script:hist.Count - 1
    }
    $leaf = if ((Test-Virt $path) -or $path.Length -le 3) { $path } else { Split-Path $path -Leaf }
    $form.Text = $leaf; Update-Tab $leaf $path; Update-Crumbs $path; Show-Crumbs; $addr.Text = $path; $script:noSearchEvt = $true; $search.Text = ''; $script:noSearchEvt = $false
    [UI]::Cue($search.Handle, "Search $leaf")
    $bBack.Enabled = $script:hi -gt 0; $bFwd.Enabled = $script:hi -lt $script:hist.Count - 1; $bUp.Enabled = -not (Test-Virt $path)
    $n = Find-Node $tree.Nodes $path; if ($n -and $tree.SelectedNode -ne $n) { $tree.SelectedNode = $n }
    [UI]::ThemeList($lv.Handle, $dark); Fit-Dummy
    if ($path -eq 'Gallery') { Start-Gallery }
    Update-Status
}
function Go-Back { if ($script:hi -gt 0) { $script:hi--; Navigate $script:hist[$script:hi] $false } }
function Go-Fwd  { if ($script:hi -lt $script:hist.Count - 1) { $script:hi++; Navigate $script:hist[$script:hi] $false } }
function Go-Up {
    if ((Test-Virt)) { return }
    $p = Split-Path $script:cur -Parent
    if ($p) { Navigate $p } else { Navigate 'This PC' }
}

# ---------- file operations ----------
function Get-SelPaths { @($lv.SelectedItems | ForEach-Object { $_.Tag.Path }) }
function Open-Selected {
    if ($lv.SelectedItems.Count -eq 0) { return }
    $t = $lv.SelectedItems[0].Tag
    if ($t.Dir) { Navigate $t.Path } else { try { Start-Process -FilePath $t.Path } catch { Show-Err $_.Exception.Message } }
}
function Set-Clip([bool]$cut) {
    $paths = Get-SelPaths; if (-not $paths -or (Test-Virt)) { return }
    $sc = New-Object System.Collections.Specialized.StringCollection; $sc.AddRange([string[]]$paths)
    $do = New-Object System.Windows.Forms.DataObject; $do.SetFileDropList($sc)
    $do.SetData('Preferred DropEffect', [IO.MemoryStream]::new([byte[]]@($(if ($cut) { 2 } else { 5 }), 0, 0, 0)))
    [System.Windows.Forms.Clipboard]::SetDataObject($do, $true)
    $script:cutPaths = if ($cut) { $paths } else { @() }
    Update-View
}
function Get-Unique($path) {
    if (-not (Test-Path -LiteralPath $path)) { return $path }
    $dir = Split-Path $path -Parent; $isDir = Test-Path -LiteralPath $path -PathType Container
    $base = if ($isDir) { Split-Path $path -Leaf } else { [IO.Path]::GetFileNameWithoutExtension($path) }
    $ext = if ($isDir) { '' } else { [IO.Path]::GetExtension($path) }
    $n = 1
    do { $suffix = if ($n -eq 1) { ' - Copy' } else { " - Copy ($n)" }; $p = Join-Path $dir "$base$suffix$ext"; $n++ } while (Test-Path -LiteralPath $p)
    $p
}
function Transfer-Files($files, [string]$destDir, [bool]$cut) {
    $moved = @(); $created = @()
    foreach ($src in $files) {
        if ($src -eq $destDir) { continue }
        $dst = Join-Path $destDir (Split-Path $src -Leaf); $isDir = Test-Path -LiteralPath $src -PathType Container
        try {
            if ($cut) {
                if ((Split-Path $src -Parent) -eq $destDir) { continue }
                $dst = Get-Unique $dst
                if ($isDir) { $FS::MoveDirectory($src, $dst, 'AllDialogs') } else { $FS::MoveFile($src, $dst, 'AllDialogs') }
                $moved += , @($dst, $src)
            } else {
                $dst = Get-Unique $dst
                if ($isDir) { $FS::CopyDirectory($src, $dst, 'AllDialogs') } else { $FS::CopyFile($src, $dst, 'AllDialogs') }
                $created += $dst
            }
        } catch [OperationCanceledException] {} catch { Show-Err $_.Exception.Message }
    }
    if ($moved.Count -gt 0) { Push-Undo ([pscustomobject]@{ Kind = 'move'; Pairs = $moved }) }
    if ($created.Count -gt 0) { Push-Undo ([pscustomobject]@{ Kind = 'trash'; Paths = $created }) }
}
function Invoke-Paste {
    if ((Test-Virt) -or -not [System.Windows.Forms.Clipboard]::ContainsFileDropList()) { return }
    $files = [System.Windows.Forms.Clipboard]::GetFileDropList(); $cut = $false
    $s = [System.Windows.Forms.Clipboard]::GetData('Preferred DropEffect')
    if ($s) { $b = New-Object byte[] 4; [void]$s.Read($b, 0, 4); $cut = ($b[0] -eq 2) }
    Transfer-Files $files $script:cur $cut
    if ($cut) { $script:cutPaths = @(); [System.Windows.Forms.Clipboard]::Clear() }
    Update-View
}
function Remove-Selected {
    $paths = Get-SelPaths; if (-not $paths -or (Test-Virt)) { return }
    $done = @()
    foreach ($p in $paths) {
        try {
            if (Test-Path -LiteralPath $p -PathType Container) { $FS::DeleteDirectory($p, 'AllDialogs', 'SendToRecycleBin') }
            else { $FS::DeleteFile($p, 'AllDialogs', 'SendToRecycleBin') }
            $done += $p
        } catch [OperationCanceledException] {} catch { Show-Err $_.Exception.Message }
    }
    if ($done.Count -gt 0) { Push-Undo ([pscustomobject]@{ Kind = 'restore'; Paths = $done }) }
    Update-View
}
function Restore-FromRecycle($paths) {
    $bin = (New-Object -ComObject Shell.Application).Namespace(10); $items = @($bin.Items())
    foreach ($p in $paths) {
        $dir = Split-Path $p -Parent; $leaf = Split-Path $p -Leaf; $base = [IO.Path]::GetFileNameWithoutExtension($leaf)
        $cand = $items | Where-Object { $_.ExtendedProperty('System.Recycle.DeletedFrom') -eq $dir -and ($_.Name -eq $leaf -or $_.Name -eq $base) } |
            Sort-Object { $_.ExtendedProperty('System.Recycle.DateDeleted') } -Descending | Select-Object -First 1
        if ($cand) { $cand.InvokeVerb('undelete') }
    }
}
function Push-Undo($e) { $script:undo.Push($e); $script:redo.Clear() }
# runs one undo/redo entry and returns the entry that reverses it (so redo is just "undo the undo")
function Apply-Entry($u) {
    try {
        switch ($u.Kind) {
            'rename' {
                $leaf = [IO.Path]::GetFileName($u.To); $now = [IO.Path]::Combine([IO.Path]::GetDirectoryName($u.From), $leaf)
                if (Test-Path -LiteralPath $u.From -PathType Container) { $FS::RenameDirectory($u.From, $leaf) } else { $FS::RenameFile($u.From, $leaf) }
                return [pscustomobject]@{ Kind = 'rename'; From = $now; To = $u.From }
            }
            'trash' {
                foreach ($q in $u.Paths) {
                    if (Test-Path -LiteralPath $q -PathType Container) { $FS::DeleteDirectory($q, 'AllDialogs', 'SendToRecycleBin') }
                    elseif (Test-Path -LiteralPath $q) { $FS::DeleteFile($q, 'AllDialogs', 'SendToRecycleBin') }
                }
                return [pscustomobject]@{ Kind = 'restore'; Paths = $u.Paths }
            }
            'move' {
                $inv = @()
                foreach ($pr in $u.Pairs) {
                    if (Test-Path -LiteralPath $pr[0] -PathType Container) { $FS::MoveDirectory($pr[0], $pr[1], 'AllDialogs') } else { $FS::MoveFile($pr[0], $pr[1], 'AllDialogs') }
                    $inv += , @($pr[1], $pr[0])
                }
                return [pscustomobject]@{ Kind = 'move'; Pairs = $inv }
            }
            'restore' {
                Restore-FromRecycle $u.Paths; Start-Sleep -Milliseconds 300
                return [pscustomobject]@{ Kind = 'trash'; Paths = $u.Paths }
            }
        }
    } catch [OperationCanceledException] { return $null } catch { Show-Err $_.Exception.Message 'Undo'; return $null }
    return $null
}
function Invoke-Undo {
    if ($script:undo.Count -eq 0) { return }
    $inv = Apply-Entry ($script:undo.Pop()); if ($inv) { $script:redo.Push($inv) }
    Update-View
}
function Invoke-Redo {
    if ($script:redo.Count -eq 0) { return }
    $inv = Apply-Entry ($script:redo.Pop()); if ($inv) { $script:undo.Push($inv) }
    Update-View
}
function Get-FreeName([string]$dir, [string]$base, [string]$ext) {
    $q = Join-Path $dir "$base$ext"; $n = 2
    while (Test-Path -LiteralPath $q) { $q = Join-Path $dir "$base ($n)$ext"; $n++ }
    $q
}
function Invoke-Compress {
    $paths = @(Get-SelPaths); if ($paths.Count -eq 0 -or (Test-Virt)) { return }
    $base = if ($paths.Count -eq 1) { [IO.Path]::GetFileNameWithoutExtension($paths[0]) } else { Split-Path $script:cur -Leaf }
    if (-not $base) { $base = 'Archive' }
    $dest = Get-FreeName $script:cur $base '.zip'
    $form.Cursor = 'WaitCursor'
    try { Compress-Archive -LiteralPath $paths -DestinationPath $dest -ErrorAction Stop; Push-Undo ([pscustomobject]@{ Kind = 'trash'; Paths = @($dest) }) }
    catch { Show-Err $_.Exception.Message 'Compress to ZIP file' } finally { $form.Cursor = 'Default' }
    Update-View
}
function Invoke-Extract {
    $zip = (Get-SelPaths)[0]; if (-not $zip -or (Test-Virt)) { return }
    $dest = Get-FreeName (Split-Path $zip -Parent) ([IO.Path]::GetFileNameWithoutExtension($zip)) ''
    $form.Cursor = 'WaitCursor'
    try { Expand-Archive -LiteralPath $zip -DestinationPath $dest -ErrorAction Stop; Push-Undo ([pscustomobject]@{ Kind = 'trash'; Paths = @($dest) }) }
    catch { Show-Err $_.Exception.Message 'Extract All' } finally { $form.Cursor = 'Default' }
    Update-View
}
function Select-Name($it) {
    $len = $it.Text.Length
    if ($script:showExt -and -not $it.Tag.Dir) { $d = $it.Text.LastIndexOf('.'); if ($d -gt 0) { $len = $d } }
    [UI]::SelectName($lv.Handle, $len)
}
function Start-Rename { if ($lv.SelectedItems.Count -ge 1 -and (-not (Test-Virt))) { $lv.Focus(); $it = $lv.SelectedItems[0]; $it.BeginEdit(); Select-Name $it } }
function New-Entry($kind) {
    if ((Test-Virt)) { return }
    if ($kind -eq 'folder') { $base = 'New folder'; $ext = '' } else { $base = 'New Text Document'; $ext = '.txt' }
    $n = 1
    do { $name = if ($n -eq 1) { "$base$ext" } else { "$base ($n)$ext" }; $p = Join-Path $script:cur $name; $n++ } while (Test-Path -LiteralPath $p)
    try { New-Item -ItemType $(if ($kind -eq 'folder') { 'Directory' } else { 'File' }) -Path $p | Out-Null } catch { Show-Err $_.Exception.Message; return }
    Push-Undo ([pscustomobject]@{ Kind = 'trash'; Paths = @($p) })
    Navigate $script:cur $false
    foreach ($it in $lv.Items) { if ($it.Tag.Path -eq $p) { $it.Selected = $true; $it.EnsureVisible(); $lv.Focus(); $it.BeginEdit(); Select-Name $it; break } }
}
function Show-ShellMenu {
    if ((Test-Virt) -or $script:searching) { return }
    $sel = @(Get-SelPaths); $bg = ($sel.Count -eq 0)
    $paths = if ($bg) { @($script:cur) } else { $sel }
    try {
        $pos = [System.Windows.Forms.Cursor]::Position
        $ext = (([System.Windows.Forms.Control]::ModifierKeys -band [System.Windows.Forms.Keys]::Shift) -ne 0)
        if ([ShellCtx]::Show($form.Handle, [string[]]$paths, $bg, $pos.X, $pos.Y, $ext)) { Start-Sleep -Milliseconds 200; Update-View }
    } catch { Show-Err $_.Exception.Message }
}
function Request-Rebuild {
    $b = if ($form.WindowState -eq 'Normal') { $form.Bounds } else { $form.RestoreBounds }
    $script:rebuild = [pscustomobject]@{ Dpi = [int][Math]::Round($script:dpiScale * 96); X = $b.Left; Y = $b.Top; W = $b.Width; H = $b.Height }
    $script:uiCtx.ExitThread()
}
function Show-Options {
    $d = N 'Form'; $d.Text = 'Options'; $d.FormBorderStyle = 'FixedDialog'; $d.MaximizeBox = $false; $d.MinimizeBox = $false; $d.ShowInTaskbar = $false
    $d.StartPosition = 'CenterParent'; $d.ClientSize = (Sz '470,470'); $d.Font = $uiFont; $d.BackColor = $K.Content; $d.ForeColor = $K.Fore
    $pic = N 'PictureBox'; $pic.SetBounds((D 24), (D 18), (D 56), (D 56)); $pic.SizeMode = 'CenterImage'; $pic.BackColor = $K.Content
    $ab = Get-ArtBitmap 'settings' (D 52); if ($ab) { $pic.Image = $ab }; $d.Controls.Add($pic)
    $ttl = N 'Label'; $ttl.SetBounds((D 92), (D 26), (D 340), (D 36)); $ttl.Text = 'Options'; $ttl.Font = (Fnt $uiName 14 'Bold'); $ttl.BackColor = $K.Content; $d.Controls.Add($ttl)
    $y = D 92
    function Add-Check($text, $checked, [scriptblock]$sb) {
        $c = N 'CheckBox'; $c.Text = $text; $c.Checked = $checked; $c.SetBounds((D 28), $script:oy, (D 400), (D 26)); $c.BackColor = $K.Content; $c.ForeColor = $K.Fore
        $c.add_CheckedChanged($sb); $d.Controls.Add($c); $script:oy += (D 30)
    }
    function Add-Combo($label, $items, $current, [scriptblock]$sb) {
        $l = N 'Label'; $l.Text = $label; $l.SetBounds((D 28), ($script:oy + (D 4)), (D 150), (D 24)); $l.BackColor = $K.Content; $d.Controls.Add($l)
        $c = N 'ComboBox'; $c.DropDownStyle = 'DropDownList'; $c.FlatStyle = 'Flat'; $c.BackColor = $K.Box; $c.ForeColor = $K.Fore
        $c.SetBounds((D 190), $script:oy, (D 240), (D 28)); foreach ($it0 in $items) { [void]$c.Items.Add($it0) }
        $c.SelectedItem = $current; $c.add_SelectedIndexChanged($sb); $d.Controls.Add($c); $script:oy += (D 40)
    }
    $script:oy = $y
    Add-Check 'Show hidden items' $script:showHidden { $script:showHidden = $this.Checked; $mh.Checked = $this.Checked; Update-View }
    Add-Check 'Show file name extensions' $script:showExt { $script:showExt = $this.Checked; $me.Checked = $this.Checked; Update-View }
    Add-Check 'Show the Details pane' $dpane.Visible { $dpane.Visible = $this.Checked; Update-Details }
    $script:oy += (D 10)
    Add-Combo 'View' $script:viewModes (Get-ViewMode) { Set-ViewMode ([string]$this.SelectedItem) }
    Add-Combo 'Group by' @('None', 'Name', 'Type', 'Size', 'Date modified') $script:groupBy { $script:groupBy = [string]$this.SelectedItem; Update-View }
    Add-Combo 'Theme' @('Auto', 'Light', 'Dark') $script:themeSaved { $script:pendingTheme = [string]$this.SelectedItem }
    $nl = N 'Label'; $nl.Text = 'Theme changes apply when you close this window.'; $nl.SetBounds((D 190), ($script:oy - (D 34)), (D 260), (D 20)); $nl.ForeColor = $K.Sub; $nl.BackColor = $K.Content; $d.Controls.Add($nl)
    $script:oy += (D 14)
    function Add-Btn2($text, $x, $w, [scriptblock]$sb) {
        $b = N 'Button'; $b.Text = $text; $b.SetBounds($x, $script:oy, $w, (D 32)); $b.FlatStyle = 'Flat'; $b.BackColor = $K.Box; $b.ForeColor = $K.Fore
        $b.FlatAppearance.BorderColor = $K.Border; $b.UseVisualStyleBackColor = $false; $b.add_Click($sb); $d.Controls.Add($b); $b
    }
    [void](Add-Btn2 'Open error log' (D 28) (D 200) { if (Test-Path -LiteralPath $script:logPath) { Start-Process notepad.exe -ArgumentList ('"' + $script:logPath + '"') } else { [void][System.Windows.Forms.MessageBox]::Show('No errors have been logged yet.', 'Options', 'OK', 'Information') } })
    [void](Add-Btn2 'Open settings folder' (D 238) (D 200) { $sf = Split-Path $script:settingsPath -Parent; if (Test-Path -LiteralPath $sf) { Start-Process explorer.exe -ArgumentList ('"' + $sf + '"') } })
    $script:oy += (D 44)
    [void](Add-Btn2 'Reset to defaults' (D 28) (D 200) {
        if ([System.Windows.Forms.MessageBox]::Show('Reset view, sort, grouping, hidden items and theme to their defaults?', 'Options', 'YesNo', 'Question') -eq 'Yes') {
            $script:showHidden = $false; $script:showExt = $false; $script:groupBy = 'None'; $script:sortCol = 0; $script:sortAsc = $true
            $mh.Checked = $false; $me.Checked = $false; $dpane.Visible = $false; $script:pendingTheme = 'Auto'; Set-ViewMode 'Details'; Update-View
            $d.Close()
        } })
    $close = Add-Btn2 'Close' (D 338) (D 100) { $d.Close() }; $d.AcceptButton = $close; $d.CancelButton = $close
    $script:pendingTheme = $null
    [UI]::Chrome($d.Handle, $dark, $crChrome); [void]$d.ShowDialog($form)
    if ($script:pendingTheme -and $script:pendingTheme -ne $script:themeSaved) {
        $script:themeSaved = $script:pendingTheme; $script:themeMode = $script:themeSaved; $script:pendingTheme = $null
        Set-ThemeVars $script:themeMode; Request-Rebuild
    }
}
function Show-Properties {
    if ($lv.SelectedItems.Count -eq 0) { return }
    $sel = $lv.SelectedItems[0]; $t = $sel.Tag; $i = Get-Item -LiteralPath $t.Path -Force
    $rows = New-Object System.Collections.ArrayList
    [void]$rows.Add(@('Type:', $(if ($t.Dir) { 'File folder' } else { Get-TypeName $i.Extension.ToLower() })))
    [void]$rows.Add(@('Location:', (Split-Path $i.FullName -Parent)))
    if (-not $t.Dir) { [void]$rows.Add(@('Size:', "$(Format-Bytes $i.Length)  ($('{0:N0}' -f $i.Length) bytes)")) }
    [void]$rows.Add(@('Created:', "$($i.CreationTime)")); [void]$rows.Add(@('Modified:', "$($i.LastWriteTime)"))
    [void]$rows.Add(@('Accessed:', "$($i.LastAccessTime)")); [void]$rows.Add(@('Attributes:', "$($i.Attributes)"))
    $d = N 'Form'; $d.Text = "$($i.Name) Properties"; $d.FormBorderStyle = 'FixedDialog'; $d.MaximizeBox = $false; $d.MinimizeBox = $false
    $d.ShowInTaskbar = $false; $d.StartPosition = 'CenterParent'; $d.ClientSize = (Sz '400,380'); $d.Font = $uiFont; $d.BackColor = $K.Content; $d.ForeColor = $K.Fore
    $pic = N 'PictureBox'; $pic.SetBounds((D 22), (D 20), (D 48), (D 48)); $pic.Image = $large.Images[$sel.ImageKey]; $d.Controls.Add($pic)
    $nm = N 'Label'; $nm.SetBounds((D 86), (D 20), (D 292), (D 48)); $nm.Text = $i.Name; $nm.TextAlign = 'MiddleLeft'; $nm.Font = (Fnt $uiName 11); $nm.AutoEllipsis = $true; $d.Controls.Add($nm)
    $ln = N 'Panel'; $ln.SetBounds((D 22), (D 84), (D 356), (D 1)); $ln.BackColor = $K.Sep; $d.Controls.Add($ln)
    $y = D 100
    foreach ($r in $rows) {
        $l1 = N 'Label'; $l1.SetBounds((D 22), $y, (D 90), (D 22)); $l1.Text = $r[0]; $l1.ForeColor = $K.Sub
        $l2 = N 'Label'; $l2.SetBounds((D 116), $y, (D 262), (D 22)); $l2.Text = $r[1]; $l2.AutoEllipsis = $true
        $d.Controls.Add($l1); $d.Controls.Add($l2); $y += (D 30)
    }
    $ok = N 'Button'; $ok.Text = 'OK'; $ok.SetBounds((D 308), (D 336), (D 72), (D 30)); $ok.DialogResult = 'OK'; $ok.FlatStyle = 'Flat'; $ok.BackColor = $K.Box
    $ok.FlatAppearance.BorderColor = $K.Border; $ok.UseVisualStyleBackColor = $false; $d.Controls.Add($ok); $d.AcceptButton = $ok; $d.CancelButton = $ok
    [UI]::Chrome($d.Handle, $dark, $crChrome); [void]$d.ShowDialog($form)
}
$script:searching = $false; $script:noSearchEvt = $false
function Stop-Search { try { $script:searcher.Cancel(); $script:searchTimer.Stop() } catch {}; $script:searching = $false }
function Begin-Search([string]$term) {
    if (-not $term -or (Test-Virt)) { return }
    $script:searcher.Cancel(); $script:searching = $true
    $lv.BeginUpdate(); $lv.Items.Clear(); $lv.Groups.Clear(); $lv.ShowGroups = $false; $lv.EndUpdate()
    $emptyLbl.Visible = $false; $form.Text = "Search Results in $(Split-Path $script:cur -Leaf)"
    $stCount.Text = 'Searching...'; $stSel.Text = ''
    $script:searcher.Start($script:cur, $term, [bool]$script:showHidden)
}

# ---------- navigation tree ----------
function New-Node($text, $path, $key) {
    $n = N 'TreeNode' $text; $n.Tag = $path; $n.ImageKey = $key; $n.SelectedImageKey = $key; $n
}
function Add-Dummy($n) { [void]$n.Nodes.Add((New-Node '' '::dummy' '::dir')) }
$home1 = New-Node 'Home' 'Home' (Add-GlyphIcon '::home' 0xE80F $K.Accent)
[void]$tree.Nodes.Add($home1)
$gal = New-Node 'Gallery' 'Gallery' (Add-GlyphIcon '::gallery' 0xE91B $K.Accent); [void]$tree.Nodes.Add($gal)
$kf = [ordered]@{ Desktop = 'B4BFCC3A-DB2C-424C-B029-7FE99A87C641'; Downloads = '374DE290-123F-4565-9164-39C4925E467B'; Documents = 'FDD39AD0-238F-46AF-ADB4-6C85480369C7'
                  Pictures = '33E28130-4E1E-4676-835A-98395C3BC3BB'; Music = '4BD8D571-6D19-48D3-BE97-422220080E43'; Videos = '18989B1D-99B5-455B-841C-AB7C74E4DDFC' }
foreach ($f in $kf.Keys) {
    $p = [Shell]::KnownFolder($kf[$f]); if (-not $p) { $p = Join-Path $env:USERPROFILE $f }
    if (Test-Path -LiteralPath $p) { $n = New-Node $f $p (Add-Icon $p $p $false 0); Add-Dummy $n; [void]$tree.Nodes.Add($n) }
}
foreach ($pp in @($script:pinned)) {
    if (Test-Path -LiteralPath $pp -PathType Container) { $nm = Split-Path $pp -Leaf; if (-not $nm) { $nm = $pp }; $n = New-Node $nm $pp (Add-Icon $pp $pp $false 0); Add-Dummy $n; [void]$tree.Nodes.Add($n) }
}
$pc = New-Node 'This PC' 'This PC' (Add-GlyphIcon '::pc' 0xE7F8 $K.Accent)
foreach ($d in [IO.DriveInfo]::GetDrives()) {
    if (-not $d.IsReady) { continue }
    $lbl = if ($d.VolumeLabel) { $d.VolumeLabel } else { 'Local Disk' }
    $n = New-Node "$lbl ($($d.Name.TrimEnd('\')))" $d.Name (Add-Icon $d.Name $d.Name $false 0); Add-Dummy $n; [void]$pc.Nodes.Add($n)
}
[void]$tree.Nodes.Add($pc); $pc.Expand()
$rb = New-Node 'Recycle Bin' '::recycle' (Add-StockIcon '::recycle' 31); [void]$tree.Nodes.Add($rb)
$nw = New-Node 'Network' '::network' (Add-GlyphIcon '::network' 0xE839 $K.Accent); [void]$tree.Nodes.Add($nw)
$tree.add_BeforeExpand({ param($s, $e)
    $node = $e.Node
    if ($node.Nodes.Count -eq 1 -and $node.Nodes[0].Tag -eq '::dummy') {
        $node.Nodes.Clear()
        try {
            foreach ($d in (New-Object IO.DirectoryInfo $node.Tag).GetDirectories()) {
                if ($d.Attributes -band 6) { continue }
                $c = New-Node $d.Name $d.FullName (Add-Icon '::dir' 'folder' $true 0x10); Add-Dummy $c; [void]$node.Nodes.Add($c)
            }
        } catch {}
    }
})
$tree.add_AfterSelect({ param($s, $e)
    if ($e.Action -ne 'Unknown' -and ($e.Node.Tag -eq '::recycle' -or $e.Node.Tag -eq '::network')) {
        $uri = if ($e.Node.Tag -eq '::network') { 'shell:NetworkPlacesFolder' } else { 'shell:RecycleBinFolder' }
        try { Start-Process explorer.exe $uri } catch {}
        $n0 = Find-Node $tree.Nodes $script:cur; if ($n0) { $tree.SelectedNode = $n0 }
        return
    }
    if ($e.Action -ne 'Unknown' -and $e.Node.Tag -notlike '::*') { Navigate $e.Node.Tag }
})

# ---------- events ----------
$bBack.add_Click({ Go-Back }); $bFwd.add_Click({ Go-Fwd }); $bUp.add_Click({ Go-Up }); $bRef.add_Click({ Update-View })
$addr.add_KeyDown({ param($s, $e)
    if ($e.KeyCode -eq 'Enter') {
        $e.SuppressKeyPress = $true; $t = [Environment]::ExpandEnvironmentVariables($addr.Text.Trim().Trim('"'))
        if ($t -eq 'This PC' -or $t -eq 'Home' -or $t -eq 'Gallery') { Navigate $t }
        elseif (Test-Path -LiteralPath $t -PathType Leaf) { try { Start-Process $t } catch {} }
        else { Navigate $t }
        $lv.Focus()
    } elseif ($e.KeyCode -eq 'Escape') { Show-Crumbs; $lv.Focus() }
})
$script:searchTimer = New-Object System.Windows.Forms.Timer; $script:searchTimer.Interval = 400
$script:searchTimer.add_Tick({
    $script:searchTimer.Stop(); $t = $search.Text.Trim()
    if ($t) { Begin-Search $t } elseif ($script:searching) { Stop-Search; Update-View }
})
$search.add_TextChanged({ if (-not $script:noSearchEvt) { $script:searchTimer.Stop(); $script:searchTimer.Start() } })
$search.add_KeyDown({ param($s, $e)
    if ($e.KeyCode -eq 'Enter') { $e.SuppressKeyPress = $true; $script:searchTimer.Stop(); Begin-Search $search.Text.Trim() }
    elseif ($e.KeyCode -eq 'Escape') { $script:noSearchEvt = $true; $search.Text = ''; $script:noSearchEvt = $false; Stop-Search; Update-View; $lv.Focus() }
})
$script:searcher.add_Batch({ param($paths, $g)
    if (-not $script:searching) { return }
    $items = @(foreach ($pth in $paths) {
        try {
            $isDir = ([IO.File]::GetAttributes($pth) -band 16) -ne 0
            $fi = if ($isDir) { New-Object IO.DirectoryInfo $pth } else { New-Object IO.FileInfo $pth }
            New-ListItem $fi
        } catch {}
    })
    if ($items.Count -gt 0) {
        if ($script:xlActive) { foreach ($it in $items) { Ensure-Xl $it.Tag.Key } }
        $lv.Items.AddRange([System.Windows.Forms.ListViewItem[]]$items)
    }
    $stCount.Text = "$($lv.Items.Count) items found..."
})
$script:searcher.add_Done({ param($total)
    if (-not $script:searching) { return }
    if ($script:gallery -and $lv.Items.Count -gt 0) { Finish-Gallery }
    $stCount.Text = "$($lv.Items.Count) items"
    if ($lv.Items.Count -eq 0) {
        $nm = if ($script:gallery) { 'pictures' } else { 'search' }
        $emptyLbl.Text = $(if ($script:gallery) { 'No pictures found in your Pictures folder.' } else { 'No items match your search.' })
        if ($script:art[$nm]) { $emptyLbl.Image = Get-ArtBitmap $nm (D 96); $emptyLbl.ImageAlign = 'TopCenter'; $emptyLbl.TextAlign = 'BottomCenter'; $emptyLbl.SetBounds((D 0), (D 40), $lv.ClientSize.Width, (D 160)) }
        else { $emptyLbl.Image = $null; $emptyLbl.TextAlign = 'MiddleCenter'; $emptyLbl.SetBounds((D 0), (D 46), $lv.ClientSize.Width, (D 30)) }
        $emptyLbl.Visible = $true; $emptyLbl.BringToFront()
    }
    Apply-Images; Update-Buttons
})
$redBar = [System.Drawing.ColorTranslator]::FromHtml('#C42B1C')
$lv.add_DrawColumnHeader({ param($s, $e)
    $g = $e.Graphics; $r = $e.Bounds
    $hot = (($e.State -band [System.Windows.Forms.ListViewItemStates]::Hot) -ne 0) -and $e.ColumnIndex -lt 4
    $bg = New-Object System.Drawing.SolidBrush($(if ($hot) { $K.Hover } else { $K.Content })); $g.FillRectangle($bg, $r); $bg.Dispose()
    if ($e.ColumnIndex -ge 4) { return }
    $pen = New-Object System.Drawing.Pen($K.Sep); $g.DrawLine($pen, $r.Right - 1, $r.Y + (D 8), $r.Right - 1, $r.Bottom - (D 8)); $pen.Dispose()
    $al = if ($e.Header.TextAlign -eq 'Right') { 'Right' } else { 'Left' }
    $fl = [System.Windows.Forms.TextFormatFlags]"EndEllipsis, NoPrefix, SingleLine, VerticalCenter, $al"
    $tr = New-Object System.Drawing.Rectangle(($r.X + (D 8)), ($r.Y + (D 4)), ($r.Width - (D 16)), ($r.Height - (D 4)))
    [System.Windows.Forms.TextRenderer]::DrawText($g, $e.Header.Text, $uiFont, $tr, $K.Fore, $fl)
    if ((-not (Test-Virt)) -and $e.ColumnIndex -eq $script:sortCol) {
        $ar = New-Object System.Drawing.Rectangle($r.X, ($r.Y + (D 1)), $r.Width, (D 12))
        $cp = if ($script:sortAsc) { 0xE70E } else { 0xE70D }
        [System.Windows.Forms.TextRenderer]::DrawText($g, [string][char]$cp, $chevFont, $ar, $K.Sub, [System.Windows.Forms.TextFormatFlags]'HorizontalCenter, NoPadding, SingleLine')
    }
})
$lv.add_DrawSubItem({ param($s, $e) $e.DrawDefault = $true })
$lv.add_DrawItem({ param($s, $e)
    if ($script:content -and -not (Test-Virt) -and $lv.View -eq 'Tile') {
        $it = $e.Item; $g = $e.Graphics; $r = $e.Bounds; $g.SmoothingMode = 'AntiAlias'
        $bg = New-Object System.Drawing.SolidBrush($K.Content); $g.FillRectangle($bg, $r); $bg.Dispose()
        if ($it.Selected) {
            $rr = New-Object System.Drawing.Rectangle(($r.X + (D 2)), ($r.Y + (D 2)), ($r.Width - (D 4)), ($r.Height - (D 4)))
            $pth = [UI]::Round($rr, (D 5)); $br = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(70, $K.Accent)); $g.FillPath($br, $pth); $br.Dispose(); $pth.Dispose()
        }
        $img = $lv.LargeImageList.Images[$it.ImageKey]
        if ($img) { $isz = [Math]::Min($img.Width, (D 48)); $g.DrawImage($img, $r.X + (D 10), $r.Y + [int](($r.Height - $isz) / 2), $isz, $isz) }
        $tx = $r.X + (D 10) + (D 48) + (D 12); $bw = $r.Right - $tx - (D 12)
        $fl = [System.Windows.Forms.TextFormatFlags]'EndEllipsis, NoPrefix, SingleLine, Left'
        $nr = New-Object System.Drawing.Rectangle($tx, ($r.Y + (D 10)), $bw, (D 20))
        [System.Windows.Forms.TextRenderer]::DrawText($g, $it.Text, $uiFont, $nr, $K.Fore, $fl)
        $sub = "$($it.SubItems[2].Text)   |   Date modified: $($it.SubItems[1].Text)"
        if ($it.SubItems[3].Text) { $sub += "   |   Size: $($it.SubItems[3].Text)" }
        $sr = New-Object System.Drawing.Rectangle($tx, ($r.Y + (D 33)), $bw, (D 18))
        [System.Windows.Forms.TextRenderer]::DrawText($g, $sub, $smallFont, $sr, $K.Sub, $fl)
        $pen = New-Object System.Drawing.Pen($K.Sep); $g.DrawLine($pen, $tx, $r.Bottom - 1, $r.Right - (D 8), $r.Bottom - 1); $pen.Dispose()
        return
    }
    if ((-not (Test-Virt)) -or $lv.View -ne 'Tile') { $e.DrawDefault = $true; return }
    $it = $e.Item; $g = $e.Graphics; $r = $e.Bounds; $t = $it.Tag; $g.SmoothingMode = 'AntiAlias'
    $bg = New-Object System.Drawing.SolidBrush($K.Content); $g.FillRectangle($bg, $r); $bg.Dispose()
    if ($it.Selected -or (($e.State -band [System.Windows.Forms.ListViewItemStates]::Hot) -ne 0)) {
        $col = if ($it.Selected) { [System.Drawing.Color]::FromArgb(70, $K.Accent) } else { $K.Hover }
        $rr = New-Object System.Drawing.Rectangle(($r.X + (D 2)), ($r.Y + (D 2)), ($r.Width - (D 4)), ($r.Height - (D 4)))
        $pth = [UI]::Round($rr, (D 5)); $br = New-Object System.Drawing.SolidBrush($col); $g.FillPath($br, $pth); $br.Dispose(); $pth.Dispose()
    }
    $img = $large.Images[$it.ImageKey]
    if ($img) { $g.DrawImage($img, $r.X + (D 12), $r.Y + [int](($r.Height - (D 48)) / 2), (D 48), (D 48)) }
    $tx = $r.X + (D 12) + (D 48) + (D 12); $bw = $r.Right - $tx - (D 14)
    $fl = [System.Windows.Forms.TextFormatFlags]'EndEllipsis, NoPrefix, SingleLine, Left'
    if ($t.Total -gt 0) {
        $by = $r.Y + (D 38); $used = 1.0 - ($t.Free / $t.Total)
        $nr = New-Object System.Drawing.Rectangle($tx, ($r.Y + (D 12)), $bw, (D 20))
        [System.Windows.Forms.TextRenderer]::DrawText($g, $it.Text, $uiFont, $nr, $K.Fore, $fl)
        $tr = New-Object System.Drawing.Rectangle($tx, $by, $bw, (D 10))
        $pth = [UI]::Round($tr, (D 3)); $br = New-Object System.Drawing.SolidBrush($K.Press); $g.FillPath($br, $pth); $br.Dispose(); $pth.Dispose()
        $fw = [int][Math]::Max((D 6), [Math]::Round($bw * $used))
        $fr = New-Object System.Drawing.Rectangle($tx, $by, [Math]::Min($fw, $bw), (D 10))
        $fc = if ($used -ge 0.9) { $redBar } else { $K.Accent }
        $pth = [UI]::Round($fr, (D 3)); $br = New-Object System.Drawing.SolidBrush($fc); $g.FillPath($br, $pth); $br.Dispose(); $pth.Dispose()
        $sr = New-Object System.Drawing.Rectangle($tx, ($by + (D 15)), $bw, (D 18))
        [System.Windows.Forms.TextRenderer]::DrawText($g, "$(Fmt-Gb $t.Free) free of $(Fmt-Gb $t.Total)", $smallFont, $sr, $K.Sub, $fl)
    } elseif ($t.Sub) {
        $nr = New-Object System.Drawing.Rectangle($tx, ($r.Y + (D 16)), $bw, (D 20))
        [System.Windows.Forms.TextRenderer]::DrawText($g, $it.Text, $uiFont, $nr, $K.Fore, $fl)
        $sr = New-Object System.Drawing.Rectangle($tx, ($r.Y + (D 40)), $bw, (D 18))
        [System.Windows.Forms.TextRenderer]::DrawText($g, [string]$t.Sub, $smallFont, $sr, $K.Sub, $fl)
    } else {
        $nr = New-Object System.Drawing.Rectangle($tx, ($r.Y + [int](($r.Height - (D 20)) / 2)), $bw, (D 20))
        [System.Windows.Forms.TextRenderer]::DrawText($g, $it.Text, $uiFont, $nr, $K.Fore, $fl)
    }
})
$lv.OwnerDraw = $true
$script:thumbLoader.add_Ready({ param($key, $bmp)
    try {
        if ($key -like 'folder:*') { Add-FolderPreview $key $bmp; return }
        $it = $script:thumbItems[$key]
        if ($it -and $it.ListView -and $script:xlActive -and -not $xl.Images.ContainsKey($key)) {
            $px = $xl.ImageSize.Width; $canvas = New-Object System.Drawing.Bitmap($px, $px); $g = [System.Drawing.Graphics]::FromImage($canvas)
            $g.InterpolationMode = 'HighQualityBicubic'
            $sc = [Math]::Min($px / $bmp.Width, $px / $bmp.Height); $w = [int]($bmp.Width * $sc); $h = [int]($bmp.Height * $sc)
            $g.DrawImage($bmp, [int](($px - $w) / 2), [int](($px - $h) / 2), $w, $h); $g.Dispose()
            $xl.Images.Add($key, $canvas); $it.ImageKey = $key
        }
    } catch {} finally { $bmp.Dispose() }
})
$script:prevLoader.add_Ready({ param($key, $bmp)
    try {
        if ($key -eq $script:prevPath -and $dpane.Visible) {
            $sc = [Math]::Min(1.0, [Math]::Min($dpic.Width / $bmp.Width, $dpic.Height / $bmp.Height))
            $w = [Math]::Max(1, [int]($bmp.Width * $sc)); $h = [Math]::Max(1, [int]($bmp.Height * $sc))
            $fit = New-Object System.Drawing.Bitmap($w, $h); $g = [System.Drawing.Graphics]::FromImage($fit)
            $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($bmp, 0, 0, $w, $h); $g.Dispose(); $dpic.Image = $fit
        }
    } catch {} finally { $bmp.Dispose() }
})
$lv.add_MouseWheel({ param($s, $e)
    if (([System.Windows.Forms.Control]::ModifierKeys -band [System.Windows.Forms.Keys]::Control) -ne 0) {
        $i = [array]::IndexOf($script:viewModes, (Get-ViewMode))
        $i = if ($e.Delta -gt 0) { [Math]::Max(0, $i - 1) } else { [Math]::Min($script:viewModes.Count - 1, $i + 1) }
        Set-ViewMode $script:viewModes[$i]
        try { $e.Handled = $true } catch {}
    }
})
$lv.AllowDrop = $true
$lv.add_ItemDrag({ param($s, $e)
    $paths = Get-SelPaths; if (-not $paths -or (Test-Virt)) { return }
    $sc = New-Object System.Collections.Specialized.StringCollection; $sc.AddRange([string[]]$paths)
    $do = New-Object System.Windows.Forms.DataObject; $do.SetFileDropList($sc)
    [void]$lv.DoDragDrop($do, [System.Windows.Forms.DragDropEffects]'Copy, Move'); Update-View
})
$dragFx = { param($s, $e)
    if ($e.Data.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop) -and (-not (Test-Virt))) { $e.Effect = $(if ($e.KeyState -band 8) { 'Copy' } else { 'Move' }) }
}
$lv.add_DragEnter($dragFx); $lv.add_DragOver($dragFx)
$lv.add_DragDrop({ param($s, $e)
    $files = $e.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop)
    $pt = $lv.PointToClient((New-Object System.Drawing.Point($e.X, $e.Y))); $it = $lv.GetItemAt($pt.X, $pt.Y)
    $dest = if ($it -and $it.Tag.Dir) { $it.Tag.Path } else { $script:cur }
    Transfer-Files $files $dest (-not ($e.KeyState -band 8)); Update-View
})
$lv.add_ItemActivate({ Open-Selected })
$lv.add_MouseUp({ param($s, $e) if ($e.Button -eq 'Middle') { $it = $lv.GetItemAt($e.X, $e.Y); if ($it -and $it.Tag.Dir) { New-Tab $it.Tag.Path } } })
$lv.add_SelectedIndexChanged({ Update-Status })
$lv.add_ColumnClick({ param($s, $e) if ((-not (Test-Virt)) -and $e.Column -lt 4) { Set-Sort $e.Column } })
$lv.add_AfterLabelEdit({ param($s, $e)
    if ($null -eq $e.Label) { return }
    $it = $lv.Items[$e.Item]; $old = $it.Tag.Path; $new = $e.Label.Trim()
    if ($new -eq '' -or $new.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) {
        Show-Err 'A file name cannot be empty or contain any of the following characters: \ / : * ? " < > |'; $e.CancelEdit = $true; return
    }
    if (-not $it.Tag.Dir -and -not $script:showExt) {
        $x = [IO.Path]::GetExtension($old); if ($x -and -not $new.EndsWith($x, 'OrdinalIgnoreCase')) { $new += $x }
    }
    try {
        if ($new -ne (Split-Path $old -Leaf)) {
            if ($it.Tag.Dir) { $FS::RenameDirectory($old, $new) } else { $FS::RenameFile($old, $new) }
            $it.Tag.Path = Join-Path (Split-Path $old -Parent) $new
            Push-Undo ([pscustomobject]@{ Kind = 'rename'; From = $it.Tag.Path; To = $old })
        }
    } catch { Show-Err $_.Exception.Message 'Rename'; $e.CancelEdit = $true }
})
$lv.add_KeyDown({ param($s, $e)
    $kc = $e.KeyCode; $ctrl = $e.Control; $handled = $true
    if     ($ctrl -and $kc -eq 'C') { Set-Clip $false }
    elseif ($ctrl -and $kc -eq 'X') { Set-Clip $true }
    elseif ($ctrl -and $kc -eq 'V') { Invoke-Paste }
    elseif ($ctrl -and $kc -eq 'Z') { Invoke-Undo }
    elseif ($ctrl -and $kc -eq 'Y') { Invoke-Redo }
    elseif ($ctrl -and $kc -eq 'A') { foreach ($i in $lv.Items) { $i.Selected = $true } }
    elseif ($e.Shift -and $kc -eq 'F10') { Show-ShellMenu }
    elseif ($kc -eq 'Delete') { Remove-Selected }
    elseif ($kc -eq 'F2') { Start-Rename }
    elseif ($kc -eq 'Back') { Go-Back }
    elseif ($e.Alt -and $kc -eq 'Return') { Show-Properties }
    elseif ($kc -eq 'Return') { Open-Selected }
    else { $handled = $false }
    if ($handled) { $e.SuppressKeyPress = $true; $e.Handled = $true }
})
$form.add_KeyDown({ param($s, $e)
    $kc = $e.KeyCode
    if     ($e.Alt -and $kc -eq 'Left')  { Go-Back;  $e.Handled = $true }
    elseif ($e.Alt -and $kc -eq 'Right') { Go-Fwd;   $e.Handled = $true }
    elseif ($e.Alt -and $kc -eq 'Up')    { Go-Up;    $e.Handled = $true }
    elseif ($kc -eq 'F5') { Update-View; $e.Handled = $true }
    elseif (($e.Control -and $kc -eq 'L') -or ($e.Alt -and $kc -eq 'D') -or $kc -eq 'F4') { Edit-Address; $e.Handled = $true }
    elseif (($e.Control -and $kc -eq 'F') -or $kc -eq 'F3') { $search.Focus(); $e.Handled = $true }
    elseif ($e.Control -and $e.Shift -and $kc -eq 'N') { New-Entry 'folder'; $e.Handled = $true }
    elseif ($e.Control -and $e.Shift -and ($kc -in 'D1','D2','D3','D4','D5','D6','D7','D8')) { Set-ViewMode $script:viewModes[[int]("$kc".Substring(1)) - 1]; $e.Handled = $true }
    elseif ($e.Control -and -not $e.Shift -and $kc -eq 'T') { New-Tab 'Home'; $e.Handled = $true }
    elseif ($e.Control -and $kc -eq 'W') { Close-Tab $script:tabs[$script:ti]; $e.Handled = $true }
    elseif ($e.Control -and -not $e.Shift -and $kc -eq 'N') { New-Window; $e.Handled = $true }
})

# context menu
$ctx = N 'ContextMenuStrip'; $ctx.ShowCheckMargin = $false; $ctx.ImageScalingSize = (Sz '20,20'); $ctx.add_HandleCreated({ [UI]::RoundCorners($this.Handle) })
function Add-Ctx($text, [scriptblock]$sb, [bool]$bold = $false, [bool]$enabled = $true, [int]$cp = 0, $hint = '') {
    $m = N 'ToolStripMenuItem' $text; $m.add_Click($sb); $m.Enabled = $enabled
    if ($cp) { $m.Image = New-Glyph $cp $K.Fore 16 20 }
    if ($hint) { $m.ShowShortcutKeys = $true; $m.ShortcutKeyDisplayString = $hint }
    if ($bold) { $m.Font = New-Object System.Drawing.Font($m.Font, 'Bold') }
    [void]$ctx.Items.Add($m)
}
function Add-Sep { [void]$ctx.Items.Add((N 'ToolStripSeparator')) }
$ctx.add_Opening({ param($s, $e)
    if ((-not (Test-Virt)) -and (([System.Windows.Forms.Control]::ModifierKeys -band [System.Windows.Forms.Keys]::Shift) -ne 0)) { $e.Cancel = $true; Show-ShellMenu; return }
    $ctx.Items.Clear()
    if ((Test-Virt)) { Add-Ctx 'Open' { Open-Selected } $true ($lv.SelectedItems.Count -gt 0) 0xE8E5; if ($script:cur -eq 'Home') { Add-PinCtx }; return }
    if ($lv.SelectedItems.Count -gt 0) {
        Add-Ctx 'Open' { Open-Selected } $true $true 0xE8E5 'Enter'
        if ($lv.SelectedItems.Count -eq 1 -and $lv.SelectedItems[0].Tag.Dir) { Add-Ctx 'Open in new tab' { New-Tab $lv.SelectedItems[0].Tag.Path } $false $true 0xE8A7 }
        Add-PinCtx
        Add-Ctx 'Compress to ZIP file' { Invoke-Compress } $false $true 0xE8B7
        if ($lv.SelectedItems.Count -eq 1 -and $lv.SelectedItems[0].Tag.Path -like '*.zip') { Add-Ctx 'Extract All...' { Invoke-Extract } $false $true 0xE8B7 }
        Add-Sep
        Add-Ctx 'Cut' { Set-Clip $true } $false $true 0xE8C6 'Ctrl+X'; Add-Ctx 'Copy' { Set-Clip $false } $false $true 0xE8C8 'Ctrl+C'; Add-Sep
        Add-Ctx 'Rename' { Start-Rename } $false ($lv.SelectedItems.Count -eq 1) 0xE8AC 'F2'; Add-Ctx 'Delete' { Remove-Selected } $false $true 0xE74D 'Del'
        Add-Sep; Add-Ctx 'Properties' { Show-Properties } $false $true 0xE946 'Alt+Enter'
        Add-Sep; Add-Ctx 'Show more options' { Show-ShellMenu } $false $true 0xE712 'Shift+F10'
    } else {
        Add-Ctx 'Refresh' { Update-View } $false $true 0xE72C 'F5'; Add-Sep
        Add-Ctx 'Paste' { Invoke-Paste } $false ([System.Windows.Forms.Clipboard]::ContainsFileDropList()) 0xE77F 'Ctrl+V'; Add-Sep
        Add-Ctx 'New folder' { New-Entry 'folder' } $false $true 0xE8B7 'Ctrl+Shift+N'; Add-Ctx 'New text document' { New-Entry 'txt' } $false $true 0xE8A5
        Add-Sep; Add-Ctx 'Show more options' { Show-ShellMenu } $false $true 0xE712 'Shift+F10'
    }
})
$lv.ContextMenuStrip = $ctx

# ---------- go ----------
$startPath = if ($Start -and (Test-Path -LiteralPath $Start -PathType Container)) { $Start } else { 'Home' }
$form.add_TabKey({ param($d) Next-Tab $d })
$form.add_FormClosing({ Save-Settings })
$form.add_MaxHover({ param($hot) $bMax.BackColor = $(if ($hot) { $K.Hover } else { $K.Strip }) })
$form.add_FormClosed({ if (-not $script:rebuild) { $script:uiCtx.ExitThread() } })
$form.add_DpiChangedEx({ param($dpi, $x, $y, $w, $h)
    if ([Math]::Abs($dpi / 96.0 - $script:dpiScale) -lt 0.01) { return }
    $script:rebuild = [pscustomobject]@{ Dpi = $dpi; X = $x; Y = $y; W = $w; H = $h }
    $script:uiCtx.ExitThread()
})
$form.add_AppCmd({ param($c) if ($c -eq 1) { Go-Back } else { Go-Fwd } })
$form.add_Shown({
    try { $split.SplitterDistance = $(if ($script:settings -and $script:settings.NavWidth) { D $script:settings.NavWidth } else { D 250 }) } catch {}
    [UI]::Chrome($form.Handle, $dark, $crChrome); [UI]::ThemeList($lv.Handle, $dark)
    Layout-Nav; Layout-Tabs; if ($script:content) { Update-ContentTile }; $form.MaxBtn = $bMax.Bounds
    if ($script:restoreTabs) {
        foreach ($rt in $script:restoreTabs) { New-Tab $rt.Cur $rt.Hist $rt.HI }
        if ($script:restoreActive -ge 0 -and $script:restoreActive -lt $script:tabs.Count) { Select-Tab $script:tabs[$script:restoreActive] }
        $script:restoreTabs = $null
    } else { New-Tab $startPath }
    $lv.Focus()
    if ($script:settings -and $script:settings.DetailsPane) { $dpane.Visible = $true; Update-Details }
})
$form.Show()
}

# ---------- run (rebuilds the whole UI when the window moves to a monitor with a different DPI) ----------
[System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException)
[System.Windows.Forms.Application]::add_ThreadException({ param($sender, $ev)
    Write-Log ("UNHANDLED: " + $ev.Exception.ToString())
    try { $stSel.Text = 'Something went wrong - details were saved to error.log (Options > Open error log)' } catch {}
})
Write-Log "Started (per-monitor DPI: $script:pmv2, theme: $Theme)"
$script:rebuild = $null; $script:oldForm = $null; $script:restoreTabs = $null; $script:restoreActive = 0
if ($script:pmv2) { $pt0 = Get-StartPoint; $script:dpiScale = [Shell]::DpiAtPoint($pt0.X, $pt0.Y) / 96.0; [UI]::S = $script:dpiScale }
while ($true) {
    if ($script:rebuild) { $rb0 = $script:rebuild; $script:rebuild = $null; Prepare-Rebuild $rb0 }
    . $script:BuildUI
    $script:uiCtx = New-Object System.Windows.Forms.ApplicationContext
    if ($script:oldForm) { try { $script:oldForm.Dispose() } catch {}; $script:oldForm = $null }
    try { [void][System.Windows.Forms.Application]::Run($script:uiCtx) } catch { Write-Log ("FATAL: " + $_.Exception.ToString()); Show-Err $_.Exception.Message 'File Explorer - fatal error'; break }
    if (-not $script:rebuild) { break }
}
Flush-Errors
foreach ($k3 in @($script:errSeen.Keys)) { if ($script:errSeen[$k3] -gt 1) { Write-Log ("(repeated $($script:errSeen[$k3]) times) " + $k3) } }
Write-Log 'Closed'
