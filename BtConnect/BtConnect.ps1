Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
try {
    # Add-Type cannot take .winmd references (it tries to load them), so call the C# compiler directly
    $cp = New-Object CodeDom.Compiler.CompilerParameters
    $cp.GenerateInMemory = $true
    foreach ($n in 'System','System.Core','System.Runtime','System.Runtime.InteropServices.WindowsRuntime') {
        [void]$cp.ReferencedAssemblies.Add([Reflection.Assembly]::LoadWithPartialName($n).Location)
    }
    Get-ChildItem "$env:WINDIR\System32\WinMetadata\*.winmd" | ForEach-Object { [void]$cp.ReferencedAssemblies.Add($_.FullName) }
    $res = (New-Object Microsoft.CSharp.CSharpCodeProvider).CompileAssemblyFromSource($cp, [string](Get-Content -Raw "$PSScriptRoot\Engine.cs"))
    if ($res.Errors.HasErrors) { throw (($res.Errors | Select-Object -First 8 | ForEach-Object { "line $($_.Line): $($_.ErrorNumber) $($_.ErrorText)" }) -join "`n") }
    $bt = $res.CompiledAssembly.CreateInstance('Bt')
} catch {
    Write-Host $_
    "$_" | Set-Content "$PSScriptRoot\error.txt"
    [void][Windows.Forms.MessageBox]::Show("Could not start the Bluetooth engine:`n$_`n`nSaved to error.txt", 'Bluetooth Connect')
    return
}
$dir = "$env:APPDATA\BtConnect"; $file = "$dir\names.json"
$names = @{}
if (Test-Path $file) { (Get-Content -Raw $file | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $names[$_.Name] = $_.Value } }

function New-Ctl($type, $props, $parent) {
    $c = New-Object "Windows.Forms.$type" -Property $props
    if ($parent) { [void]$parent.Controls.Add($c) }
    $c
}
$form = New-Ctl Form @{Text='Bluetooth Connect'; Width=1100; Height=720; Font=(New-Object Drawing.Font('Segoe UI', 9))}
$split = New-Ctl SplitContainer @{Dock='Fill'; Orientation='Horizontal'} $form
$list = New-Ctl ListView @{Dock='Fill'; View='Details'; FullRowSelect=$true; MultiSelect=$false; HideSelection=$false} $split.Panel1
foreach ($col in @(('My name',180),('Device name',220),('MAC address',140),('Type',90),('Signal',70),('Paired',60),('Connected',80),('Last seen',80), ('Battery',60))) {
    [void]$list.Columns.Add($col[0], $col[1])
}
$log = New-Ctl TextBox @{Dock='Fill'; Multiline=$true; ReadOnly=$true; ScrollBars='Both'; WordWrap=$false; Font=(New-Object Drawing.Font('Consolas', 9))} $split.Panel2
$bar2 = New-Ctl FlowLayoutPanel @{Dock='Top'; AutoSize=$true} $split.Panel2
$bar1 = New-Ctl FlowLayoutPanel @{Dock='Top'; AutoSize=$true} $form

function Get-Mac { if ($list.SelectedItems.Count) { $list.SelectedItems[0].Name } }
function Add-Button($bar, $text, $action) { (New-Ctl Button @{Text=$text; AutoSize=$true} $bar).Add_Click($action) }

