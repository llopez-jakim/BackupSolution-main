# Function Definitions
function Show-Menu {
    Clear-Host
    Write-Host "=== Advanced Backup Solution ===" -ForegroundColor Cyan
    Write-Host "1. Perform a Backup"
    Write-Host "2. Restore Data"
    Write-Host "3. Schedule a Backup"
    Write-Host "4. View Backup Logs"
    Write-Host "5. Settings (Compression & Encryption)"
    Write-Host "6. Exit"
}

function Start-Backup {
    Clear-Host
    Write-Host "===          Perform Backup         ===" -ForegroundColor Cyan
    Write-Host "=== Select what you want to back up ===" 
    Write-Host "1. Disk Backup"
    Write-Host "2. File Backup"
    Write-Host "3. OS Backup"
    Write-Host "4. Back to Main Menu"
    $choice = Read-Host "Enter your choice"
    switch ($choice) {
        "1" { Write-Host "Starting Disk Backup..."; PerformDiskBackup "Disk" }
        "2" { Write-Host "Starting File Backup..."; PerformFileBackup "File" }
        "3" { Write-Host "Starting OS Backup..."; PerformOSBackup "OS" }
        "4" { Show-Menu; Main }
        default { Write-Host "Invalid choice!"; Start-Backup }
    }
}

function PerformDiskBackup {
    
}

# Function to perform a customizable file backup
function PerformFileBackup {
    param (
        [string]$BackupType = "Full",  # Default to "Full" backup type
        [string]$SourcePath,           # Source directory path
        [string]$BackupPath            # Destination backup path
    )

    # Validate the input paths
    if (-not $SourcePath -or -not $BackupPath) {
        Write-Host "Both source and backup paths must be specified." -ForegroundColor Red
        return
    }

    # Create the backup directory if it doesn't exist
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
        New-Item -ItemType Directory -Path $BackupPath -Force
    }

    # Create a backup file for storing the backup date
    $BackupFile = Join-Path -Path $BackupPath -ChildPath "Backup_$($BackupType)_$(Get-Date -Format 'yyyyMMdd').txt"
    Set-Content -Path $BackupFile -Value "Backup created on: $(Get-Date)"

    # Perform the backup based on type
    if ($BackupType -eq "Full") {
        # Full backup: Copy all files from source to backup
        $FilesToBackup = Get-ChildItem -Path $SourcePath -Recurse
        foreach ($File in $FilesToBackup) {
            $Destination = Join-Path -Path $BackupPath -ChildPath $File.Name

            # Skip copying if the source and destination are the same
            if ($File.FullName -eq $Destination) {
                Write-Host "Skipping $($File.Name), as it is the same in the backup location." -ForegroundColor Green
                continue
            }

            # Perform the backup (copy the file)
            try {
                Copy-Item -Path $File.FullName -Destination $Destination -Force
                Write-Host "Successfully backed up $($File.Name)" -ForegroundColor Green
            }
            catch {
                Write-Host "Failed to back up $($File.Name): $_" -ForegroundColor Red
            }
        }
    } elseif ($BackupType -eq "Incremental" -or $BackupType -eq "Differential") {
        # Retrieve the last backup time from the text file
        $BackupFile = Join-Path -Path $BackupPath -ChildPath "Backup_Full_$(Get-Date -Format 'yyyyMMdd').txt"
        if (Test-Path $BackupFile) {
            $LastBackupTime = Get-Content $BackupFile
        } else {
            Write-Host "No full backup found, performing full backup first."
            PerformFileBackup -BackupType "Full" -SourcePath $SourcePath -BackupPath $BackupPath
            return
        }

        # Get the files to backup (files modified after the last backup)
        $FilesToBackup = Get-ChildItem -Path $SourcePath -Recurse | Where-Object { $_.LastWriteTime -gt $LastBackupTime }

        foreach ($File in $FilesToBackup) {
            $Destination = Join-Path -Path $BackupPath -ChildPath $File.Name
            Copy-Item -Path $File.FullName -Destination $Destination -Force
        }

        # Update the backup date
        Set-Content -Path $BackupFile -Value "Backup updated on: $(Get-Date)"
    }

    Write-Host "$BackupType Backup completed successfully." -ForegroundColor Green
}

# Example usage
$sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
$backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
$backupType = Read-Host "Enter the backup type (Full, Incremental, or Differential)"

# Call the backup function with user inputs
PerformFileBackup -BackupType $backupType -SourcePath $sourcePath -BackupPath $backupPath

