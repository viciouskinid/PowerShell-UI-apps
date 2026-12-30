Explorer Pro - PowerShell File Explorer
========================================

1. Unzip THIS bundle into any folder (keep all files together).
   Do NOT unzip "Explorer-icons.zip" - the app reads it directly.
2. Double-click  Explorer.bat  to start (no console window appears).

Files
-----
Explorer.ps1          the application
Launch.ps1            starts the app and shows a message box if it fails to start
Explorer.vbs          silent launcher (used by Explorer.bat and the shortcut)
Explorer.bat          start the app
Explorer-Debug.bat    start with a visible console - use this if the app will not start
Create Shortcut.bat   puts a "PS Explorer" shortcut with the app icon on your Desktop
Explorer-icons.zip    the Explorer Pro icon set (optional - built-in icons are used without it)

If something goes wrong
-----------------------
Errors are written to  %APPDATA%\PSExplorer\error.log   (in the app: ... menu > Options > Open error log)
Start-up failures are written to  %APPDATA%\PSExplorer\startup.log
Send me those files and I can fix the problem.

Handy keys
----------
Ctrl+Z / Ctrl+Y  undo / redo file operations     Ctrl+T / Ctrl+W  new / close tab
Ctrl+Shift+1..8  view modes (Ctrl+scroll too)    Shift+F10        full Windows right-click menu
Ctrl+L           address bar                     Ctrl+F           search (live, as you type)
F2 rename        Alt+Enter properties            Ctrl+Shift+N     new folder

Options (advanced)
------------------
powershell -STA -File Explorer.ps1 -Theme Dark|Light|Auto   force a theme (or use ... > Options)
Explorer.vbs "C:\Some\Folder"                               open a specific folder

Settings are stored in %APPDATA%\PSExplorer\settings.json (delete it to reset).
Requires Windows 10/11 with Windows PowerShell 5.1 (already installed).
