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

    # Create a backup folder
    $BackupFolderName = "$BackupType-Backup-$((Get-Date).ToString('yyyyMMdd_HHmmss'))"
    $BackupFolderPath = Join-Path -Path $BackupPath -ChildPath $BackupFolderName
    New-Item -ItemType Directory -Path $BackupFolderPath -Force

    # Hide the backup folder
    Set-ItemProperty -Path $BackupFolderPath -Name Attributes -Value ([System.IO.FileAttributes]::Hidden)

    # Ensure log directory exists
    $logDirectory = "C:\Sync-Secure-Logs"
    if (-not (Test-Path $logDirectory)) {
        New-Item -ItemType Directory -Path $logDirectory -Force
    }

    # Update the log file path to be in the log directory
    $BackupLogFile = Join-Path -Path $logDirectory -ChildPath "$($BackupType)_Backup_Log_$((Get-Date).ToString('yyyyMMdd_HHmmss')).json"
    $LastBackupTime = $null

    # Create restore trigger script and warning file
    CreateRestoreTrigger -BackupFolder $BackupFolderPath -BackupLogFile $BackupLogFile
    AddWarningFile -BackupFolder $BackupFolderPath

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

    # Apply filtering if enabled
    if ($global:filteringEnabled) {
        $ItemsToBackup = $ItemsToBackup | Where-Object { $_.PSIsContainer -or (MatchesFilter -FilePath $_.FullName) }
    }

    # Perform the backup
    $ItemsBackedUp = @()
    foreach ($Item in $ItemsToBackup) {
        $RelativePath = $Item.FullName.Substring($SourcePath.Length).TrimStart("\")
        $Destination = Join-Path -Path $BackupFolderPath -ChildPath $RelativePath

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
        "BackupFolderName" = $BackupFolderName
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

    # Create a backup folder
    $BackupFolderName = "$BackupType-Backup-$((Get-Date).ToString('yyyyMMdd_HHmmss'))"
    $BackupFolderPath = Join-Path -Path $BackupPath -ChildPath $BackupFolderName
    New-Item -ItemType Directory -Path $BackupFolderPath -Force

    # Hide the backup folder
    Set-ItemProperty -Path $BackupFolderPath -Name Attributes -Value ([System.IO.FileAttributes]::Hidden)

    # Ensure log directory exists
    $logDirectory = "C:\Sync-Secure-Logs"
    if (-not (Test-Path $logDirectory)) {
        New-Item -ItemType Directory -Path $logDirectory -Force
    }

    # Update the log file path to be in the log directory
    $BackupLogFile = Join-Path -Path $logDirectory -ChildPath "$($BackupType)_Backup_Log_$((Get-Date).ToString('yyyyMMdd_HHmmss')).json"
    $LastBackupTime = $null

    # Create restore trigger script and warning file
    CreateRestoreTrigger -BackupFolder $BackupFolderPath -BackupLogFile $BackupLogFile
    AddWarningFile -BackupFolder $BackupFolderPath

    # Load the last backup time based on the log file
    if (Test-Path $BackupLogFile) {
        $BackupLog = Get-Content $BackupLogFile | ConvertFrom-Json
        $LastBackupTime = [datetime]$BackupLog.LastBackupTime
        Write-Host "Last $BackupType backup was on: $LastBackupTime (Log file: $BackupLogFile)" -ForegroundColor Yellow
        PauseForUser
    }

    # Determine files and folders to back up
    $ItemsToBackup = @()
    $excludedFolders = @('System Volume Information', '$RECYCLE.BIN')
    if ($BackupType -eq "Full") {
        Write-Host "Performing a Full backup..." -ForegroundColor Green
        PauseForUser
        try {
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction Stop | Where-Object {
                -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                -not ($excludedFolders -contains $_.Name) -and
                -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
            }
        } catch {
            Write-Host "Error accessing some files or folders: $_" -ForegroundColor Yellow
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction SilentlyContinue | Where-Object {
                -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                -not ($excludedFolders -contains $_.Name) -and
                -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
            }
        }
    } elseif ($BackupType -eq "Incremental") {
        if ($LastBackupTime) {
            Write-Host "Performing an Incremental backup based on last backup time: $LastBackupTime" -ForegroundColor Green
            PauseForUser
            try {
                $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction Stop | Where-Object {
                    ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime) -and
                    -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                    -not ($excludedFolders -contains $_.Name) -and
                    -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
                }
            } catch {
                Write-Host "Error accessing some files or folders: $_" -ForegroundColor Yellow
                $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction SilentlyContinue | Where-Object {
                    ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime) -and
                    -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                    -not ($excludedFolders -contains $_.Name) -and
                    -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
                }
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
            try {
                $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction Stop | Where-Object {
                    -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                    -not ($excludedFolders -contains $_.Name) -and
                    -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
                }
            } catch {
                Write-Host "Error accessing some files or folders: $_" -ForegroundColor Yellow
                $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction SilentlyContinue | Where-Object {
                    -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                    -not ($excludedFolders -contains $_.Name) -and
                    -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
                }
            }
        }
    } elseif ($BackupType -eq "Differential") {
        if ($LastBackupTime) {
            Write-Host "Performing a Differential backup based on last Full backup time: $LastBackupTime" -ForegroundColor Green
            PauseForUser
            try {
                $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction Stop | Where-Object {
                    ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime) -and
                    -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                    -not ($excludedFolders -contains $_.Name) -and
                    -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
                }
            } catch {
                Write-Host "Error accessing some files or folders: $_" -ForegroundColor Yellow
                $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction SilentlyContinue | Where-Object {
                    ($_.CreationTime -gt $LastBackupTime) -or ($_.LastWriteTime -gt $LastBackupTime) -and
                    -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                    -not ($excludedFolders -contains $_.Name) -and
                    -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
                }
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
            try {
                $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction Stop | Where-Object {
                    -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                    -not ($excludedFolders -contains $_.Name) -and
                    -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
                }
            } catch {
                Write-Host "Error accessing some files or folders: $_" -ForegroundColor Yellow
                $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force -ErrorAction SilentlyContinue | Where-Object {
                    -not ($_.Attributes -band [System.IO.FileAttributes]::System -or $_.Attributes -band [System.IO.FileAttributes]::Hidden) -and
                    -not ($excludedFolders -contains $_.Name) -and
                    -not ($_.FullName -match 'System Volume Information|RECYCLE.BIN')
                }
            }
        }
    }

    # Apply filtering if enabled
    if ($global:filteringEnabled) {
        $ItemsToBackup = $ItemsToBackup | Where-Object { $_.PSIsContainer -or (MatchesFilter -FilePath $_.FullName) }
    }

    # Perform the backup
    $ItemsBackedUp = @()
    foreach ($Item in $ItemsToBackup) {
        $RelativePath = $Item.FullName.Substring($SourcePath.Length).TrimStart("\")
        $Destination = Join-Path -Path $BackupFolderPath -ChildPath $RelativePath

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
        "BackupFolderName" = $BackupFolderName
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
    $BackupLogFile = Join-Path -Path $BackupPath -ChildPath "OS_Backup_Log_$((Get-Date).ToString('yyyyMMdd_HHmmss')).json"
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
        "BackupFolderName" = $BackupFolderName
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
        [string]$BackupLogFile,  # Path to the backup log file
        [string]$RestorePath     # Destination path for restoring files
    )

    # Validate input paths
    if ([string]::IsNullOrWhiteSpace($BackupLogFile) -or [string]::IsNullOrWhiteSpace($RestorePath)) {
        Write-Host "Both backup log file and restore paths must be specified." -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure backup log file exists
    if (-not (Test-Path $BackupLogFile -PathType Leaf)) {
        Write-Host "Backup log file does not exist: $BackupLogFile" -ForegroundColor Red
        PauseForUser
        return
    }

    # Ensure restore directory exists
    if (-not (Test-Path $RestorePath)) {
        Write-Host "Restore path does not exist. Creating directory..." -ForegroundColor Yellow
        PauseForUser
        New-Item -ItemType Directory -Path $RestorePath -Force
    }

    # Load the backup log file
    Write-Host "Loading backup log file: $BackupLogFile" -ForegroundColor Cyan
    $BackupLog = Get-Content $BackupLogFile | ConvertFrom-Json
    $BackupFolder = Split-Path -Path $BackupLogFile -Parent

    # Read the backup folder name from the log file
    $BackupFolderName = $BackupLog.BackupFolderName
    if (-not $BackupFolderName) {
        Write-Host "Backup folder name not found in log file: $BackupLogFile" -ForegroundColor Red
        PauseForUser
        return
    }

    $BackupFolderPath = Join-Path -Path $BackupFolder -ChildPath $BackupFolderName

    # Ensure the backup folder exists
    if (-not (Test-Path $BackupFolderPath -PathType Container)) {
        Write-Host "Backup folder does not exist: $BackupFolderPath" -ForegroundColor Red
        PauseForUser
        return
    }

    # Temporarily remove the hidden attribute from the backup folder
    if (Test-Path $BackupFolderPath) {
        try {
            $backupFolderAttributes = (Get-Item -Path $BackupFolderPath -ErrorAction SilentlyContinue).Attributes
            if ($backupFolderAttributes -band [System.IO.FileAttributes]::Hidden) {
                Write-Host "Removing hidden attribute from backup folder: $BackupFolderPath" -ForegroundColor Cyan
                Set-ItemProperty -Path $BackupFolderPath -Name Attributes -Value ($backupFolderAttributes -bxor [System.IO.FileAttributes]::Hidden)
            }
        } catch {
            Write-Host "Failed to access or modify attributes of the backup folder: $_" -ForegroundColor Red
            PauseForUser
            return
        }
    }

    # Restore the files and folders
    try {
        foreach ($Item in $BackupLog.ItemsBackedUp) {
            $Source = Join-Path -Path $BackupFolderPath -ChildPath $Item
            $Destination = Join-Path -Path $RestorePath -ChildPath $Item

            Write-Host "Restoring: $Source to $Destination" -ForegroundColor Cyan

            # Ensure the destination directory exists
            $DestinationDir = Split-Path -Path $Destination -Parent
            if (-not (Test-Path $DestinationDir)) {
                New-Item -ItemType Directory -Path $DestinationDir -Force
            }

            if (Test-Path $Source -PathType Container) {
                Copy-Item -Path $Source -Destination $Destination -Recurse -Force
            } elseif (Test-Path $Source -PathType Leaf) {
                Copy-Item -Path $Source -Destination $Destination -Force
            } else {
                Write-Host "Warning: Source path does not exist: $Source" -ForegroundColor Yellow
            }
        }
        Write-Host "Backup restored successfully to: $RestorePath" -ForegroundColor Green
    } catch {
        Write-Host "Failed to restore backup: $_" -ForegroundColor Red
    }

    # Compress the restored folder if compression is enabled
    if ($global:compressionEnabled) {
        $ZipFilePath = "$RestorePath.zip"
        Write-Host "Compressing restored files to: $ZipFilePath" -ForegroundColor Cyan
        Compress-Folder -FolderPath $RestorePath -ZipFilePath $ZipFilePath
        Remove-Item -Path $RestorePath -Recurse -Force
        Write-Host "Compression completed successfully." -ForegroundColor Green
    }

    # Encrypt the restored folder if encryption is enabled
    if ($global:encryptionEnabled) {
        Write-Host "Encrypting restored folder: $RestorePath" -ForegroundColor Cyan
        EncryptedFolder -FolderPath $RestorePath
    }

    # Reapply the hidden attribute to the backup folder if it was originally hidden
    if ($backupFolderAttributes -band [System.IO.FileAttributes]::Hidden) {
        Write-Host "Reapplying hidden attribute to backup folder: $BackupFolderPath" -ForegroundColor Cyan
        try {
            Set-ItemProperty -Path $BackupFolderPath -Name Attributes -Value ($backupFolderAttributes -bor [System.IO.FileAttributes]::Hidden)
        } catch {
            Write-Host "Failed to reapply hidden attribute: $_" -ForegroundColor Red
        }
    }

    PauseForUser
}

# Function to create a restore trigger script
function CreateRestoreTrigger {
    param (
        [string]$BackupFolder,  # Path to the backup folder
        [string]$BackupLogFile  # Path to the backup log file
    )

    # Extract the backup type from the log file name
    $BackupType = (Split-Path -Leaf $BackupLogFile).Split('_')[0]

    # Generate a unique restore script name based on the backup type and timestamp
    $RestoreScriptName = "$BackupType-RestoreBackup_$((Get-Date).ToString('yyyyMMdd_HHmmss')).ps1"
    $RestoreScriptPath = Join-Path -Path (Split-Path $BackupFolder -Parent) -ChildPath $RestoreScriptName

    $restoreScriptContent = @"
param (
    [string]`$RestorePath
)

if (-not `$RestorePath) {
    `$RestorePath = Read-Host "Enter the restore path (e.g., C:\RestoredFiles)"
}

function RestoreBackup {
    param (
        [string]`$BackupLogFile,  # Path to the backup log file
        [string]`$RestorePath     # Destination path for restoring files
    )

    # Validate input paths
    if ([string]::IsNullOrWhiteSpace(`$BackupLogFile) -or [string]::IsNullOrWhiteSpace(`$RestorePath)) {
        Write-Host "Both backup log file and restore paths must be specified." -ForegroundColor Red
        return
    }

    # Ensure backup log file exists
    if (-not (Test-Path `$BackupLogFile -PathType Leaf)) {
        Write-Host "Backup log file does not exist: `$BackupLogFile" -ForegroundColor Red
        return
    }

    # Ensure restore directory exists
    if (-not (Test-Path `$RestorePath)) {
        Write-Host "Restore path does not exist. Creating directory..." -ForegroundColor Yellow
        New-Item -ItemType Directory -Path `$RestorePath -Force
    }

    # Load the backup log file
    Write-Host "Loading backup log file: `$BackupLogFile" -ForegroundColor Cyan
    `$BackupLog = Get-Content `$BackupLogFile | ConvertFrom-Json
    `$BackupFolder = Split-Path -Path `$BackupLogFile -Parent

    # Read the backup folder name from the log file
    `$BackupFolderName = `$BackupLog.BackupFolderName
    if (-not `$BackupFolderName) {
        Write-Host "Backup folder name not found in log file: `$BackupLogFile" -ForegroundColor Red
        return
    }

    `$BackupFolderPath = Join-Path -Path `$BackupFolder -ChildPath `$BackupFolderName

    # Ensure the backup folder exists
    if (-not (Test-Path `$BackupFolderPath -PathType Container)) {
        Write-Host "Backup folder does not exist: `$BackupFolderPath" -ForegroundColor Red
        return
    }

    # Temporarily remove the hidden attribute from the backup folder
    if (Test-Path `$BackupFolderPath) {
        try {
            `$backupFolderAttributes = (Get-Item -Path `$BackupFolderPath -ErrorAction SilentlyContinue).Attributes
            if (`$backupFolderAttributes -band [System.IO.FileAttributes]::Hidden) {
                Write-Host "Removing hidden attribute from backup folder: `$BackupFolderPath" -ForegroundColor Cyan
                Set-ItemProperty -Path `$BackupFolderPath -Name Attributes -Value (`$backupFolderAttributes -bxor [System.IO.FileAttributes]::Hidden)
            }
        } catch {
            Write-Host "Failed to access or modify attributes of the backup folder: `$_" -ForegroundColor Red
            return
        }
    }

    # Restore the files and folders
    try {
        foreach (`$Item in `$BackupLog.ItemsBackedUp) {
            `$Source = Join-Path -Path `$BackupFolderPath -ChildPath `$Item
            `$Destination = Join-Path -Path `$RestorePath -ChildPath `$Item

            Write-Host "Restoring: `$Source to `$Destination" -ForegroundColor Cyan

            # Ensure the destination directory exists
            `$DestinationDir = Split-Path -Path `$Destination -Parent
            if (-not (Test-Path `$DestinationDir)) {
                New-Item -ItemType Directory -Path `$DestinationDir -Force
            }

            if (Test-Path `$Source -PathType Container) {
                Copy-Item -Path `$Source -Destination `$Destination -Recurse -Force
            } elseif (Test-Path `$Source -PathType Leaf) {
                Copy-Item -Path `$Source -Destination `$Destination -Force
            } else {
                Write-Host "Warning: Source path does not exist: `$Source" -ForegroundColor Yellow
            }
        }
        Write-Host "Backup restored successfully to: `$RestorePath" -ForegroundColor Green
    } catch {
        Write-Host "Failed to restore backup: `$_" -ForegroundColor Red
    }

    # Reapply the hidden attribute to the backup folder if it was originally hidden
    if (`$backupFolderAttributes -band [System.IO.FileAttributes]::Hidden) {
        Write-Host "Reapplying hidden attribute to backup folder: `$BackupFolderPath" -ForegroundColor Cyan
        try {
            Set-ItemProperty -Path `$BackupFolderPath -Name Attributes -Value (`$backupFolderAttributes -bor [System.IO.FileAttributes]::Hidden)
        } catch {
            Write-Host "Failed to reapply hidden attribute: `$_" -ForegroundColor Red
        }
    }

