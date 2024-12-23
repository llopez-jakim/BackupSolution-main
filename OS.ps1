# File Backup Function
#minminu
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

# Main Menu
function ShowMainMenu {
    Clear-Host
    Write-Host "----------------------------------------"
    Write-Host "Backup Script Main Menu"
    Write-Host "----------------------------------------"
    Write-Host "1. File Backup"
    Write-Host "2. Disk Backup"
    Write-Host "3. OS Backup"
    Write-Host "4. Exit"
    Write-Host "----------------------------------------"
}

# Function to get user choice with input validation
function GetUserChoice {
    $choice = [int](Read-Host "Select an option (1-4)")
    return $choice
}

# File Backup Menu
function ShowFileBackupMenu {
    Clear-Host
    Write-Host "--[FILE BACKUP SCRIPT MENU]--"
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Back to Main Menu"
    $subChoice = [int](Read-Host "Select an option (1-4)")
    return $subChoice
}

# Disk Backup Menu
function ShowDiskBackupMenu {
    Clear-Host
    Write-Host "--[DISK BACKUP SCRIPT MENU]--"
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Back to Main Menu"
    $subChoice = [int](Read-Host "Select an option (1-4)")
    return $subChoice
}

# OS Backup Menu
function ShowOSBackupMenu {
    Clear-Host
    Write-Host "--[OS BACKUP SCRIPT MENU]--"
    Write-Host "1. Create System Image"
    Write-Host "2. Back to Main Menu"
    $subChoice = [int](Read-Host "Select an option (1-2)")
    return $subChoice
}

# Main menu logic
do {
    ShowMainMenu
    $choice = GetUserChoice

    switch ($choice) {
        1 {
            $returnToMainMenu = $false
            do {
                $subChoice = ShowFileBackupMenu
                switch ($subChoice) {
                    1 {
                        $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                        Write-Host "File Backup Full process initiated..."
                        # Perform the file backup logic here
                    }
                    2 {
                        $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                        Write-Host "File Backup Incremental process initiated..."
                        # Perform the file backup logic here
                    }
                    3 {
                        $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                        Write-Host "File Backup Differential process initiated..."
                        # Perform the file backup logic here
                    }
                    4 { 
                        $returnToMainMenu = $true 
                    }
                    default {
                        Write-Host "Invalid choice. Returning to the main menu." -ForegroundColor Red
                    }
                }

                if ($subChoice -ne 4) {
                    do {
                        $continue = Read-Host "Do you want to perform another file backup? (y/n)"
                        $continue = $continue.ToLower()
                        if ($continue -ne 'y' -and $continue -ne 'n') {
                            Write-Host "Invalid choice. Please enter 'y' or 'n'." -ForegroundColor Red
                        }
                    } while ($continue -ne 'y' -and $continue -ne 'n')

                    if ($continue -eq 'n') { $returnToMainMenu = $true }
                }
            } while (-not $returnToMainMenu)
        }

        2 {
            $returnToMainMenu = $false
            do {
                $subChoice = ShowDiskBackupMenu
                switch ($subChoice) {
                    1 { Write-Host "Disk Full Backup process initiated..." }
                    2 { Write-Host "Incremental disk backup process initiated..." }
                    3 { Write-Host "Differential disk backup process initiated..." }
                    4 { $returnToMainMenu = $true }
                    default { Write-Host "Invalid choice. Returning to the main menu." -ForegroundColor Red }
                }

                if ($subChoice -ne 4) {
                    do {
                        $continue = Read-Host "Do you want to perform another disk backup? (y/n)"
                        $continue = $continue.ToLower()
                        if ($continue -ne 'y' -and $continue -ne 'n') {
                            Write-Host "Invalid choice. Please enter 'y' or 'n'." -ForegroundColor Red
                        }
                    } while ($continue -ne 'y' -and $continue -ne 'n')

                    if ($continue -eq 'n') { $returnToMainMenu = $true }
                }
            } while (-not $returnToMainMenu)
        }

        3 {
            $returnToMainMenu = $false
            do {
                $subChoice = ShowOSBackupMenu
                switch ($subChoice) {
                    1 {
                        $backupPath = Read-Host "Enter the backup path (e.g., D:\OS_Backups)"
                        Write-Host "OS Backup process initiated..."
                        # Perform the OS backup logic here
                    }
                    2 { $returnToMainMenu = $true }
                    default {
                        Write-Host "Invalid choice. Returning to the main menu." -ForegroundColor Red
                    }
                }

                if ($subChoice -ne 2) {
                    do {
                        $continue = Read-Host "Do you want to perform another OS backup? (y/n)"
                        $continue = $continue.ToLower()
                        if ($continue -ne 'y' -and $continue -ne 'n') {
                            Write-Host "Invalid choice. Please enter 'y' or 'n'." -ForegroundColor Red
                        }
                    } while ($continue -ne 'y' -and $continue -ne 'n')

                    if ($continue -eq 'n') { $returnToMainMenu = $true }
                }
            } while (-not $returnToMainMenu)
        }

        4 {
            Write-Host "Exiting backup script. Goodbye!" -ForegroundColor Green
            break
        }

        default {
            Write-Host "Invalid choice. Please select a valid option." -ForegroundColor Red
        }
    }

} while ($choice -ne 4)