Add-Button $bar1 'Scan' { $list.Items.Clear(); $bt.Scan() }
Add-Button $bar1 'Stop scan' { $bt.Stop() }
$onlyConn = New-Ctl CheckBox @{Text='Connected only'; AutoSize=$true; Padding='0,4,0,0'} $bar1
$onlyConn.Add_CheckedChanged({ $list.Items.Clear() })
New-Ctl Label @{Text='Name:'; AutoSize=$true; Padding='8,7,0,0'} $bar1 | Out-Null
$nameBox = New-Ctl TextBox @{Width=160} $bar1
Add-Button $bar1 'Save name' {
    $m = Get-Mac; if (-not $m) { return }
    $names[$m] = $nameBox.Text.Trim()
    [void](New-Item -ItemType Directory -Force $dir); $names | ConvertTo-Json | Set-Content $file
}
Add-Button $bar1 'Copy MAC' { $m = Get-Mac; if ($m) { [Windows.Forms.Clipboard]::SetText($m) } }
New-Ctl Label @{Text='PIN:'; AutoSize=$true; Padding='8,7,0,0'} $bar1 | Out-Null
$pin = New-Ctl TextBox @{Width=60; Text='0000'} $bar1
Add-Button $bar1 'Pair' { $m = Get-Mac; if ($m) { $bt.Pair($m, $pin.Text, $false) } }
Add-Button $bar1 'Unpair' { $m = Get-Mac; if ($m) { $bt.Pair($m, '', $true) } }
Add-Button $bar1 'Connect BLE' { $m = Get-Mac; if ($m) { $chars.Items.Clear(); $bt.ConnectLe($m) } }
Add-Button $bar1 'Connect serial' { $m = Get-Mac; if ($m) { $chars.Items.Clear(); $bt.ConnectSerial($m) } }
Add-Button $bar1 'Disconnect' { $bt.Disconnect(); $chars.Items.Clear(); $log.AppendText("Disconnected`r`n") }

$guide = New-Ctl CheckBox @{Text='Guided mode'; Checked=$true; AutoSize=$true; Padding='0,4,0,0'} $bar1
$guide.Add_CheckedChanged({ $bt.Guide = $guide.Checked })
Add-Button $bar1 'Details' {
    $m = Get-Mac; if (-not $m) { return }
    $hexMac = $m.Replace(':', '')
    Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match $hexMac } | ForEach-Object {
        $p = Get-PnpDeviceProperty -InstanceId $_.InstanceId -KeyName '{104EA319-6EE2-4701-BD47-8DDBF425BBE5} 2' -ErrorAction SilentlyContinue
        if ($p.Data -ne $null) { $bt.Devices[$m].Battery = "$($p.Data)%"; $log.AppendText("Battery reported by Windows: $($p.Data)%`r`n") }
    }
    $bt.Details($m)
}
Add-Button $bar1 'Advertisement' {
    $script:advMac = Get-Mac; if (-not $script:advMac) { return }
    $w = New-Ctl Form @{Text="Advertisement $script:advMac"; Width=760; Height=480}
    $script:advBox = New-Ctl TextBox @{Dock='Fill'; Multiline=$true; ReadOnly=$true; ScrollBars='Both'; WordWrap=$false; Font=$log.Font} $w
    $w.Show($form)
}
Add-Button $bar1 'Signal graph' {
    $script:graphMac = Get-Mac; if (-not $script:graphMac) { return }
    $w = New-Ctl Form @{Text="Signal $script:graphMac (BLE adverts)"; Width=640; Height=360}
    $script:graph = New-Ctl Panel @{Dock='Fill'; BackColor='White'} $w
    $script:graph.Add_Paint({
        param($sender, $e)
        $g = $e.Graphics; $wd = $sender.ClientSize.Width; $ht = $sender.ClientSize.Height
        foreach ($db in -30,-50,-70,-90) {
            $y = [int]((-20 - $db) / 90 * $ht)
            $g.DrawLine([Drawing.Pens]::LightGray, 0, $y, $wd, $y)
            $g.DrawString("$db dBm", $log.Font, [Drawing.Brushes]::Gray, 2, $y - 14)
        }
        $v = @($bt.Devices[$script:graphMac].History.ToArray())
        if (-not $v.Count) { $g.DrawString('No BLE adverts received yet', $log.Font, [Drawing.Brushes]::Black, 80, 10) }
        for ($i = 1; $i -lt $v.Count; $i++) {
            $g.DrawLine([Drawing.Pens]::Blue, [int](($i - 1) * $wd / 119), [int]((-20 - $v[$i-1]) / 90 * $ht), [int]($i * $wd / 119), [int]((-20 - $v[$i]) / 90 * $ht))
        }
    })
    $w.Show($form)
}

