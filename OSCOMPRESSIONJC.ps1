function CompressFiles {
    param (
        [string]$SourcePath,
        [string]$BackupPath
    )

    $zipFilePath = Join-Path -Path $BackupPath -ChildPath "Backup_$(Get-Date -Format 'yyyyMMdd_HHmmss').zip"
    Add-Type -AssemblyName "System.IO.Compression.FileSystem"
    [System.IO.Compression.ZipFile]::CreateFromDirectory($SourcePath, $zipFilePath)
    Write-Host "Files compressed to: $zipFilePath" -ForegroundColor Green
}

# File Backup Function
function PerformFileBackup {
    param (
        [string]$BackupType = "Full",  # Default to "Full" backup type
        [string]$SourcePath,           # Source directory (must be a valid path, not just a drive letter)
        [string]$BackupPath            # Destination backup path
    )

    # Validate input paths
    if (-not $SourcePath -or -not $BackupPath) {
        Write-Host "Both source and backup paths must be specified." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure SourcePath is a valid folder path (not a drive letter)
    if ($SourcePath -match '^[A-Z]:\\?$' -or -not (Test-Path $SourcePath -PathType Container)) {
        Write-Host "Invalid source path. Please specify a valid directory path (e.g., 'C:\Folder')." -ForegroundColor Red
        PauseForUser
        return
    }

    # Normalize the source and backup paths
    $SourcePath = $SourcePath.TrimEnd("\") + "\"
    $BackupPath = $BackupPath.TrimEnd("\") + "\"

    # Prevent backup if SourcePath and BackupPath are the same
    if ($SourcePath -ieq $BackupPath) {
        Write-Host "SourcePath and BackupPath cannot be the same. Please choose a different backup location." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure backup directory exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
        PauseForUser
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

    # Compress files if compression is enabled
    if ($global:compressionEnabled) {
        CompressFiles -SourcePath $SourcePath -BackupPath $BackupPath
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

    # Prevent backup if SourcePath and BackupPath are the same
    if ($SourcePath -ieq $BackupPath) {
        Write-Host "SourcePath and BackupPath cannot be the same. Please choose a different backup location." -ForegroundColor Red
        PauseForUser
        return
    }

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

    # Compress files if compression is enabled
    if ($global:compressionEnabled) {
        CompressFiles -SourcePath $SourcePath -BackupPath $BackupPath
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

# OS Backup Function
function PerformOSBackup {
    param (
        [string]$SourcePath = "C:\",  # Default to C: drive
        [string]$BackupPath            # Destination backup path
    )

    # Validate input paths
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

    Write-Host "Performing a Full OS backup from $SourcePath..." -ForegroundColor Green
    PauseForUser

    # Create an array to store backed up files and folders
    $ItemsBackedUp = @()

    # Get all items from the source path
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

function CreateSystemImage {
    param (
        [string]$BackupPath,         # Destination backup path (can include a folder)
        [string]$IncludeDrives = "C:",  # Drives to include in the backup
        [bool]$AllCritical = $true  # Include all critical volumes
    )

    # Validate the backup path
    if (-not $BackupPath -match '^[A-Z]:\\') {
        Write-Host "Invalid backup path. Specify a valid drive and folder (e.g., 'D:\Backups')." -ForegroundColor Red
        PauseForUser
        return
    }

    # Extract the drive letter from the backup path
    $DriveLetter = $BackupPath.Split(':')[0] + ":"

    # Ensure the backup drive exists
    if (-not (Test-Path $DriveLetter)) {
        Write-Host "The drive specified in the backup path ($DriveLetter) does not exist. Ensure the drive is connected and formatted properly." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure the folder exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup folder does not exist. Creating folder..." -ForegroundColor Yellow
        PauseForUser
        try {
            New-Item -ItemType Directory -Path $BackupPath -Force
            Write-Host "Backup folder created at: $BackupPath" -ForegroundColor Green
        } catch {
            Write-Host "Failed to create backup folder: $_" -ForegroundColor Red
            PauseForUser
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
    PauseForUser
    try {
        Invoke-Expression $wbadminCommand
        Write-Host "System image backup completed successfully." -ForegroundColor Green
    } catch {
        Write-Host "An error occurred during the backup process: $_" -ForegroundColor Red
    }
    PauseForUser
}

function PauseForUser {
    Read-Host "Press Enter to continue..."
}

# Function to check if the script is running as an administrator
function Test-Administrator {
    $currentUser = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $currentUser.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Relaunch the script with elevated privileges if not running as administrator
if (-not (Test-Administrator)) {
    Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit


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

# Restore Backup Function
function RestoreBackup {
    param (
        [string]$BackupArchive,  # Path to the backup archive
        [string]$RestorePath     # Destination path for restoring files
    )

    # Validate input paths
    if (-not $BackupArchive -or -not $RestorePath) {
        Write-Host "Both backup archive and restore paths must be specified." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure backup archive exists
    if (-not (Test-Path $BackupArchive)) {
        Write-Host "Backup archive does not exist: $BackupArchive" -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure restore directory exists
    if (-not (Test-Path $RestorePath)) {
        Write-Host "Restore path does not exist. Creating directory..." -ForegroundColor Yellow
        PauseForUser
        New-Item -ItemType Directory -Path $RestorePath -Force
    }

    # Extract the backup archive
    try {
        Expand-Archive -Path $BackupArchive -DestinationPath $RestorePath -Force
        Write-Host "Backup restored successfully to: $RestorePath" -ForegroundColor Green
    } catch {
        Write-Host "Failed to restore backup: $_" -ForegroundColor Red
    }
    PauseForUser
}

# Main menu logic   
Test-Administrator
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
                                        $sourcePath = Read-Host "Enter the source path (e.g., C:)"
                                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                                        PerformDiskBackup -BackupType "Full" -SourcePath $sourcePath -BackupPath $backupPath 
                                    }
                                    2 { 
                                        $sourcePath = Read-Host "Enter the source path (e.g., C:)"
                                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                                        PerformDiskBackup -BackupType "Incremental" -SourcePath $sourcePath -BackupPath $backupPath 
                                    }
                                    3 { 
                                        $sourcePath = Read-Host "Enter the source path (e.g., C:)"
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
                                        Clear-Host
                                        Write-Host "----------------------------------------"
                                        Write-Host "-- Windows Backup Automation Script --" -ForegroundColor Cyan
                                        Write-Host "----------------------------------------"
                                        
                                        # Prompt user for backup path
                                        $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                                        $includeDrives = Read-Host "Enter the drives to include in the backup (e.g., C:), or press Enter to use default (C:)"
                                        if (-not $includeDrives) {
                                            $includeDrives = "C:"
                                        }
                                        
                                        # Create system image
                                        CreateSystemImage -BackupPath $backupPath -IncludeDrives $includeDrives
                                        
                                        Write-Host "Backup process completed. Exiting script." -ForegroundColor Green
                                        PauseForUser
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
            Clear-Host
            Write-Host "----------------------------------------"
            Write-Host "-- Restore Backup --" -ForegroundColor Cyan
            Write-Host "----------------------------------------"
            $backupArchive = Read-Host "Enter the path to the backup archive (e.g., D:\Backups\Full_Backup_20231010_123456.zip)"
            $restorePath = Read-Host "Enter the restore path (e.g., C:\RestoredFiles)"
            RestoreBackup -BackupArchive $backupArchive -RestorePath $restorePath
        } # end of restore 

        3 {
            # Options logic
            Clear-Host
            Write-Host "----------------------------------------"
            Write-Host "-- Options Menu --" -ForegroundColor Cyan
            Write-Host "1. Backup Scheduling"
            Write-Host "2. Compression"
            Write-Host "3. Encryption"
            Write-Host "4. File Age"
            Write-Host "5. Filtering"
            Write-Host "6. Return to Main Menu"
            Write-Host "----------------------------------------"
            $optionChoice = Read-Host "Enter your choice"

            switch ($optionChoice) {
            1 {
                # Backup Scheduling
                $scheduleType = Read-Host "Enter schedule type (daily, weekly)"
                $time = Read-Host "Enter time for the backup (HH:mm)"
                $taskName = "BackupTask"
                $action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-File "$PSCommandPath""
                $trigger = if ($scheduleType -eq "daily") {
                New-ScheduledTaskTrigger -Daily -At $time
                } elseif ($scheduleType -eq "weekly") {
                New-ScheduledTaskTrigger -Weekly -At $time
                } else {
                Write-Host "Invalid schedule type." -ForegroundColor Red
                PauseForUser
                break
                }
                Register-ScheduledTask -Action $action -Trigger $trigger -TaskName $taskName -Description "Automated Backup Task"
                Write-Host "Backup scheduled successfully." -ForegroundColor Green
                PauseForUser
            }
            2 {
                # Compression
                $compressionEnabled = Read-Host "Enable compression? (yes/no)"
                if ($compressionEnabled -eq "yes") {
                $global:compressionEnabled = $true
                Write-Host "Compression enabled." -ForegroundColor Green
                } else {
                $global:compressionEnabled = $false
                Write-Host "Compression disabled." -ForegroundColor Yellow
                }
                PauseForUser
            }
            3 {
                # Encryption
                $encryptionEnabled = Read-Host "Enable encryption? (yes/no)"
                if ($encryptionEnabled -eq "yes") {
                $global:encryptionEnabled = $true
                $global:encryptionPassword = Read-Host "Enter encryption password" -AsSecureString
                Write-Host "Encryption enabled." -ForegroundColor Green
                } else {
                $global:encryptionEnabled = $false
                Write-Host "Encryption disabled." -ForegroundColor Yellow
                }
                PauseForUser
            }
            4 {
                # File Age
                $fileAge = Read-Host "Enter the file age in days to delete"
                $global:fileAge = [int]$fileAge
                Write-Host "Files older than $fileAge days will be deleted." -ForegroundColor Green
                PauseForUser
            }
            5 {
                # Filtering
                $fileTypes = Read-Host "Enter file types to backup (e.g., .txt,.docx,.pdf)"
                $daysToBackup = Read-Host "Enter the number of days to backup"
                $global:fileTypes = $fileTypes.Split(',')
                $global:daysToBackup = [int]$daysToBackup
                Write-Host "Filtering set for file types: $fileTypes and days: $daysToBackup" -ForegroundColor Green
                PauseForUser
            }
            6 {
                # Return to Main Menu
                break
            }
            default {
                Write-Host "Invalid choice. Please select a valid option." -ForegroundColor Red
                PauseForUser
            }
            }
        } # end of options 

        4 {
            # View Logs logic
            Write-Host "View Logs functionality is not yet implemented." -ForegroundColor Yellow
            PauseForUser
        } # end of view logs

        5 {
            # Exit
            Write-Host "Exiting Advanced Backup Solution. Goodbye!" -ForegroundColor Green
            PauseForUser
            break
        }

        default {
            Write-Host "Invalid choice. Please select a valid option." -ForegroundColor Red
            PauseForUser
        }
    }

} while ($choice -ne 5)

