# File Backup Function
function PerformFileBackup {
    param (
        [string]$BackupType = "Full",  # Default to "Full" backup type
        [string]$SourcePath,           # Source directory path
        [string]$BackupPath            # Destination backup path
    )

    # Validate input paths
    if (-not $SourcePath -or -not $BackupPath) {
        Write-Host "Both source and backup paths must be specified." -ForegroundColor Red
        return
    }

    # Ensure backup directory exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
        New-Item -ItemType Directory -Path $BackupPath -Force
    }

    # Determine the log file path based on the backup type
    $BackupLogFile = Join-Path -Path $BackupPath -ChildPath "$($BackupType)_Backup_Log.json"
    $LastBackupTime = $null

    # Load the last backup time based on the log file
    if (Test-Path $BackupLogFile) {
        $BackupLog = Get-Content $BackupLogFile | ConvertFrom-Json
        $LastBackupTime = [datetime]$BackupLog.LastBackupTime
        Write-Host "Last $BackupType backup was on: $LastBackupTime (Log file: $BackupLogFile)" -ForegroundColor Yellow
    }

    # Determine files and folders to back up
    if ($BackupType -eq "Full") {
        Write-Host "Performing a Full backup..." -ForegroundColor Green
        $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force
    } elseif ($BackupType -eq "Incremental") {
        if ($LastBackupTime) {
            Write-Host "Performing an Incremental backup based on last backup time: $LastBackupTime" -ForegroundColor Green
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force | Where-Object {
                ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime)
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Incremental backup. Skipping backup." -ForegroundColor Cyan
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
            }
        } else {
            Write-Host "No previous Incremental backup log found. Defaulting to Full Backup." -ForegroundColor Yellow
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force
        }
    } elseif ($BackupType -eq "Differential") {
        if ($LastBackupTime) {
            Write-Host "Performing a Differential backup based on last Full backup time: $LastBackupTime" -ForegroundColor Green
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force | Where-Object {
                ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime)
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Differential backup. Skipping backup." -ForegroundColor Cyan
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
            }
        } else {
            Write-Host "No previous Differential backup log found. Defaulting to Full Backup." -ForegroundColor Yellow
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force
        }
    }

    # Perform the backup
    $ItemsBackedUp = @()
    foreach ($Item in $ItemsToBackup) {
        $RelativePath = $Item.FullName.Substring($SourcePath.Length).TrimStart("\")
        $Destination = Join-Path -Path $BackupPath -ChildPath $RelativePath

        if ($Item.PSIsContainer) {
            if (-not (Test-Path $Destination)) {
                New-Item -ItemType Directory -Path $Destination -Force
                Write-Host "Created folder: $RelativePath" -ForegroundColor Cyan
            }
        } else {
            try {
                Copy-Item -Path $Item.FullName -Destination $Destination -Force
                Write-Host "Successfully backed up file: $($Item.Name)" -ForegroundColor Green
                $ItemsBackedUp += $RelativePath
            } catch {
                Write-Host "Failed to back up $($Item.Name): $_" -ForegroundColor Red
            }
        }
    }

    # Update the log file for the current backup type
    $NewBackupLog = @{
        "BackupType"     = $BackupType
        "LastBackupTime" = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        "ItemsBackedUp"  = $ItemsBackedUp
    }

    $NewBackupLog | ConvertTo-Json -Depth 3 | Set-Content -Path $BackupLogFile

    Write-Host "$BackupType Backup completed successfully." -ForegroundColor Green
}