$chars = New-Ctl ComboBox @{Width=430; DropDownStyle='DropDownList'} $bar2
Add-Button $bar2 'Read' { if ($chars.SelectedItem) { $bt.Read($chars.SelectedItem) } }
Add-Button $bar2 'Subscribe on/off' { if ($chars.SelectedItem) { $bt.Subscribe($chars.SelectedItem) } }
$data = New-Ctl TextBox @{Width=220} $bar2
$hex = New-Ctl CheckBox @{Text='Hex'; Checked=$true; AutoSize=$true} $bar2
$noReply = New-Ctl CheckBox @{Text='No response'; AutoSize=$true} $bar2
Add-Button $bar2 'Send' {
    try {
        if ($hex.Checked) {
            $h = $data.Text -replace '0x|[\s,:-]', ''
            if ($h -notmatch '^([0-9a-fA-F]{2})+$') { throw 'Enter whole hex bytes, e.g. A5 01 FF' }
            [byte[]]$bytes = [regex]::Matches($h, '..') | ForEach-Object { [Convert]::ToByte($_.Value, 16) }
        } else { [byte[]]$bytes = [Text.Encoding]::UTF8.GetBytes($data.Text) }
        $bt.Send($chars.SelectedItem, $bytes, $noReply.Checked)
    } catch { $log.AppendText("$_`r`n") }
}
$list.Add_SelectedIndexChanged({ $m = Get-Mac; if ($m) { $nameBox.Text = $names[$m] } })

$timer = New-Object Windows.Forms.Timer -Property @{Interval=500}
$timer.Add_Tick({
    foreach ($d in @($bt.Devices.Values)) {
        $signal = if ($d.Rssi) { "$($d.Rssi) dBm" } else { '' }
        $row = @([string]$names[$d.Mac], $d.Name, $d.Mac, $d.Kind, $signal,
                 $(if ($d.Paired) {'Yes'} else {''}), $(if ($d.Connected) {'Yes'} else {''}), $d.Seen.ToString('HH:mm:ss'), $d.Battery)
        $item = $list.Items[$d.Mac]
        if ($onlyConn.Checked -and -not $d.Connected) { if ($item) { $item.Remove() }; continue }
        if (-not $item) {
            $item = New-Object Windows.Forms.ListViewItem(,[string[]]$row); $item.Name = $d.Mac
            [void]$list.Items.Add($item)
        } else {
            for ($i = 0; $i -lt $row.Count; $i++) { if ($item.SubItems[$i].Text -ne $row[$i]) { $item.SubItems[$i].Text = $row[$i] } }
        }
        $item = $list.Items[$d.Mac]
        if ($d.Connected -and $item.BackColor -ne [Drawing.Color]::PaleGreen) {
            $selected = $item.Selected
            $item.Remove(); [void]$list.Items.Insert(0, $item)
            $item.BackColor = [Drawing.Color]::PaleGreen; $item.Selected = $selected
        } elseif (-not $d.Connected -and $item.BackColor -eq [Drawing.Color]::PaleGreen) {
            $item.BackColor = $list.BackColor
        }
    }
    if ($script:advBox -and -not $script:advBox.IsDisposed) {
        $a = $bt.Devices[$script:advMac]
        $text = if ($a.Advert -or $a.Reply) { "$($a.Advert)`r`n$($a.Reply)" } else { 'No BLE advert received from this device. Classic-only and already-connected devices often send none.' }
        if ($script:advBox.Text -ne $text) { $script:advBox.Text = $text }
    }
    if ($script:graph -and -not $script:graph.IsDisposed) { $script:graph.Invalidate() }
    $line = $null; while ($bt.Log.TryDequeue([ref]$line)) { $log.AppendText("$line`r`n") }
    $ch = $null; while ($bt.Found.TryDequeue([ref]$ch)) { [void]$chars.Items.Add($ch) }
})
$form.Add_Shown({ $split.SplitterDistance = 330; $timer.Start(); try { $bt.Scan() } catch { $log.AppendText("Scan failed: $_`r`n") } })
$form.Add_FormClosing({ $timer.Stop(); $bt.Stop(); $bt.Disconnect() })
[void]$form.ShowDialog()
