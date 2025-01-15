# Load the required assemblies for WPF
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -AssemblyName System.Windows.Forms

# Import the backup functions from the main script
. "C:\POWERSHELL\BackupSolution-main\BACKUP.ps1"

# Define the XAML structure for the main window
$xamlMain = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Backup Solution" Height="400" Width="600" Background="Lavender" ResizeMode="CanResize">
    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <TextBlock Text="Advanced Backup Solution" FontSize="24" FontWeight="Bold" Foreground="Purple" HorizontalAlignment="Center" Margin="10"/>

        <!-- Main Content -->
        <StackPanel Grid.Row="1" HorizontalAlignment="Center" VerticalAlignment="Center" Margin="10">
            <Button Name="btnCreateBackup" Content="Create Backup" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnRestoreBackup" Content="Restore Backup" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnScheduleBackup" Content="Schedule Backup" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnViewLogs" Content="View Logs" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnExit" Content="Exit" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
        </StackPanel>
    </Grid>
</Window>
"@

# Define the XAML structure for the Create Backup window
$xamlCreateBackup = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Create Backup" Height="300" Width="400" Background="Lavender" ResizeMode="CanResize">
    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <TextBlock Text="Create Backup" FontSize="24" FontWeight="Bold" Foreground="Purple" HorizontalAlignment="Center" Margin="10"/>

        <!-- Main Content -->
        <StackPanel Grid.Row="1" HorizontalAlignment="Center" VerticalAlignment="Center" Margin="10">
            <Button Name="btnFullBackup" Content="Full Backup" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnIncrementalBackup" Content="Incremental Backup" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnDifferentialBackup" Content="Differential Backup" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnBack" Content="Back" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
        </StackPanel>
    </Grid>
</Window>
"@

# Define the XAML structure for the Restore Backup window
$xamlRestoreBackup = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Restore Backup" Height="300" Width="400" Background="Lavender" ResizeMode="CanResize">
    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <TextBlock Text="Restore Backup" FontSize="24" FontWeight="Bold" Foreground="Purple" HorizontalAlignment="Center" Margin="10"/>

        <!-- Main Content -->
        <StackPanel Grid.Row="1" HorizontalAlignment="Center" VerticalAlignment="Center" Margin="10">
            <Button Name="btnSelectBackupLog" Content="Select Backup Log" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnSelectRestorePath" Content="Select Restore Path" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnStartRestore" Content="Start Restore" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
            <Button Name="btnBack" Content="Back" Width="200" Height="40" Background="Thistle" FontSize="16" Margin="5"/>
        </StackPanel>
    </Grid>
</Window>
"@

# Parse the XAML and load the main window
try {
    $xamlStringMain = [xml]$xamlMain
    $readerMain = New-Object System.Xml.XmlNodeReader $xamlStringMain
    $windowMain = [Windows.Markup.XamlReader]::Load($readerMain)
} catch {
    Write-Host "Error: Unable to load the main GUI. Check XAML syntax or PowerShell version." -ForegroundColor Red
    exit
}

# Parse the XAML and load the Create Backup window
try {
    $xamlStringCreateBackup = [xml]$xamlCreateBackup
    $readerCreateBackup = New-Object System.Xml.XmlNodeReader $xamlStringCreateBackup
    $windowCreateBackup = [Windows.Markup.XamlReader]::Load($readerCreateBackup)
} catch {
    Write-Host "Error: Unable to load the Create Backup GUI. Check XAML syntax or PowerShell version." -ForegroundColor Red
    exit
}

# Parse the XAML and load the Restore Backup window
try {
    $xamlStringRestoreBackup = [xml]$xamlRestoreBackup
    $readerRestoreBackup = New-Object System.Xml.XmlNodeReader $xamlStringRestoreBackup
    $windowRestoreBackup = [Windows.Markup.XamlReader]::Load($readerRestoreBackup)
} catch {
    Write-Host "Error: Unable to load the Restore Backup GUI. Check XAML syntax or PowerShell version." -ForegroundColor Red
    exit
}

# Define button actions for the main window
$btnCreateBackup = $windowMain.FindName("btnCreateBackup")
$btnRestoreBackup = $windowMain.FindName("btnRestoreBackup")
$btnScheduleBackup = $windowMain.FindName("btnScheduleBackup")
$btnViewLogs = $windowMain.FindName("btnViewLogs")
$btnExit = $windowMain.FindName("btnExit")