# Call the RestoreBackup function
RestoreBackup -BackupLogFile `"$BackupLogFile`" -RestorePath `"$RestorePath`"
"@

    $restoreScriptContent | Set-Content -Path $RestoreScriptPath
}

# Function to add a warning file to the backup folder
function AddWarningFile {
    param (
        [string]$BackupFolder  # Path to the backup folder
    )

    $warningFilePath = Join-Path -Path $BackupFolder -ChildPath "WARNING.txt"
    $warningFileContent = @"
This folder contains backup files and should not be accessed directly.
To restore the backup, run the RestoreBackup.ps1 script located outside this folder.
"@

    $warningFileContent | Set-Content -Path $warningFilePath
}

# Function to compress a folder into a .zip file
function Compress-Folder {
    param (
        [string]$FolderPath,
        [string]$ZipFilePath
    )

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::CreateFromDirectory($FolderPath, $ZipFilePath)
}

# Function to check if a file matches the filter criteria
function MatchesFilter {
    param (
        [string]$FilePath
    )
    $extension = [System.IO.Path]::GetExtension($FilePath)
    return $global:filterFileTypes -contains $extension
}

# Function to encrypt a folder using Windows built-in file encryption
function EncryptedFolder {
    param (
        [string]$FolderPath
    )
    try {
        Write-Host "Encrypting folder: $FolderPath" -ForegroundColor Cyan
        & cipher /E /A $FolderPath
        Write-Host "Folder encrypted successfully: $FolderPath" -ForegroundColor Green
    } catch {
        Write-Host "Failed to encrypt folder: $_" -ForegroundColor Red
    }
}

# Function to view logs
function ViewLogs {
    param (
        [string]$LogDirectory = "C:\Sync-Secure-Logs"
    )

    if (-not (Test-Path $LogDirectory)) {
        Write-Host "Log directory does not exist: $LogDirectory" -ForegroundColor Red
        PauseForUser
        return
    }

    $logFiles = Get-ChildItem -Path $LogDirectory -Filter *.json
    if ($logFiles.Count -eq 0) {
        Write-Host "No log files found in: $LogDirectory" -ForegroundColor Yellow
        PauseForUser
        return
    }

    Write-Host "Available log files:" -ForegroundColor Cyan
    $logFiles | ForEach-Object { Write-Host $_.FullName }

    foreach ($logFile in $logFiles) {
        Write-Host "Reading log file: $($logFile.FullName)" -ForegroundColor Cyan
        $logContent = Get-Content $logFile.FullName
        Write-Host $logContent
    }
    PauseForUser
}

# Function to schedule a backup
function ScheduleBackup {
    Write-Host "=== Schedule Backup ===" -ForegroundColor Cyan

    # Prompt for backup type
    $BackupType = Read-Host "Enter Backup Type (Full, Incremental, Differential)"
    if ($BackupType -notin @("Full", "Incremental", "Differential")) {
        Write-Host "Invalid backup type. Please enter Full, Incremental, or Differential." -ForegroundColor Red
        return
    }

    # Prompt for backup category
    $BackupCategory = Read-Host "Enter Backup Category (File, Disk, OS)"
    if ($BackupCategory -notin @("File", "Disk", "OS")) {
        Write-Host "Invalid backup category. Please enter File, Disk, or OS." -ForegroundColor Red
        return
    }

    # Prompt for source and destination
    $SourcePath = Read-Host "Enter Source Path"
    if (!(Test-Path -Path $SourcePath)) {
        Write-Host "Source path does not exist. Please provide a valid path." -ForegroundColor Red
        return
    }

    $DestinationPath = Read-Host "Enter Destination Path"
    if (!(Test-Path -Path $DestinationPath)) {
        Write-Host "Destination path does not exist. Please provide a valid path." -ForegroundColor Red
        return
    }

    # Prompt for scheduling details
    $ScheduleTime = Read-Host "Enter Schedule Time (HH:mm format, e.g., 22:30)"
    if (-not ($ScheduleTime -match '^\d{2}:\d{2}$')) {
        Write-Host "Invalid time format. Please enter in HH:mm format." -ForegroundColor Red
        return
    }

    $RecurOption = Read-Host "Enter Recurrence Option (Once, Daily, Weekly)"
    if ($RecurOption -notin @("Once", "Daily", "Weekly")) {
        Write-Host "Invalid recurrence option. Please enter Once, Daily, or Weekly." -ForegroundColor Red
        return
    }

    # Generate the script content for the scheduled task
    $BackupScriptContent = @"
        \$SourcePath = '$SourcePath'
        \$DestinationPath = '$DestinationPath'
        \$BackupType = '$BackupType'
        \$BackupCategory = '$BackupCategory'
        \$Timestamp = (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')
        \$LogFile = Join-Path \$DestinationPath "Backup_Log_\$Timestamp.txt"
        Write-Host "Starting scheduled backup..."
        # Example placeholder for backup logic
        "Backup of type \$BackupType for \$BackupCategory from \$SourcePath to \$DestinationPath completed." | Out-File \$LogFile -Append
"@

    $BackupScriptPath = "$DestinationPath\Scheduled_Backup.ps1"
    $BackupScriptContent | Out-File -FilePath $BackupScriptPath -Encoding UTF8

    # Define task trigger and action
    $Trigger = if ($RecurOption -eq "Once") {
        New-ScheduledTaskTrigger -Once -At (Get-Date $ScheduleTime)
    } elseif ($RecurOption -eq "Daily") {
        New-ScheduledTaskTrigger -Daily -At (Get-Date $ScheduleTime)
    } elseif ($RecurOption -eq "Weekly") {
        New-ScheduledTaskTrigger -Weekly -At (Get-Date $ScheduleTime) -DaysOfWeek (Read-Host "Enter Day of Week (e.g., Monday)")
    }

    $Action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File '$BackupScriptPath'"

    # Register the scheduled task
    try {
        Register-ScheduledTask -TaskName "Scheduled_Backup_$BackupType" -Trigger $Trigger -Action $Action -Description "Scheduled backup task"
        Write-Host "Scheduled task created successfully!" -ForegroundColor Green
    } catch {
        Write-Host "Failed to create the scheduled task. $_" -ForegroundColor Red
    }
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
            $BackupLogFile = Read-Host "Enter the path to the backup log file (e.g., D:\Backups\Full_Backup_Log.json)"
            $RestorePath = Read-Host "Enter the restore path (e.g., C:\RestoredFiles)"
            RestoreBackup -BackupLogFile $BackupLogFile -RestorePath $RestorePath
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
                $backupCategory = Read-Host "Enter the backup category (File, Disk)"
                $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                $scheduleDateTime = [datetime]::ParseExact((Read-Host "Enter the date and time for the backup (yyyy-MM-dd HH:mm)"), "yyyy-MM-dd HH:mm", $null)
                $backupType = Read-Host "Enter the backup type (Full, Incremental, Differential)"
                ScheduleBackup -BackupCategory $backupCategory -SourcePath $sourcePath -BackupPath $backupPath -ScheduleDateTime $scheduleDateTime -BackupType $backupType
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
                $filteringEnabled = Read-Host "Enable filtering? (yes/no)"
                if ($filteringEnabled -eq "yes") {
                    $global:filteringEnabled = $true
                    $fileTypes = Read-Host "Enter file types to backup (e.g., .txt,.docx,.pdf)"
                    $global:filterFileTypes = $fileTypes.Split(',')
                    Write-Host "Filtering enabled." -ForegroundColor Green
                } else {
                    $global:filteringEnabled = $false
                    Write-Host "Filtering disabled." -ForegroundColor Yellow
                }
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
            ViewLogs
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

# Ensure no code runs when the script is imported
if ($MyInvocation.MyCommand.Path -eq $PSCommandPath) {
    # Place any executable code here that should only run when BACKUP.ps1 is executed directly
    # For example:
    # PerformFileBackup -BackupType "Full" -SourcePath "C:\Source" -BackupPath "C:\Backup"
}