function PerformOSBackup {
    param (
        [string]$BackupPath            # Destination backup path
    )

    # Validate input path
    if (-not $BackupPath) {
        Write-Host "Backup path must be specified." -ForegroundColor Red
        return
    }

    # Ensure backup directory exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
        New-Item -ItemType Directory -Path $BackupPath -Force
    }

    # Log file for OS backup
    $BackupLogFile = Join-Path -Path $BackupPath -ChildPath "OS_Backup_Log.json"
    $LastBackupTime = $null

    # Load the last backup time from log file if available
    if (Test-Path $BackupLogFile) {
        $BackupLog = Get-Content $BackupLogFile | ConvertFrom-Json
        $LastBackupTime = [datetime]$BackupLog.LastBackupTime
        Write-Host "Last OS backup was on: $LastBackupTime (Log file: $BackupLogFile)" -ForegroundColor Yellow
    }

    # Perform the OS backup (typically the entire system drive C:\)
    $SourcePath = "C:\"  # Assuming we're backing up the C:\ drive (can be customized)
    Write-Host "Performing a Full OS backup..." -ForegroundColor Green

    # Create an array to store backed up files and folders
    $ItemsBackedUp = @()

    # Get all items from the system drive
    $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force

    foreach ($Item in $ItemsToBackup) {
        $RelativePath = $Item.FullName.Substring($SourcePath.Length).TrimStart("\")
        $Destination = Join-Path -Path $BackupPath -ChildPath $RelativePath

        if ($Item.PSIsContainer) {
            if (-not (Test-Path $Destination)) {
                New-Item -ItemType Directory -Path $Destination -Force
                Write-Host "Created folder: $RelativePath" -ForegroundColor Cyan
            }
        } else {
            try {
                Copy-Item -Path $Item.FullName -Destination $Destination -Force
                Write-Host "Successfully backed up file: $($Item.Name)" -ForegroundColor Green
                $ItemsBackedUp += $RelativePath
            } catch {
                Write-Host "Failed to back up $($Item.Name): $_" -ForegroundColor Red
            }
        }
    }

    # Update the log file for the OS backup
    $NewBackupLog = @{
        "BackupType"     = "Full OS"
        "LastBackupTime" = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        "ItemsBackedUp"  = $ItemsBackedUp
    }

    $NewBackupLog | ConvertTo-Json -Depth 3 | Set-Content -Path $BackupLogFile

    Write-Host "Full OS Backup completed successfully." -ForegroundColor Green
    Write-Host "Backup Type: Full OS"
    Write-Host "Last Backup Time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    Write-Host "Items Backed Up: $($ItemsBackedUp.Count) files and $(($ItemsBackedUp | Where-Object { $_ -like '*\' }).Count) folders"
}

# Function to display the main menu
function ShowMainMenu {
    Write-Host "----------------------------------------"
    Write-Host "-- Advanced Backup Solution --" -ForegroundColor Cyan
    Write-Host "1. Create Backup"
    Write-Host "2. Restore Backup"
    Write-Host "3. Options"
    Write-Host "4. View Logs"
    Write-Host "5. Exit"
    Write-Host "----------------------------------------"
}

function ShowFileBackupMenu {
    Write-Host "----------------------------------------"
    Write-Host "-- File Backup Menu --" -ForegroundColor Yellow
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Return to Main Menu"
    Write-Host "----------------------------------------"
    return (Read-Host "Enter your choice")
}

function ShowDiskBackupMenu {
    Write-Host "----------------------------------------"
    Write-Host "-- Disk Backup Menu --" -ForegroundColor Yellow
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Return to Main Menu"
    Write-Host "----------------------------------------"
    return (Read-Host "Enter your choice")
}

function ShowOSBackupMenu {
    Write-Host "----------------------------------------"
    Write-Host "-- OS Backup Menu --" -ForegroundColor Yellow
    Write-Host "1. Backup OS"
    Write-Host "2. Return to Main Menu"
    Write-Host "----------------------------------------"
    return (Read-Host "Enter your choice")
}

#----------------------------------------User Management Features (Options/Settings) - JC dec 23 --------------------------------------------------------

# Function to display the main menu
function Show-MainMenu {
    Write-Host "1. Option 1"
    Write-Host "2. Option 2"
    Write-Host "3. Backup Management"
    Write-Host "4. Exit"
}

# Function to handle Backup Management
function Backup-Management {
    Write-Host "Backup Management Menu"
    Write-Host "1. Backup Scheduling"
    Write-Host "2. Compression"
    Write-Host "3. Encryption"
    Write-Host "4. File Age Management"
    Write-Host "5. File Filtering"
    Write-Host "6. Return to Main Menu"

    $choice = Read-Host "Enter your choice"
    switch ($choice) {
        "1" {
            Write-Host "Backup Scheduling"
            $schedule = Read-Host "Enter schedule (daily, weekly)"
            Write-Host "Schedule set to $schedule"
            # Implement Task Automation for Scheduled Backups
        }
        "2" {
            Write-Host "Compression Management"
            $compression = Read-Host "Enable compression? (yes/no)"
            if ($compression -eq "yes") {
                Write-Host "Compression enabled"
                # Implement Compression Logic
            } else {
                Write-Host "Compression disabled"
            }
        }
        "3" {
            Write-Host "Encryption Management"
            $password = Read-Host "Enter password for encryption"
            Write-Host "Encryption enabled with password"
            # Implement Encryption Logic
        }
        "4" {
            Write-Host "File Age Management"
            $fileAge = Read-Host "Enter the age limit for files to delete (in days)"
            Write-Host "Deleting files older than $fileAge days"
            # Implement File Age Deletion Logic
        }
        "5" {
            Write-Host "File Filtering"
            $fileTypes = Read-Host "Enter file types to backup (e.g., .txt, .docx, .pdf)"
            $backupDays = Read-Host "Enter days for backup"
            Write-Host "Filtering files of types $fileTypes modified in the last $backupDays days"
            # Implement File Filtering Logic
        }
        "6" {
            Write-Host "Returning to Main Menu"
        }
        default {
            Write-Host "Invalid choice, please try again."
        }
    }
}

# Main menu logic
do {
    ShowMainMenu
    $choice = Read-Host "Enter your choice"

    switch ($choice) {
        1 {
            # Create Backup logic
            $returnToMainMenu = $false
            do {
                Write-Host "Select Backup Type:"
                Write-Host "1. File Backup"
                Write-Host "2. Disk Backup"
                Write-Host "3. OS Backup"
                Write-Host "4. Return to Main Menu"
                $backupChoice = Read-Host "Enter your choice"

                switch ($backupChoice) {
                    1 {
                        # File Backup Menu
                        do {
                            $subChoice = ShowFileBackupMenu
                            switch ($subChoice) {
                                1 {
                                    $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                                    $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                                    PerformFileBackup -BackupType "Full" -SourcePath $sourcePath -BackupPath $backupPath 
                                }
                                2 {
                                    $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                                    $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                                    PerformFileBackup -BackupType "Incremental" -SourcePath $sourcePath -BackupPath $backupPath 
                                }
                                3 {
                                    $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                                    $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                                    PerformFileBackup -BackupType "Differential" -SourcePath $sourcePath -BackupPath $backupPath
 
                                }
                                4 { $returnToMainMenu = $true }
                                default {
                                    Write-Host "Invalid choice. Returning to File Backup Menu." -ForegroundColor Red
                                }
                            }
                        } while (-not $returnToMainMenu)
                    }
                    2 {
                        # Disk Backup Menu
                        do {
                            $subChoice = ShowDiskBackupMenu
                            switch ($subChoice) {
                                1 { Write-Host "Disk Full Backup process initiated..." }
                                2 { Write-Host "Incremental disk backup process initiated..." }
                                3 { Write-Host "Differential disk backup process initiated..." }
                                4 { $returnToMainMenu = $true }
                                default { Write-Host "Invalid choice. Returning to Disk Backup Menu." -ForegroundColor Red }
                            }
                        } while (-not $returnToMainMenu)
                    }
                    3 {
                        # OS Backup Menu
                        do {
                            $subChoice = ShowOSBackupMenu
                            switch ($subChoice) {
                                1 {
                                    $backupPath = Read-Host "Enter the backup path (e.g., D:\OS_Backups)"
                                    PerformOSBackup -BackupPath $backupPath
                                }
                                2 { $returnToMainMenu = $true }
                                default {
                                    Write-Host "Invalid choice. Returning to OS Backup Menu." -ForegroundColor Red
                                }
                            }
                        } while (-not $returnToMainMenu)
                    }
                    4 { $returnToMainMenu = $true }
                    default { Write-Host "Invalid choice. Returning to Backup Menu." -ForegroundColor Red }
                }
            } while (-not $returnToMainMenu)
        }

        2 {
            # Restore Backup logic
            Write-Host "Restore Backup functionality is not yet implemented." -ForegroundColor Yellow
        }

        3 {
            # Options logic
            while ($true) {
                Show-MainMenu
                $mainChoice = Read-Host "Enter your choice"
                switch ($mainChoice) {
                    "1" {
                        Write-Host "You selected Option 1"
                        # Add functionality for Option 1
                    }
                    "2" {
                        Write-Host "You selected Option 2"
                        # Add functionality for Option 2
                    }
                    "3" {
                        Backup-Management
                    }
                    "4" {
                        Write-Host "Exiting program. Goodbye!"
                        break
                    }
                    default {
                        Write-Host "Invalid choice, please try again."
                    }
                }
            }
        }

        4 {
            # View Logs logic
            Write-Host "View Logs functionality is not yet implemented." -ForegroundColor Yellow
        }

        5 {
            # Exit
            Write-Host "Exiting Advanced Backup Solution. Goodbye!" -ForegroundColor Green
            break
        }

        default {
            Write-Host "Invalid choice. Please select a valid option." -ForegroundColor Red
        }
    }

} while ($choice -ne 5)
