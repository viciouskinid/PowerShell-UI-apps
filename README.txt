Explorer Pro - PowerShell File Explorer
========================================

1. Unzip THIS bundle into any folder (keep all files together).
   Do NOT unzip "Explorer-icons.zip" - the app reads it directly.
2. Double-click  Explorer.bat  to start (no console window appears).

Files
-----
Explorer.ps1          the application
Explorer.vbs          silent launcher (used by Explorer.bat and the shortcut)
Explorer.bat          start the app
Explorer-Debug.bat    start with a visible console - use this if the app will not start
Create Shortcut.bat   puts a "PS Explorer" shortcut with the app icon on your Desktop
Explorer-icons.zip    the Explorer Pro icon set (optional - the app falls back to built-in icons without it)

Options (advanced)
------------------
powershell -STA -File Explorer.ps1 -Theme Dark|Light|Auto   force a theme
Explorer.vbs "C:\Some\Folder"                               open a specific folder

Settings are stored in %APPDATA%\PSExplorer\settings.json (delete it to reset).
Requires Windows 10/11 with Windows PowerShell 5.1 (already installed).