# Exit if buttons are not found
if (-not $btnCreateBackup -or -not $btnRestoreBackup -or -not $btnScheduleBackup -or -not $btnViewLogs -or -not $btnExit) {
    Write-Host "Error: Could not find one or more buttons in the main GUI." -ForegroundColor Red
    exit
}

# Attach event handlers for the main window
$btnCreateBackup.Add_Click({
    $windowCreateBackup.ShowDialog() | Out-Null
})

$btnRestoreBackup.Add_Click({
    $windowRestoreBackup.ShowDialog() | Out-Null
})

$btnScheduleBackup.Add_Click({
    [System.Windows.MessageBox]::Show("Schedule Backup functionality")
})

$btnViewLogs.Add_Click({
    ViewLogs
})

$btnExit.Add_Click({
    $windowMain.Close()
})

# Define button actions for the Create Backup window
$btnFullBackup = $windowCreateBackup.FindName("btnFullBackup")
$btnIncrementalBackup = $windowCreateBackup.FindName("btnIncrementalBackup")
$btnDifferentialBackup = $windowCreateBackup.FindName("btnDifferentialBackup")
$btnBackCreateBackup = $windowCreateBackup.FindName("btnBack")

# Exit if buttons are not found
if (-not $btnFullBackup -or -not $btnIncrementalBackup -or -not $btnDifferentialBackup -or -not $btnBackCreateBackup) {
    Write-Host "Error: Could not find one or more buttons in the Create Backup GUI." -ForegroundColor Red
    exit
}

# Attach event handlers for the Create Backup window
$btnFullBackup.Add_Click({
    $sourcePath = [System.Windows.Forms.FolderBrowserDialog]::new()
    $backupPath = [System.Windows.Forms.FolderBrowserDialog]::new()
    if ($sourcePath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $backupPath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        PerformFileBackup -BackupType "Full" -SourcePath $sourcePath.SelectedPath -BackupPath $backupPath.SelectedPath
    }
})

$btnIncrementalBackup.Add_Click({
    $sourcePath = [System.Windows.Forms.FolderBrowserDialog]::new()
    $backupPath = [System.Windows.Forms.FolderBrowserDialog]::new()
    if ($sourcePath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $backupPath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        PerformFileBackup -BackupType "Incremental" -SourcePath $sourcePath.SelectedPath -BackupPath $backupPath.SelectedPath
    }
})

$btnDifferentialBackup.Add_Click({
    $sourcePath = [System.Windows.Forms.FolderBrowserDialog]::new()
    $backupPath = [System.Windows.Forms.FolderBrowserDialog]::new()
    if ($sourcePath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $backupPath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        PerformFileBackup -BackupType "Differential" -SourcePath $sourcePath.SelectedPath -BackupPath $backupPath.SelectedPath
    }
})

$btnBackCreateBackup.Add_Click({
    $windowCreateBackup.Close()
})

# Define button actions for the Restore Backup window
$btnSelectBackupLog = $windowRestoreBackup.FindName("btnSelectBackupLog")
$btnSelectRestorePath = $windowRestoreBackup.FindName("btnSelectRestorePath")
$btnStartRestore = $windowRestoreBackup.FindName("btnStartRestore")
$btnBackRestoreBackup = $windowRestoreBackup.FindName("btnBack")

# Exit if buttons are not found
if (-not $btnSelectBackupLog -or -not $btnSelectRestorePath -or -not $btnStartRestore -or -not $btnBackRestoreBackup) {
    Write-Host "Error: Could not find one or more buttons in the Restore Backup GUI." -ForegroundColor Red
    exit
}

# Attach event handlers for the Restore Backup window
$btnSelectBackupLog.Add_Click({
    $backupLogFile = [System.Windows.Forms.OpenFileDialog]::new()
    if ($backupLogFile.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $global:SelectedBackupLogFile = $backupLogFile.FileName
    }
})

$btnSelectRestorePath.Add_Click({
    $restorePath = [System.Windows.Forms.FolderBrowserDialog]::new()
    if ($restorePath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $global:SelectedRestorePath = $restorePath.SelectedPath
    }
})

$btnStartRestore.Add_Click({
    if ($global:SelectedBackupLogFile -and $global:SelectedRestorePath) {
        RestoreBackup -BackupLogFile $global:SelectedBackupLogFile -RestorePath $global:SelectedRestorePath
    } else {
        [System.Windows.MessageBox]::Show("Please select both a backup log file and a restore path.")
    }
})

$btnBackRestoreBackup.Add_Click({
    $windowRestoreBackup.Close()
})

# Show the main window
$windowMain.ShowDialog() | Out-Null
