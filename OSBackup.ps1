Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Select-FolderDialog {
    $folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
    $folderBrowser.Description = "Select the backup path"
    $folderBrowser.ShowNewFolderButton = $true

    if ($folderBrowser.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        return $folderBrowser.SelectedPath
    } else {
        Write-Host "No folder selected. Exiting script." -ForegroundColor Red
        exit
    }
}

function CreateSystemImage {
    param (
        [string]$BackupPath,         # Destination backup path (can include a folder)
        [string]$IncludeDrives = "C:",  # Drives to include in the backup
        [bool]$AllCritical = $true  # Include all critical volumes
    )

    # Validate the backup path
    if (-not $BackupPath -match '^[A-Z]:\\') {
        Write-Host "Invalid backup path. Specify a valid drive and folder (e.g., 'D:\Backups')." -ForegroundColor Red
        return
    }

    # Extract the drive letter from the backup path
    $DriveLetter = $BackupPath.Split(':')[0] + ":"

    # Ensure the backup drive exists
    if (-not (Test-Path $DriveLetter)) {
        Write-Host "The drive specified in the backup path ($DriveLetter) does not exist. Ensure the drive is connected and formatted properly." -ForegroundColor Red
        return
    }

    # Ensure the folder exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup folder does not exist. Creating folder..." -ForegroundColor Yellow
        try {
            New-Item -ItemType Directory -Path $BackupPath -Force
            Write-Host "Backup folder created at: $BackupPath" -ForegroundColor Green
        } catch {
            Write-Host "Failed to create backup folder: $_" -ForegroundColor Red
            return
        }
    }

    # Construct the wbadmin command
    $wbadminCommand = "wbadmin start backup -backupTarget:`"$BackupPath`" -include:`"$IncludeDrives`""
    if ($AllCritical) {
        $wbadminCommand += " -allCritical"
    }
    $wbadminCommand += " -quiet"

    # Execute the wbadmin command
    Write-Host "Starting system image backup using wbadmin..." -ForegroundColor Green
    try {
        Invoke-Expression $wbadminCommand
        Write-Host "System image backup completed successfully." -ForegroundColor Green
        [System.Windows.Forms.MessageBox]::Show("System image backup completed successfully.", "Backup Status", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    } catch {
        Write-Host "An error occurred during the backup process: $_" -ForegroundColor Red
        [System.Windows.Forms.MessageBox]::Show("An error occurred during the backup process: $_", "Backup Status", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

# Main script execution
$backupPath = Select-FolderDialog
CreateSystemImage -BackupPath $backupPath
