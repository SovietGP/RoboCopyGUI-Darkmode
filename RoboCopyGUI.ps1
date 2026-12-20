Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object System.Windows.Forms.Form
$form.Text = "RoboCopy GUI"
$form.Size = New-Object System.Drawing.Size(640, 480)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false

# --- Source ---
$lblSrc = New-Object System.Windows.Forms.Label
$lblSrc.Text = "Source:"
$lblSrc.Location = New-Object System.Drawing.Point(15, 20)
$lblSrc.AutoSize = $true
$form.Controls.Add($lblSrc)

$txtSrc = New-Object System.Windows.Forms.TextBox
$txtSrc.Location = New-Object System.Drawing.Point(90, 17)
$txtSrc.Size = New-Object System.Drawing.Size(400, 25)
$form.Controls.Add($txtSrc)

$btnSrcFile = New-Object System.Windows.Forms.Button
$btnSrcFile.Text = "File..."
$btnSrcFile.Location = New-Object System.Drawing.Point(500, 15)
$btnSrcFile.Size = New-Object System.Drawing.Size(55, 27)
$form.Controls.Add($btnSrcFile)

$btnSrcFolder = New-Object System.Windows.Forms.Button
$btnSrcFolder.Text = "Folder..."
$btnSrcFolder.Location = New-Object System.Drawing.Point(560, 15)
$btnSrcFolder.Size = New-Object System.Drawing.Size(60, 27)
$form.Controls.Add($btnSrcFolder)

# --- Destination ---
$lblDst = New-Object System.Windows.Forms.Label
$lblDst.Text = "Destination:"
$lblDst.Location = New-Object System.Drawing.Point(15, 60)
$lblDst.AutoSize = $true
$form.Controls.Add($lblDst)

$txtDst = New-Object System.Windows.Forms.TextBox
$txtDst.Location = New-Object System.Drawing.Point(90, 57)
$txtDst.Size = New-Object System.Drawing.Size(400, 25)
$form.Controls.Add($txtDst)

$btnDst = New-Object System.Windows.Forms.Button
$btnDst.Text = "Browse..."
$btnDst.Location = New-Object System.Drawing.Point(500, 55)
$btnDst.Size = New-Object System.Drawing.Size(120, 27)
$form.Controls.Add($btnDst)

# --- Threads ---
$lblThr = New-Object System.Windows.Forms.Label
$lblThr.Text = "Threads (/MT):"
$lblThr.Location = New-Object System.Drawing.Point(15, 102)
$lblThr.AutoSize = $true
$form.Controls.Add($lblThr)

$numThr = New-Object System.Windows.Forms.NumericUpDown
$numThr.Location = New-Object System.Drawing.Point(120, 100)
$numThr.Size = New-Object System.Drawing.Size(70, 25)
$numThr.Minimum = 1
$numThr.Maximum = 128
$numThr.Value = 8
$form.Controls.Add($numThr)

# --- Options ---
$chkSubdirs = New-Object System.Windows.Forms.CheckBox
$chkSubdirs.Text = "Include subfolders (/E)"
$chkSubdirs.Location = New-Object System.Drawing.Point(210, 102)
$chkSubdirs.AutoSize = $true
$chkSubdirs.Checked = $true
$form.Controls.Add($chkSubdirs)

$chkMirror = New-Object System.Windows.Forms.CheckBox
$chkMirror.Text = "Mirror (/MIR, deletes extras in destination)"
$chkMirror.Location = New-Object System.Drawing.Point(15, 130)
$chkMirror.AutoSize = $true
$form.Controls.Add($chkMirror)

$chkMove = New-Object System.Windows.Forms.CheckBox
$chkMove.Text = "Move instead of copy (deletes source after copy)"
$chkMove.Location = New-Object System.Drawing.Point(15, 155)
$chkMove.AutoSize = $true
$form.Controls.Add($chkMove)

# --- Run button ---
$btnRun = New-Object System.Windows.Forms.Button
$btnRun.Text = "Start"
$btnRun.Location = New-Object System.Drawing.Point(15, 185)
$btnRun.Size = New-Object System.Drawing.Size(120, 32)
$form.Controls.Add($btnRun)

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = "Ready"
$lblStatus.Location = New-Object System.Drawing.Point(150, 193)
$lblStatus.AutoSize = $true
$form.Controls.Add($lblStatus)

# --- Log output ---
$log = New-Object System.Windows.Forms.TextBox
$log.Location = New-Object System.Drawing.Point(15, 230)
$log.Size = New-Object System.Drawing.Size(600, 200)
$log.Multiline = $true
$log.ScrollBars = "Vertical"
$log.ReadOnly = $true
$log.Font = New-Object System.Drawing.Font("Consolas", 9)
$form.Controls.Add($log)