function PerformFileBackup {
    param ($type, $SourcePath, $BackupPath) 

    if ($type -eq "Full") {
        # Full backup logic: Create a new .pbd metadata file and copy all files
        $BackupFile = Join-Path -Path $BackupPath -ChildPath "Backup.pbd"
        # Store metadata like the last backup date
        Set-Content -Path $BackupFile -Value (Get-Date).ToString()
        
        # Perform the backup
        $FilesToBackup = Get-ChildItem -Path $SourcePath -Recurse
        foreach ($File in $FilesToBackup) {
            $Destination = Join-Path -Path $BackupPath -ChildPath $File.Name
            Copy-Item -Path $File.FullName -Destination $Destination -Force
        }

        Write-Host "Full Backup completed." -ForegroundColor Green
    } elseif ($type -eq "Incremental" -or $type -eq "Differential") {
        # Incremental or Differential backup logic
        $BackupFile = Join-Path -Path $BackupPath -ChildPath "Backup.pbd"
        
        # Retrieve last backup metadata if it exists
        if (Test-Path $BackupFile) {
            $LastBackupTime = Get-Content $BackupFile
        } else {
            Write-Host "No full backup found, performing full backup first."
            PerformFileBackup "Full" $SourcePath $BackupPath
            return
        }
        
        $FilesToBackup = Get-ChildItem -Path $SourcePath -Recurse |
                         Where-Object { $_.LastWriteTime -gt $LastBackupTime }

        foreach ($File in $FilesToBackup) {
            $Destination = Join-Path -Path $BackupPath -ChildPath $File.Name
            Copy-Item -Path $File.FullName -Destination $Destination -Force
        }

        # Update the .pbd file with the new backup time
        Set-Content -Path $BackupFile -Value (Get-Date).ToString()

        Write-Host "$type Backup completed." -ForegroundColor Green
    }

    Pause
    SelectBackupType $SourcePath $BackupPath
}

function PerformOSBackup {
    
}

function SelectBackupType($SourcePath, $BackupPath) { 
    Clear-Host
    Write-Host "`n=== Choose Your Next Backup Type ===" -ForegroundColor Cyan
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Back to Main Menu"
    $nextChoice = Read-Host "Enter your choice"

    switch ($nextChoice) {
        "1" { 
            Write-Host "Starting Full Backup..."
            PerformFileBackup "Full" $SourcePath $BackupPath
        }
        "2" { 
            Write-Host "`nStarting Incremental Backup..."
            PerformFileBackup "Incremental" $SourcePath $BackupPath
        }
        "3" { 
            Write-Host "`nStarting Differential Backup..."
            PerformFileBackup "Differential" $SourcePath $BackupPath
        }
        "4" { Show-Menu; Main }
        default { Write-Host "Invalid choice! Returning to Main Menu."; Show-Menu; Main }
    }

    Pause
    Show-Menu
}

# Minor Functions Below
function Restore-Data {
    Clear-Host
    Write-Host "=== Restore Data ===" -ForegroundColor Cyan
    Write-Host "1. Restore Entire Dataset"
    Write-Host "2. Restore Specific Files"
    Write-Host "3. Back to Main Menu"
    $choice = Read-Host "Enter your choice"
    switch ($choice) {
        "1" { Write-Host "Restoring Entire Dataset..."; Restore-Full }
        "2" { Write-Host "Restoring Specific Files..."; Restore-SpecificFiles }
        "3" { Show-Menu; Main }
        default { Write-Host "Invalid choice!"; Restore-Data }
    }
}

function Backup-Logs {
    $currentDate = Get-Date
    $backupType = Read-Host "Enter Backup Type (Full/Incremental/Differential)"
    switch ($backupType) {
        "Full" {
            Set-Content -Path "C:\BackupLogs\last_full_backup.txt" -Value $currentDate
        }
        "Incremental" {
            Set-Content -Path "C:\BackupLogs\last_incremental_backup.txt" -Value $currentDate
        }
        "Differential" {
            Set-Content -Path "C:\BackupLogs\last_differential_backup.txt" -Value $currentDate
        }
    }
}

function Settings {
    Clear-Host
    Write-Host "=== Settings ===" -ForegroundColor Cyan
    Write-Host "1. Enable/Disable Compression"
    Write-Host "2. Enable/Disable Encryption"
    Write-Host "3. Back to Main Menu"
    $choice = Read-Host "Enter your choice"
    switch ($choice) {
        "1" { Write-Host "Toggling Compression..."; Start-Compression }
        "2" { Write-Host "Toggling Encryption..."; Start-Encryption }
        "3" { Show-Menu; Main }
        default { Write-Host "Invalid choice!"; Settings }
    }
}

# Main Menu Logic
function Main {
    Show-Menu
    $choice = Read-Host "Enter your choice"
    switch ($choice) {
        "1" { Start-Backup }
        "2" { Restore-Data }
        "3" { Write-Host "Schedule Backup logic goes here." }
        "4" { Backup-Logs }
        "5" { Settings } - Compression, Encryption
        "6" { Write-Host "Exiting..."; Exit }
        default { Write-Host "Invalid choice!"; Main }
    }
}

# Start the Program
Main
