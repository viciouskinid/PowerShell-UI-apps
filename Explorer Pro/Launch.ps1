param([string]$Start)
# Starts Explorer.ps1 and, if it fails before the window appears, shows the reason and saves it to a log.
$dir = Split-Path $PSCommandPath -Parent
$log = Join-Path $env:APPDATA 'PSExplorer\startup.log'
try {
    if ($Start) { & (Join-Path $dir 'Explorer.ps1') -Child -Start $Start } else { & (Join-Path $dir 'Explorer.ps1') -Child }
} catch {
    try {
        New-Item -ItemType Directory -Force -Path (Split-Path $log -Parent) | Out-Null
        Add-Content -LiteralPath $log -Value ("[{0}] {1}`r`n{2}`r`n" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $_.Exception.Message, $_.ScriptStackTrace)
    } catch {}
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [void][System.Windows.Forms.MessageBox]::Show("Explorer Pro could not start:`r`n`r`n$($_.Exception.Message)`r`n`r`nDetails were saved to:`r`n$log", 'Explorer Pro', 'OK', 'Error')
    } catch {}
}