# --- Dialogs ---
$btnSrcFile.Add_Click({
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = "Select a file to copy or move"
    if ($dlg.ShowDialog() -eq "OK") { $txtSrc.Text = $dlg.FileName }
})

$btnSrcFolder.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = "Select a folder to copy or move"
    if ($dlg.ShowDialog() -eq "OK") { $txtSrc.Text = $dlg.SelectedPath }
})

$btnDst.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = "Select the destination folder"
    if ($dlg.ShowDialog() -eq "OK") { $txtDst.Text = $dlg.SelectedPath }
})

# --- Run RoboCopy ---
$btnRun.Add_Click({
    $src = $txtSrc.Text.Trim().TrimEnd('\')
    $dst = $txtDst.Text.Trim().TrimEnd('\')

    if (-not $src -or -not (Test-Path -LiteralPath $src)) {
        [System.Windows.Forms.MessageBox]::Show("Please select a valid source.", "Error", "OK", "Error") | Out-Null
        return
    }
    if (-not $dst) {
        [System.Windows.Forms.MessageBox]::Show("Please select a destination.", "Error", "OK", "Error") | Out-Null
        return
    }

    if ($chkMove.Checked) {
        $confirm = [System.Windows.Forms.MessageBox]::Show(
            "Move mode will DELETE the source after copying. Continue?",
            "Confirm move", "YesNo", "Warning")
        if ($confirm -ne "Yes") { return }
    }

    $isFile = Test-Path -LiteralPath $src -PathType Leaf
    $threads = [int]$numThr.Value
    $common = "/MT:$threads /R:1 /W:1 /NP"

    if ($chkMove.Checked) {
        if ($isFile) { $common += " /MOV" }
        else         { $common += " /E /MOVE" }
    }
    elseif ($chkMirror.Checked)  { $common += " /MIR" }
    elseif ($chkSubdirs.Checked) { $common += " /E" }

    if ($isFile) {
        $srcDir   = Split-Path -Path $src -Parent
        $fileName = Split-Path -Path $src -Leaf
        $rcArgs = "`"$srcDir`" `"$dst`" `"$fileName`" $common"
    } else {
        $rcArgs = "`"$src`" `"$dst`" $common"
    }

    $log.Clear()
    $log.AppendText("robocopy $rcArgs`r`n`r`n")
    $btnRun.Enabled = $false
    $lblStatus.Text = "Running with $threads threads..."

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "robocopy.exe"
    $psi.Arguments = $rcArgs
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.CreateNoWindow = $true

    $p = New-Object System.Diagnostics.Process
    $p.StartInfo = $psi
    $p.EnableRaisingEvents = $true

    $p.add_OutputDataReceived({
        param($s, $e)
        if ($e.Data) {
            $form.BeginInvoke([Action]{ $log.AppendText($e.Data + "`r`n") }) | Out-Null
        }
    })

    $p.Start() | Out-Null
    $p.BeginOutputReadLine()

    # Keep the window responsive while robocopy runs
    while (-not $p.HasExited) {
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 100
    }
    $p.WaitForExit()
    Start-Sleep -Milliseconds 300
    [System.Windows.Forms.Application]::DoEvents()

    $code = $p.ExitCode
    if ($code -lt 8) {
        $msg = "Finished successfully (exit code $code)."
    } else {
        $msg = "Finished with errors (exit code $code). Check the log above."
    }
    $log.AppendText("`r`n$msg`r`n")
    $lblStatus.Text = $msg
    $btnRun.Enabled = $true
})
$darkBack  = [System.Drawing.Color]::FromArgb(32, 32, 32)
$darkPanel = [System.Drawing.Color]::FromArgb(51, 51, 55)
$darkInput = [System.Drawing.Color]::FromArgb(45, 45, 48)
$darkText  = [System.Drawing.Color]::FromArgb(230, 230, 230)
$darkBorder = [System.Drawing.Color]::FromArgb(80, 80, 85)

function Set-DarkTheme {
    param($container)
    foreach ($c in $container.Controls) {
        switch ($c.GetType().Name) {
            'Button' {
                $c.FlatStyle = 'Flat'
                $c.BackColor = $darkPanel
                $c.ForeColor = $darkText
                $c.FlatAppearance.BorderColor = $darkBorder
            }
            { $_ -in 'TextBox', 'NumericUpDown' } {
                $c.BackColor = $darkInput
                $c.ForeColor = $darkText
                $c.BorderStyle = 'FixedSingle'
            }
            default {
                $c.ForeColor = $darkText
            }
        }
        if ($c.HasChildren) { Set-DarkTheme $c }
    }
}

Set-DarkTheme $form
$form.BackColor = $darkBack

[void]$form.ShowDialog()
