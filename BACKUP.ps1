# File Backup Function
function PerformFileBackup {
    param (
        [string]$BackupType = "Full",  # Default to "Full" backup type
        [string]$SourcePath,           # Source drive (must be a single drive letter)
        [string]$BackupPath            # Destination backup path
    )

    # Validate input paths
    if (-not $SourcePath -or -not $BackupPath) {
        Write-Host "Both source and backup paths must be specified." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure SourcePath is a single drive letter followed by a colon and nothing else
    if ($SourcePath -notmatch '^[A-Z]:$') {
        Write-Host "Invalid source path. Please specify a single drive letter followed by a colon (e.g., 'C:')." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure backup directory exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
        PauseForUser
        New-Item -ItemType Directory -Path $BackupPath -Force
    }

    # Normalize the source and backup paths
    $SourcePath = $SourcePath.TrimEnd("\") + "\"
    $BackupPath = $BackupPath.TrimEnd("\") + "\"

    # Determine the log file path based on the backup type
    $BackupLogFile = Join-Path -Path $BackupPath -ChildPath "$($BackupType)_Backup_Log.json"
    $LastBackupTime = $null

    # Load the last backup time based on the log file
    if (Test-Path $BackupLogFile) {
        $BackupLog = Get-Content $BackupLogFile | ConvertFrom-Json
        $LastBackupTime = [datetime]$BackupLog.LastBackupTime
        Write-Host "Last $BackupType backup was on: $LastBackupTime (Log file: $BackupLogFile)" -ForegroundColor Yellow
        PauseForUser
    }

    # Determine files and folders to back up
    if ($BackupType -eq "Full") {
        Write-Host "Performing a Full backup..." -ForegroundColor Green
        PauseForUser
        $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force
    } elseif ($BackupType -eq "Incremental") {
        if ($LastBackupTime) {
            Write-Host "Performing an Incremental backup based on last backup time: $LastBackupTime" -ForegroundColor Green
            PauseForUser
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force | Where-Object {
                ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime)
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Incremental backup. Skipping backup." -ForegroundColor Cyan
                PauseForUser
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                PauseForUser
            }
        } else {
            Write-Host "No previous Incremental backup log found. Defaulting to Full Backup." -ForegroundColor Yellow
            PauseForUser
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force
        }
    } elseif ($BackupType -eq "Differential") {
        if ($LastBackupTime) {
            Write-Host "Performing a Differential backup based on last Full backup time: $LastBackupTime" -ForegroundColor Green
            PauseForUser
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force | Where-Object {
                ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime)
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Differential backup. Skipping backup." -ForegroundColor Cyan
                PauseForUser
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                PauseForUser
            }
        } else {
            Write-Host "No previous Differential backup log found. Defaulting to Full Backup." -ForegroundColor Yellow
            PauseForUser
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
                PauseForUser
            }
        } else {
            try {
                Copy-Item -Path $Item.FullName -Destination $Destination -Force
                Write-Host "Successfully backed up file: $($Item.Name)" -ForegroundColor Green
                PauseForUser
                $ItemsBackedUp += $RelativePath
            } catch {
                Write-Host "Failed to back up $($Item.Name): $_" -ForegroundColor Red
                PauseForUser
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
    PauseForUser
}

# Disk Backup Function
function PerformDiskBackup {
    param (
        [string]$BackupType = "Full",  # Default to "Full" backup type
        [string]$SourceDrive,         # Source drive (e.g., "C:")
        [string]$BackupPath           # Destination backup path
    )

    # Validate input paths
    if ([string]::IsNullOrWhiteSpace($SourceDrive) -or [string]::IsNullOrWhiteSpace($BackupPath)) {
        Write-Host "Both source drive and backup path must be specified." -ForegroundColor Red
        PauseForUser
        return
    }

    # Validate SourceDrive format (single drive letter followed by a colon)
    if (-not $SourceDrive -match '^[A-Z]:$') {
        Write-Host "Invalid source drive. Please specify a single drive letter followed by a colon (e.g., 'C:')." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure BackupPath is not empty or null
    if ([string]::IsNullOrWhiteSpace($BackupPath)) {
        Write-Host "Invalid backup path. Please specify a valid path for the backup." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure backup directory exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
        PauseForUser
        New-Item -ItemType Directory -Path $BackupPath -Force
    }

    # Normalize the source and backup paths
    $SourceDrive = $SourceDrive.TrimEnd("\") + "\"
    $BackupPath = $BackupPath.TrimEnd("\") + "\"

    # Determine the log file path based on the backup type
    $BackupLogFile = Join-Path -Path $BackupPath -ChildPath "$($BackupType)_Disk_Backup_Log.json"
    $LastBackupTime = $null

    # Load the last backup time based on the log file
    if (Test-Path $BackupLogFile) {
        $BackupLog = Get-Content $BackupLogFile | ConvertFrom-Json
        $LastBackupTime = [datetime]$BackupLog.LastBackupTime
        Write-Host "Last $BackupType disk backup was on: $LastBackupTime (Log file: $BackupLogFile)" -ForegroundColor Yellow
        PauseForUser
    }

    # Determine files and folders to back up
    if ($BackupType -eq "Full") {
        Write-Host "Performing a Full disk backup..." -ForegroundColor Green
        PauseForUser
        $ItemsToBackup = Get-ChildItem -Path $SourceDrive -Recurse -Force
    } elseif ($BackupType -eq "Incremental") {
        if ($LastBackupTime) {
            Write-Host "Performing an Incremental disk backup based on last backup time: $LastBackupTime" -ForegroundColor Green
            PauseForUser
            $ItemsToBackup = Get-ChildItem -Path $SourceDrive -Recurse -Force | Where-Object {
                ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime)
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Incremental backup. Skipping backup." -ForegroundColor Cyan
                PauseForUser
                return
            }
        } else {
            Write-Host "No previous Incremental backup log found. Defaulting to Full Backup." -ForegroundColor Yellow
            PauseForUser
            $ItemsToBackup = Get-ChildItem -Path $SourceDrive -Recurse -Force
        }
    } elseif ($BackupType -eq "Differential") {
        if ($LastBackupTime) {
            Write-Host "Performing a Differential disk backup based on last Full backup time: $LastBackupTime" -ForegroundColor Green
            PauseForUser
            $ItemsToBackup = Get-ChildItem -Path $SourceDrive -Recurse -Force | Where-Object {
                ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime)
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Differential backup. Skipping backup." -ForegroundColor Cyan
                PauseForUser
                return
            }
        } else {
            Write-Host "No previous Differential backup log found. Defaulting to Full Backup." -ForegroundColor Yellow
            PauseForUser
            $ItemsToBackup = Get-ChildItem -Path $SourceDrive -Recurse -Force
        }
    }

    # Perform the backup
    $ItemsBackedUp = @()
    foreach ($Item in $ItemsToBackup) {
        $RelativePath = $Item.FullName.Substring($SourceDrive.Length).TrimStart("\")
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

    Write-Host "$BackupType Disk Backup completed successfully." -ForegroundColor Green
}

# OS Backup Function
function PerformOSBackup {
    param (
        [string]$BackupPath            # Destination backup path
    )

    # Validate input path
    if (-not $BackupPath) {
        Write-Host "Backup path must be specified." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure backup directory exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
        PauseForUser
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
        PauseForUser
    }

    # Perform the OS backup (typically the entire system drive C:\)
    $SourcePath = "C:\"  # Assuming we're backing up the C:\ drive (can be customized)
    Write-Host "Performing a Full OS backup..." -ForegroundColor Green
    PauseForUser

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
                PauseForUser
            }
        } else {
            try {
                Copy-Item -Path $Item.FullName -Destination $Destination -Force
                Write-Host "Successfully backed up file: $($Item.Name)" -ForegroundColor Green
                PauseForUser
                $ItemsBackedUp += $RelativePath
            } catch {
                Write-Host "Failed to back up $($Item.Name): $_" -ForegroundColor Red
                PauseForUser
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
    PauseForUser
}

function PauseForUser {
    Read-Host "Press Enter to continue..."
}

# Function to display the main menu
function ShowMainMenu {
    Clear-Host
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
    Clear-Host
    Write-Host "----------------------------------------"
    Write-Host "-- File Backup Menu --" -ForegroundColor Yellow
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Return to Backup Type"
    Write-Host "----------------------------------------"
    return (Read-Host "Enter your choice")
}

function ShowDiskBackupMenu {
    Clear-Host
    Write-Host "----------------------------------------"
    Write-Host "-- Disk Backup Menu --" -ForegroundColor Yellow
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Return to Backup Type"
    Write-Host "----------------------------------------"
    return (Read-Host "Enter your choice")
}

function ShowOSBackupMenu {
    Clear-Host
    Write-Host "----------------------------------------"
    Write-Host "-- OS Backup Menu --" -ForegroundColor Yellow
    Write-Host "1. Backup OS"
    Write-Host "2. Return to Backup Type"
    Write-Host "----------------------------------------"
    return (Read-Host "Enter your choice")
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
                $returnToBackupTypeMenu = $false
                do {
                    Clear-Host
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
                                    4 { $returnToBackupTypeMenu = $true }
                                    default {
                                        Write-Host "Invalid input. Please select a valid option." -ForegroundColor Yellow
                                        PauseForUser
                                    }
                                }
                            } while (-not $returnToBackupTypeMenu)
                        }
                        2 {
                            # Disk Backup Menu
                            do {
                                $subChoice = ShowDiskBackupMenu
                                switch ($subChoice) {
                                    1 { 
                                        $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                                        PerformDiskBackup -BackupType "Full" -SourcePath $sourcePath -BackupPath $backupPath 
                                    }
                                    2 { 
                                        $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                                        PerformDiskBackup -BackupType "Incremental" -SourcePath $sourcePath -BackupPath $backupPath 
                                    }
                                    3 { 
                                        $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                                        PerformDiskBackup -BackupType "Differential" -SourcePath $sourcePath -BackupPath $backupPath 
                                    }
                                    4 { $returnToBackupTypeMenu = $true }
                                    default { 
                                        Write-Host "Invalid input. Please select a valid option." -ForegroundColor Yellow
                                        PauseForUser
                                    }
                                }
                            } while (-not $returnToBackupTypeMenu)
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
                                    2 { $returnToBackupTypeMenu = $true }
                                    default {
                                        Write-Host "Invalid input. Please select a valid option." -ForegroundColor Yellow
                                        PauseForUser
                                    }
                                }
                            } while (-not $returnToBackupTypeMenu)
                        }
                        4 { $returnToMainMenu = $true }
                        default { Write-Host "Invalid choice. Please select a valid option." -ForegroundColor Red 
                        PauseForUser
                    }
                    }
                } while (-not $returnToMainMenu)
            } while (-not $returnToMainMenu)
        } # end of create backup 

        2 {
            # Restore logic
            Write-Host "Restore Backup functionality is not yet implemented." -ForegroundColor Yellow
            PauseForUser
        } # end of restore 

        3 {
            # Options logic
            Write-Host "Options functionality is not yet implemented." -ForegroundColor Yellow
            PauseForUser
        } # end of options 

        4 {
            # View Logs logic
            Write-Host "View Logs functionality is not yet implemented." -ForegroundColor Yellow
            PauseForUser
        } # end of view logs

        5 {
            # Exit
            Write-Host "Exiting Advanced Backup Solution. Goodbye!" -ForegroundColor Green
            break
        }

        default {
            Write-Host "Invalid choice. Please select a valid option." -ForegroundColor Red
            PauseForUser
        }
    }

} while ($choice -ne 5)