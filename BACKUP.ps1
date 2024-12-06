# File Backup Function
#UPDATED Dec/06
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

# Full System Backup Function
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

function PerformFileRestoration {
    param (
        [string]$BackupPath,           # Path to the backup directory
        [string]$RestorePath           # Destination directory to restore files to
    )

    # Validate input paths
    if (-not $BackupPath -or -not $RestorePath) {
        Write-Host "Both backup and restore paths must be specified." -ForegroundColor Red
        return
    }

    # Ensure restore directory exists
    if (-not (Test-Path $RestorePath)) {
        Write-Host "Restore path does not exist. Creating directory..." -ForegroundColor Yellow
        New-Item -ItemType Directory -Path $RestorePath -Force
    }

    # Ask the user if they want to restore to the original source path or a different location
    $restoreToOriginal = Read-Host "Do you want to restore files to the original source path? (y/n)"
    if ($restoreToOriginal.ToLower() -eq "y") {
        $RestorePath = $BackupPath  # Set restore path to the original backup source
    }

    # Get the list of backup files (assuming backup files are under BackupPath)
    $BackupFiles = Get-ChildItem -Path $BackupPath -Recurse -Force
    foreach ($File in $BackupFiles) {
        $RelativePath = $File.FullName.Substring($BackupPath.Length).TrimStart("\")
        $Destination = Join-Path -Path $RestorePath -ChildPath $RelativePath

        if ($File.PSIsContainer) {
            # Create directory in the restore path
            if (-not (Test-Path $Destination)) {
                New-Item -ItemType Directory -Path $Destination -Force
                Write-Host "Created folder: $RelativePath" -ForegroundColor Cyan
            }
        } else {
            # Restore the file
            try {
                Copy-Item -Path $File.FullName -Destination $Destination -Force
                Write-Host "Successfully restored file: $($File.Name)" -ForegroundColor Green
            } catch {
                Write-Host "Failed to restore $($File.Name): $_" -ForegroundColor Red
            }
        }
    }

    Write-Host "File restoration completed successfully." -ForegroundColor Green
}

# Disk Restoration Function
function PerformDiskRestoration {
    param (
        [string]$BackupPath            # Path to the disk backup
    )

    # Validate input path
    if (-not $BackupPath) {
        Write-Host "Backup path must be specified." -ForegroundColor Red
        return
    }

    # Assuming the disk backup is a complete disk image (like a .iso or .vhd file)
    Write-Host "Restoring disk from backup..." -ForegroundColor Green
    # This would typically involve tools like disk imaging software for restoration, which cannot be performed directly in PowerShell
    Write-Host "Please use appropriate disk imaging software to restore the disk from $BackupPath." -ForegroundColor Yellow
    Write-Host "Disk restoration completed (requires external tools)." -ForegroundColor Green
}
do {
    # Display the main menu
    Clear-Host
    Write-Host "--Advanced Backup Solution--"
    Write-Host "1. Create Backup"
    Write-Host "2. Restore Backup"
    Write-Host "3. Schedule Backup"
    Write-Host "4. View Logs"
    Write-Host "5. Exit"

    # Get the user's choice
    $choice = [int](Read-Host "Enter your choice (1-5) =>")

    # Process the user's choice
    switch ($choice) {
        1 {
            # Backup Script Menu Logic
            do {
                # Main Menu for backup type selection
                Clear-Host
                Write-Host "----------------------------------------"
                Write-Host "Backup Script Main Menu"
                Write-Host "----------------------------------------"
                Write-Host "1. File Backup"
                Write-Host "2. Disk Backup"
                Write-Host "3. OS Backup"
                Write-Host "4. Back to Main Menu"
                Write-Host "----------------------------------------"

                # Get User choice
                $subChoice = [int](Read-Host "Select an option (1-4)")

                switch ($subChoice) {
                    1 {
                        Clear-Host
                        Write-Host "--[FILE BACKUP SCRIPT MENU]--"
                        Write-Host "1. Full Backup"
                        Write-Host "2. Incremental Backup"
                        Write-Host "3. Differential Backup"
                        Write-Host "4. Back to Main Menu"
                        $fileBackupChoice = [int](Read-Host "Select an option (1-4)")

                        switch ($fileBackupChoice) {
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
                            4 { continue }
                            default {
                                Write-Host "Invalid choice. Returning to the main menu." -ForegroundColor Red
                            }
                        }

                        # Ask if the user wants to perform another file backup1
                        
                        $continue = Read-Host "Do you want to perform another file backup? (y/n)"
                        $continue = $continue.ToLower()
                        if ($continue -ne 'y') { continue }
                    }
                    2 {
                        Clear-Host
                        Write-Host "--[DISK BACKUP SCRIPT MENU]--"
                        Write-Host "1. Full Backup"
                        Write-Host "2. Incremental Backup"
                        Write-Host "3. Differential Backup"
                        Write-Host "4. Back to Main Menu"
                        $diskBackupChoice = [int](Read-Host "Select an option (1-4)")

                        switch ($diskBackupChoice) {
                            1 {
                                Write-Host "Disk Full Backup"
                                # Full Backup
                                $sourceDisk = Read-Host "Enter the source disk (e.g., C:)"
                                $backupDisk = Read-Host "Enter the backup disk (e.g., D:)"
                                Write-Host "Performing Full Backup..."
                                # Command to perform full backup (Example: Using Robocopy for simplicity)
                                robocopy $sourceDisk $backupDisk /MIR
                                Write-Host "Full Backup completed successfully."
                            }
                            2 {
                                Write-Host "Incremental disk backup"
                                # Incremental Backup
                                $sourceDisk = Read-Host "Enter the source disk (e.g., C:)"
                                $backupDisk = Read-Host "Enter the backup disk (e.g., D:)"
                                Write-Host "Performing Incremental Backup..."
                                # Command to perform incremental backup
                                robocopy $sourceDisk $backupDisk /E /XO
                                Write-Host "Incremental Backup completed successfully." -ForegroundColor Green
                            }
                            3 {
                                Write-Host "Differential disk backup"
                                 # Differential Backup
                                 $sourceDisk = Read-Host "Enter the source disk (e.g., C:)"
                                 $backupDisk = Read-Host "Enter the backup disk (e.g., D:)"
                                 Write-Host "Performing Differential Backup..."
                                 # Command to perform differential backup (Example: Using /MAXAGE to simulate differential logic)
                                 robocopy $sourceDisk $backupDisk /E /XO /MAXAGE:1
                                Write-Host "Differential Backup completed successfully."
                            }
                            4 { continue }
                            default {
                                Write-Host "Invalid choice. Returning to the main menu." -ForegroundColor Red
                            }
                        }

                        # Ask if the user wants to perform another disk backup
                        $continue = Read-Host "Do you want to perform another disk backup? (y/n)"
                        $continue = $continue.ToLower()
                        if ($continue -ne 'y') { continue }
                    }
                    3 {
                        Clear-Host
                        Write-Host "--[OS BACKUP SCRIPT MENU]--"
                        Write-Host "1. Full Backup"
                        Write-Host "2. Back to Main Menu"
                        Write-Host "___________________________"
                        $osBackupChoice = [int](Read-Host "Select an option (1-2)")

                        switch ($osBackupChoice) {
                            1 {
                                $backupPath = Read-Host "Enter the backup path (e.g., D:\OS_Backups)"
                                PerformOSBackup -BackupPath $backupPath
                            }
                            2 { continue }
                            default {
                                Write-Host "Invalid choice. Returning to the main menu." -ForegroundColor Red
                            }
                        }

                        # Ask if the user wants to perform another OS backup
                        $continue = Read-Host "Do you want to perform another OS backup? (y/n)"
                        $continue = $continue.ToLower()
                        if ($continue -ne 'y') { continue }
                    }
                    4 {
                        Write-Host "Returning to the main menu..."
                        break
                    }
                    default {
                        Write-Host "Invalid choice. Please select a valid option." -ForegroundColor Red
                    }
                }

            } while ($continue -eq "y")
        }

        2 {
            # Restoration Script Menu
            do {
                Clear-Host
                Write-Host "----------------------------------------"
                Write-Host "Restore Backup Menu"
                Write-Host "----------------------------------------"
                Write-Host "1. File Restoration"
                Write-Host "2. Disk Restoration"
                Write-Host "3. OS/System Restoration"
                Write-Host "4. Back to Main Menu"
                Write-Host "----------------------------------------"

                # Get User choice for restoration
                $restoreChoice = [int](Read-Host "Select an option (1-4)")

                switch ($restoreChoice) {
                    1 {
                        # File Restoration
                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                        $restorePath = Read-Host "Enter the restore path (e.g., C:\RestoredFiles)"
                        PerformFileRestoration -BackupPath $backupPath -RestorePath $restorePath
                    }
                    2 {
                        # Disk Restoration
                        $backupPath = Read-Host "Enter the disk backup path (e.g., D:\Disk_Backups)"
                        PerformDiskRestoration -BackupPath $backupPath
                    }
                    3 {

                        # OS/System Restoration
                        $backupPath = Read-Host "Enter the OS backup path (e.g., D:\OS_Backups)"
                        PerformOSRestoration -BackupPath $backupPath
                    }
                    4 {
                        Write-Host "Returning to the main menu..."
                        break
                    }
                    default {
                        Write-Host "Invalid choice. Returning to the main menu." -ForegroundColor Red
                    }
                }

            } while ($restoreChoice -ne 4)
        }

        3 {
            Write-Host "Setting up Scheduled Backup..."
            Read-Host "Press Enter to return to the main menu"
        }

        4 {
            Write-Host "Displaying Logs..."
            Read-Host "Press Enter to return to the main menu"
        }

        5 {
            Write-Host "Exiting Program"
        }

        default {
            Write-Host "Invalid choice, please try again."
            Read-Host "Press Enter to return to the main menu"
        }
    }
} while ($choice -ne 5)
