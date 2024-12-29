# Load the required assemblies for WPF
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -AssemblyName System.Windows.Forms

# Define the XAML structure
$xaml = @"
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

# Parse the XAML and load the window
try {
    $xamlString = [xml]$xaml
    $reader = New-Object System.Xml.XmlNodeReader $xamlString
    $window = [Windows.Markup.XamlReader]::Load($reader)
} catch {
    Write-Host "Error: Unable to load the GUI. Check XAML syntax or PowerShell version." -ForegroundColor Red
    exit
}

# Define button actions
$btnCreateBackup = $window.FindName("btnCreateBackup")
$btnRestoreBackup = $window.FindName("btnRestoreBackup")
$btnScheduleBackup = $window.FindName("btnScheduleBackup")
$btnViewLogs = $window.FindName("btnViewLogs")
$btnExit = $window.FindName("btnExit")

# Exit if buttons are not found
if (-not $btnCreateBackup -or -not $btnRestoreBackup -or -not $btnScheduleBackup -or -not $btnViewLogs -or -not $btnExit) {
    Write-Host "Error: Could not find one or more buttons in the GUI." -ForegroundColor Red
    exit
}

# Attach event handlers
$btnCreateBackup.Add_Click({
    [System.Windows.MessageBox]::Show("Create Backup functionality")
})

$btnRestoreBackup.Add_Click({
    [System.Windows.MessageBox]::Show("Restore Backup functionality")
})

$btnScheduleBackup.Add_Click({
    [System.Windows.MessageBox]::Show("Schedule Backup functionality")
})

$btnViewLogs.Add_Click({
    [System.Windows.MessageBox]::Show("View Logs functionality")
})

$btnExit.Add_Click({
    $window.Close()
})

# Show the window
$window.ShowDialog()
schemas.microsoft.com
