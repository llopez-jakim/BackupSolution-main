# Load the required assemblies for WPF
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Ensure the base path exists
if (-not (Test-Path $basePath)) {
    New-Item -ItemType Directory -Path $basePath -Force
}

# Resolve the path to FILE-DISK.ps1
$fileDiskPath = Join-Path -Path $basePath -ChildPath "FILE-DISK.ps1"

# Debug: Print the resolved path
Write-Host "Resolved path to FILE-DISK.ps1: $fileDiskPath"

# Check if the file exists
if (-not (Test-Path $fileDiskPath)) {
    Write-Host "Error: FILE-DISK.ps1 not found at $fileDiskPath" -ForegroundColor Red
    exit
}

# Import the backup functions from the main script
. $fileDiskPath

# Define the XAML structure for the Create Backup windows
$xamlFileBackup = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Create Backup" Height="300" Width="400" Background="Lavender" ResizeMode="NoResize"
        Icon="C:\Users\User\Documents\os files\OS-PROJECT\BackupSolution-main\LogoIcon.ico">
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

# Parse the XAML and load the Create Backup window
try {
    $xamlStringCreateBackup = [xml]$xamlFileBackup
    $readerCreateBackup = New-Object System.Xml.XmlNodeReader $xamlStringCreateBackup
    $windowCreateBackup = [Windows.Markup.XamlReader]::Load($readerCreateBackup)
} catch {
    Write-Host "Error: Unable to load the Create Backup GUI. Check XAML syntax or PowerShell version." -ForegroundColor Red
    exit
}

# Set the taskbar icon
$iconPath = "C:\Users\User\Documents\os files\OS-PROJECT\BackupSolution-main\LogoIcon.ico"
$icon = [System.Drawing.Icon]::ExtractAssociatedIcon($iconPath)
$windowCreateBackup.Icon = [System.Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon(
    $icon.Handle,
    [System.Windows.Int32Rect]::Empty,
    [System.Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions()
)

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
    $sourcePath.Description = "Select a Source Path (e.g., 'C:\Folder')"
    $backupPath = [System.Windows.Forms.FolderBrowserDialog]::new()
    $backupPath.Description = "Select a Backup Path"
    if ($sourcePath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $backupPath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        PerformFileBackup -BackupType "Full" -SourcePath $sourcePath.SelectedPath -BackupPath $backupPath.SelectedPath
    }
})

$btnIncrementalBackup.Add_Click({
    $sourcePath = [System.Windows.Forms.FolderBrowserDialog]::new()
    $sourcePath.Description = "Select a Source Path (e.g., 'C:\Folder')"
    $backupPath = [System.Windows.Forms.FolderBrowserDialog]::new()
    $backupPath.Description = "Select a Backup Path"
    if ($sourcePath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $backupPath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        PerformFileBackup -BackupType "Incremental" -SourcePath $sourcePath.SelectedPath -BackupPath $backupPath.SelectedPath
    }
})

$btnDifferentialBackup.Add_Click({
    $sourcePath = [System.Windows.Forms.FolderBrowserDialog]::new()
    $sourcePath.Description = "Select a Source Path (e.g., 'C:\Folder')"
    $backupPath = [System.Windows.Forms.FolderBrowserDialog]::new()
    $backupPath.Description = "Select a Backup Path"
    if ($sourcePath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $backupPath.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        PerformFileBackup -BackupType "Differential" -SourcePath $sourcePath.SelectedPath -BackupPath $backupPath.SelectedPath
    }
})

$btnBackCreateBackup.Add_Click({
    $windowCreateBackup.Close()
})

# Show the Create Backup window
$windowCreateBackup.ShowDialog() | Out-Null
