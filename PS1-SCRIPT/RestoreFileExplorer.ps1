Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName System.Windows.Forms

# Define the base path
$basePath = "C:\Users\User\Documents\os files\OS-PROJECT\BackupSolution-main\PS1-SCRIPT\FILE-DISK.ps1"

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

# Define the XAML for the WPF GUI
$XAML = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" 
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Restore Backup" Height="300" Width="500"
        Icon="C:\Users\User\Documents\os files\OS-PROJECT\BackupSolution-main\LogoIcon.ico">
    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <TextBlock Text="Restore Backup" FontSize="20" FontWeight="Bold" Margin="10" HorizontalAlignment="Center"/>
        <StackPanel Grid.Row="1" Margin="10">
            <TextBlock Text="Backup Log File:"/>
            <StackPanel Orientation="Horizontal">
                <TextBox Name="BackupLogFileTextBox" Width="300"/>
                <Button Name="BrowseButton" Content="Browse" Width="75" Margin="5,0,0,0"/>
            </StackPanel>
        </StackPanel>
        <StackPanel Grid.Row="2" Margin="10">
            <TextBlock Text="Restore Path:"/>
            <StackPanel Orientation="Horizontal">
                <TextBox Name="RestorePathTextBox" Width="300"/>
                <Button Name="BrowseRestorePathButton" Content="Browse" Width="75" Margin="5,0,0,0"/>
            </StackPanel>
        </StackPanel>
        <StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Center" Margin="10">
            <Button Name="RestoreButton" Content="Restore" Width="100" Margin="5"/>
            <Button Name="CancelButton" Content="Cancel" Width="100" Margin="5"/>
        </StackPanel>
    </Grid>
</Window>
"@

# Load the XAML
[xml]$XAMLReader = $XAML
$Window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $XAMLReader))

# Find Controls
$BackupLogFileTextBox = $Window.FindName("BackupLogFileTextBox")
$RestorePathTextBox = $Window.FindName("RestorePathTextBox")
$RestoreButton = $Window.FindName("RestoreButton")
$CancelButton = $Window.FindName("CancelButton")
$BrowseButton = $Window.FindName("BrowseButton")
$BrowseRestorePathButton = $Window.FindName("BrowseRestorePathButton")

# Event Handlers
$BrowseButton.Add_Click({
    $FileDialog = New-Object System.Windows.Forms.OpenFileDialog
    if ($FileDialog -eq $null) {
        Write-Host "Failed to create OpenFileDialog object." -ForegroundColor Red
        return
    }
    $FileDialog.Filter = "JSON Files (*.json)|*.json|All Files (*.*)|*.*"
    if ($FileDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $BackupLogFileTextBox.Text = $FileDialog.FileName
    }
})

$BrowseRestorePathButton.Add_Click({
    $FolderDialog = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($FolderDialog -eq $null) {
        Write-Host "Failed to create FolderBrowserDialog object." -ForegroundColor Red
        return
    }
    if ($FolderDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $RestorePathTextBox.Text = $FolderDialog.SelectedPath
    }
})

$RestoreButton.Add_Click({
    $BackupLogFile = $BackupLogFileTextBox.Text
    $RestorePath = $RestorePathTextBox.Text

    if (-not (Test-Path $BackupLogFile)) {
        [System.Windows.MessageBox]::Show("Backup log file not found.", "Error", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Error) | Out-Null
        return
    }

    if (-not (Test-Path $RestorePath)) {
        [System.Windows.MessageBox]::Show("Restore path not found.", "Error", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Error) | Out-Null
        return
    }

    # Call the RestoreBackup function from FILE-DISK.ps1
    RestoreBackup -BackupLogFile $BackupLogFile -RestorePath $RestorePath

    [System.Windows.MessageBox]::Show("Restore completed successfully.", "Success", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
})

$CancelButton.Add_Click({
    $Window.Close()
})

# Show the Window
$Window.ShowDialog() | Out-Null