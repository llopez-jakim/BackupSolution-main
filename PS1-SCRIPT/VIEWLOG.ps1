# Load the required assembly for WPF
Add-Type -AssemblyName PresentationFramework

# Define the XAML for the WPF GUI
$XAML = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" 
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="View Backup Logs" Height="500" Width="800" WindowStartupLocation="CenterScreen">
    <Grid Margin="10">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Folder Selection -->
        <StackPanel Orientation="Horizontal" Margin="0,0,0,10">
            <TextBlock Text="Log Folder:" VerticalAlignment="Center" Margin="0,0,5,0"/>
            <TextBox Name="FolderPathTextBox" Width="500" Margin="0,0,5,0"/>
            <Button Name="BrowseButton" Content="Browse" Width="75"/>
            <Button Name="LoadLogsButton" Content="Load Logs" Width="100" Margin="5,0,0,0"/>
        </StackPanel>

        <!-- File List -->
        <ListBox Name="LogFileListBox" Grid.Row="1" Margin="0,0,5,0">
            <ListBox.ItemTemplate>
                <DataTemplate>
                    <TextBlock Text="{Binding}" />
                </DataTemplate>
            </ListBox.ItemTemplate>
        </ListBox>

        <!-- Log Content Viewer -->
        <TextBox Name="LogContentTextBox" Grid.Row="2" AcceptsReturn="True" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" Margin="0,10,0,0" TextWrapping="Wrap" IsReadOnly="True"/>
    </Grid>
</Window>
"@

# Load the XAML
[xml]$XAMLReader = $XAML
$Window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $XAMLReader))

# Find Controls
$FolderPathTextBox = $Window.FindName("FolderPathTextBox")
$BrowseButton = $Window.FindName("BrowseButton")
$LoadLogsButton = $Window.FindName("LoadLogsButton")
$LogFileListBox = $Window.FindName("LogFileListBox")
$LogContentTextBox = $Window.FindName("LogContentTextBox")

# Event Handlers
$BrowseButton.Add_Click({
    $FileDialog = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($FileDialog.ShowDialog() -eq "OK") {
        $FolderPathTextBox.Text = $FileDialog.SelectedPath
    }
})

$LoadLogsButton.Add_Click({
    $FolderPath = $FolderPathTextBox.Text
    if (-not (Test-Path $FolderPath)) {
        [System.Windows.MessageBox]::Show("The specified folder does not exist. Please select a valid folder.", "Error", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Error)
        return
    }

    # Load all JSON files in the folder
    $LogFiles = Get-ChildItem -Path $FolderPath -Filter *.json | Select-Object -ExpandProperty Name
    if ($LogFiles.Count -eq 0) {
        [System.Windows.MessageBox]::Show("No JSON log files found in the specified folder.", "No Logs Found", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information)
        return
    }

    $LogFileListBox.Items.Clear()
    foreach ($LogFile in $LogFiles) {
        $LogFileListBox.Items.Add($LogFile)
    }
})

$LogFileListBox.Add_SelectionChanged({
    $SelectedFile = $LogFileListBox.SelectedItem
    $FolderPath = $FolderPathTextBox.Text

    if ($SelectedFile -and (Test-Path (Join-Path $FolderPath $SelectedFile))) {
        $LogFilePath = Join-Path $FolderPath $SelectedFile
        try {
            $LogContent = Get-Content -Path $LogFilePath -Raw | ConvertFrom-Json | ConvertTo-Json -Depth 10 -Compress
            $LogContentTextBox.Text = $LogContent
        } catch {
            $LogContentTextBox.Text = "Failed to load or parse the log file: $SelectedFile`nError: $_"
        }
    } else {
        $LogContentTextBox.Text = ""
    }
})

# Show the GUI
[void][System.Windows.Forms.Application]::EnableVisualStyles()
$Window.ShowDialog() | Out-Null
