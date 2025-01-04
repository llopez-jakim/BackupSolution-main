# Load the required assembly for WPF
Add-Type -AssemblyName PresentationFramework

# Define the XAML for the WPF GUI
$XAML = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" 
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Advanced Backup Solution" Height="500" Width="600" WindowStartupLocation="CenterScreen">
    <Grid Margin="10">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

        <StackPanel Orientation="Vertical" HorizontalAlignment="Center" Grid.Row="0">
            <TextBlock Text="Advanced Backup Solution" FontSize="20" FontWeight="Bold" Margin="0,10,0,20" HorizontalAlignment="Center"/>
            <Button Name="ScheduleBackupButton" Content="Schedule Backup" Width="200" Height="30" Margin="5"/>
            <Button Name="FileAgingButton" Content="Set File Aging" Width="200" Height="30" Margin="5"/>
            <Button Name="ExitButton" Content="Exit" Width="200" Height="30" Margin="5"/>
        </StackPanel>

        <!-- Date and Time Picker Panel -->
        <StackPanel Name="DateTimePanel" Grid.Row="1" Visibility="Collapsed" Margin="10">
            <TextBlock Text="Schedule Backup / Set File Aging" FontSize="16" FontWeight="Bold" Margin="0,10,0,10"/>
            
            <!-- Date Picker -->
            <StackPanel Orientation="Horizontal" Margin="5">
                <TextBlock Text="Select Date:" Width="100" VerticalAlignment="Center"/>
                <DatePicker Name="DatePickerControl" Width="150"/>
            </StackPanel>

            <!-- Time Picker -->
            <StackPanel Orientation="Horizontal" Margin="5">
                <TextBlock Text="Select Time:" Width="100" VerticalAlignment="Center"/>
                <ComboBox Name="HourPicker" Width="50" Margin="0,0,5,0">
                    <ComboBoxItem Content="00"/>
                    <ComboBoxItem Content="01"/>
                    <ComboBoxItem Content="02"/>
                    <ComboBoxItem Content="03"/>
                    <ComboBoxItem Content="04"/>
                    <ComboBoxItem Content="05"/>
                    <ComboBoxItem Content="06"/>
                    <ComboBoxItem Content="07"/>
                    <ComboBoxItem Content="08"/>
                    <ComboBoxItem Content="09"/>
                    <ComboBoxItem Content="10"/>
                    <ComboBoxItem Content="11"/>
                    <ComboBoxItem Content="12"/>
                    <ComboBoxItem Content="13"/>
                    <ComboBoxItem Content="14"/>
                    <ComboBoxItem Content="15"/>
                    <ComboBoxItem Content="16"/>
                    <ComboBoxItem Content="17"/>
                    <ComboBoxItem Content="18"/>
                    <ComboBoxItem Content="19"/>
                    <ComboBoxItem Content="20"/>
                    <ComboBoxItem Content="21"/>
                    <ComboBoxItem Content="22"/>
                    <ComboBoxItem Content="23"/>
                </ComboBox>
                <TextBlock Text=":" VerticalAlignment="Center"/>
                <ComboBox Name="MinutePicker" Width="50" Margin="5,0,0,0">
                    <ComboBoxItem Content="00"/>
                    <ComboBoxItem Content="15"/>
                    <ComboBoxItem Content="30"/>
                    <ComboBoxItem Content="45"/>
                </ComboBox>
            </StackPanel>

            <!-- Action Buttons -->
            <StackPanel Orientation="Horizontal" Margin="10,20,0,0" HorizontalAlignment="Center">
                <Button Name="SaveScheduleButton" Content="Save Schedule" Width="120" Margin="5"/>
                <Button Name="CancelScheduleButton" Content="Cancel" Width="120" Margin="5"/>
            </StackPanel>
        </StackPanel>
    </Grid>
</Window>
"@

# Load the XAML
[xml]$XAMLReader = $XAML
$Window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $XAMLReader))

# Find controls
$ScheduleBackupButton = $Window.FindName("ScheduleBackupButton")
$FileAgingButton = $Window.FindName("FileAgingButton")
$ExitButton = $Window.FindName("ExitButton")
$DateTimePanel = $Window.FindName("DateTimePanel")
$DatePickerControl = $Window.FindName("DatePickerControl")
$HourPicker = $Window.FindName("HourPicker")
$MinutePicker = $Window.FindName("MinutePicker")
$SaveScheduleButton = $Window.FindName("SaveScheduleButton")
$CancelScheduleButton = $Window.FindName("CancelScheduleButton")

# Event Handlers
$ScheduleBackupButton.Add_Click({
    $DateTimePanel.Visibility = "Visible"
    $DateTimePanel.Tag = "ScheduleBackup"
})

$FileAgingButton.Add_Click({
    $DateTimePanel.Visibility = "Visible"
    $DateTimePanel.Tag = "FileAging"
})

$SaveScheduleButton.Add_Click({
    # Retrieve selected date and time
    $SelectedDate = $DatePickerControl.SelectedDate
    $SelectedHour = $HourPicker.Text
    $SelectedMinute = $MinutePicker.Text

    if (-not $SelectedDate) {
        [System.Windows.MessageBox]::Show("Please select a valid date.", "Error", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Error)
        return
    }

    # Combine date and time
    $ScheduledDateTime = [datetime]"$($SelectedDate) $($SelectedHour):$($SelectedMinute)"

    if ($DateTimePanel.Tag -eq "ScheduleBackup") {
        [System.Windows.MessageBox]::Show("Backup scheduled for: $ScheduledDateTime", "Schedule Confirmation", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information)
        # Add logic to schedule backup task
    } elseif ($DateTimePanel.Tag -eq "FileAging") {
        [System.Windows.MessageBox]::Show("File aging set to: $ScheduledDateTime", "File Aging Confirmation", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information)
        # Add logic for file aging
    }

    $DateTimePanel.Visibility = "Collapsed"
})

$CancelScheduleButton.Add_Click({
    $DateTimePanel.Visibility = "Collapsed"
})

$ExitButton.Add_Click({
    $Window.Close()
})

# Show the GUI
$Window.ShowDialog() | Out-Null
