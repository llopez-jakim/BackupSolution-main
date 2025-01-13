param (
    [string]$BackupCategory,
    [string]$BackupType,
    [string]$SourcePath,
    [string]$BackupPath,
    [string]$LogFile
)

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

    # Ensure log directory exists
    $logDirectory = "C:\Sync-Secure-Logs"
    if (-not (Test-Path $logDirectory)) {
        New-Item -ItemType Directory -Path $logDirectory -Force
    }

    # Load the last full backup time based on the log file
    $BackupLogFiles = Get-ChildItem -Path $logDirectory -Filter "File_Full_Backup_Log_*.json" | Sort-Object LastWriteTime -Descending
    if ($BackupLogFiles.Count -gt 0) {
        $BackupLogFileInLogDirectory = $BackupLogFiles[0].FullName
        $BackupLog = Get-Content $BackupLogFileInLogDirectory | ConvertFrom-Json
        $LastBackupTime = [datetime]$BackupLog.LastBackupTime
        Write-Host "Last Full backup was on: $LastBackupTime (Log file: $BackupLogFileInLogDirectory)" -ForegroundColor Yellow
        PauseForUser
    } else {
        Write-Host "No previous Full backup log found. Performing a Full Backup." -ForegroundColor Yellow
        $BackupType = "Full"
        PauseForUser
    }

    # Create a backup folder
    $BackupFolderName = "File-$BackupType-Backup-$((Get-Date).ToString('yyyyMMdd_HHmmss'))"
    if ($BackupType -eq "Full") {
        $BackupFolderName = "File-Full-Backup-$((Get-Date).ToString('yyyyMMdd_HHmmss'))"
    }
    $BackupFolderPath = Join-Path -Path $BackupPath -ChildPath $BackupFolderName
    New-Item -ItemType Directory -Path $BackupFolderPath -Force

    # Hide the backup folder
    Set-ItemProperty -Path $BackupFolderPath -Name Attributes -Value ([System.IO.FileAttributes]::Hidden)

    # Update the log file paths to be in the backup path and log directory
    $BackupLogFileInBackupPath = Join-Path -Path $BackupPath -ChildPath "File_$($BackupType)_Backup_Log_$((Get-Date).ToString('yyyyMMdd_HHmmss')).json"
    $BackupLogFileInLogDirectory = Join-Path -Path $logDirectory -ChildPath "File_$($BackupType)_Backup_Log_$((Get-Date).ToString('yyyyMMdd_HHmmss')).json"

    Write-Host "Backup log file in backup path: $BackupLogFileInBackupPath" -ForegroundColor Cyan
    Write-Host "Backup log file in log directory: $BackupLogFileInLogDirectory" -ForegroundColor Cyan

    AddWarningFile -BackupFolder $BackupFolderPath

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
                ($_.PSIsContainer -or $_.LastWriteTime -gt $LastBackupTime)
            }
            
            # Ensure all files within modified directories are included
            $ModifiedDirectories = $ItemsToBackup | Where-Object { $_.PSIsContainer }
            foreach ($dir in $ModifiedDirectories) {
                $ItemsToBackup += Get-ChildItem -Path $dir.FullName -Recurse -Force
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Incremental backup. Skipping backup." -ForegroundColor Cyan
                PauseForUser
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                PauseForUser
            }
        }
    } elseif ($BackupType -eq "Differential") {
        if ($LastBackupTime) {
            Write-Host "Performing a Differential backup based on last Full backup time: $LastBackupTime" -ForegroundColor Green
            PauseForUser
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force | Where-Object {
                ($_.PSIsContainer -or $_.LastWriteTime -gt $LastFullBackupTime)
            }

            # Ensure all files within modified directories are included
            $ModifiedDirectories = $ItemsToBackup | Where-Object { $_.PSIsContainer }
            foreach ($dir in $ModifiedDirectories) {
                $ItemsToBackup += Get-ChildItem -Path $dir.FullName -Recurse -Force
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Differential backup. Skipping backup." -ForegroundColor Cyan
                PauseForUser
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                PauseForUser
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
        "BackupType"     = "File-$BackupType"
        "LastBackupTime" = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        "ItemsBackedUp"  = $ItemsBackedUp
        "BackupFolderName" = $BackupFolderName
    }

    try {
        $NewBackupLog | ConvertTo-Json -Depth 3 | Set-Content -Path $BackupLogFileInBackupPath
        Write-Host "Log file created in backup path: $BackupLogFileInBackupPath" -ForegroundColor Green
    } catch {
        Write-Host "Failed to create log file in backup path: $_" -ForegroundColor Red
    }

    try {
        $NewBackupLog | ConvertTo-Json -Depth 3 | Set-Content -Path $BackupLogFileInLogDirectory
        Write-Host "Log file created in log directory: $BackupLogFileInLogDirectory" -ForegroundColor Green
    } catch {
        Write-Host "Failed to create log file in log directory: $_" -ForegroundColor Red
    }

    # Generate the restore script
    GenerateRestoreScript -BackupPath $BackupPath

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

    # Ensure log directory exists
    $logDirectory = "C:\Sync-Secure-Logs"
    if (-not (Test-Path $logDirectory)) {
        New-Item -ItemType Directory -Path $logDirectory -Force
    }

    # Load the last full backup time based on the log file
    $BackupLogFiles = Get-ChildItem -Path $logDirectory -Filter "Disk_Full_Backup_Log_*.json" | Sort-Object LastWriteTime -Descending
    if ($BackupLogFiles.Count -gt 0) {
        $BackupLogFileInLogDirectory = $BackupLogFiles[0].FullName
        $BackupLog = Get-Content $BackupLogFileInLogDirectory | ConvertFrom-Json
        $LastBackupTime = [datetime]$BackupLog.LastBackupTime
        Write-Host "Last Full backup was on: $LastBackupTime (Log file: $BackupLogFileInLogDirectory)" -ForegroundColor Yellow
        PauseForUser
    } else {
        Write-Host "No previous Full backup log found. Performing a Full Backup." -ForegroundColor Yellow
        $BackupType = "Full"
        PauseForUser
    }

    # Create a backup folder
    $BackupFolderName = "Disk-$BackupType-Backup-$((Get-Date).ToString('yyyyMMdd_HHmmss'))"
    if ($BackupType -eq "Full") {
        $BackupFolderName = "Disk-Full-Backup-$((Get-Date).ToString('yyyyMMdd_HHmmss'))"
    }
    $BackupFolderPath = Join-Path -Path $BackupPath -ChildPath $BackupFolderName
    New-Item -ItemType Directory -Path $BackupFolderPath -Force

    # Hide the backup folder
    Set-ItemProperty -Path $BackupFolderPath -Name Attributes -Value ([System.IO.FileAttributes]::Hidden)

    # Update the log file paths to be in the backup path and log directory
    $BackupLogFileInBackupPath = Join-Path -Path $BackupPath -ChildPath "Disk_$($BackupType)_Backup_Log_$((Get-Date).ToString('yyyyMMdd_HHmmss')).json"
    $BackupLogFileInLogDirectory = Join-Path -Path $logDirectory -ChildPath "Disk_$($BackupType)_Backup_Log_$((Get-Date).ToString('yyyyMMdd_HHmmss')).json"

    Write-Host "Backup log file in backup path: $BackupLogFileInBackupPath" -ForegroundColor Cyan
    Write-Host "Backup log file in log directory: $BackupLogFileInLogDirectory" -ForegroundColor Cyan

    AddWarningFile -BackupFolder $BackupFolderPath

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
                ($_.PSIsContainer -or $_.LastWriteTime -gt $LastBackupTime)
            }
            
            # Ensure all files within modified directories are included
            $ModifiedDirectories = $ItemsToBackup | Where-Object { $_.PSIsContainer }
            foreach ($dir in $ModifiedDirectories) {
                $ItemsToBackup += Get-ChildItem -Path $dir.FullName -Recurse -Force
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Incremental backup. Skipping backup." -ForegroundColor Cyan
                PauseForUser
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                PauseForUser
            }
        }
    } elseif ($BackupType -eq "Differential") {
        if ($LastBackupTime) {
            Write-Host "Performing a Differential backup based on last Full backup time: $LastBackupTime" -ForegroundColor Green
            PauseForUser
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force | Where-Object {
                ($_.PSIsContainer -or $_.LastWriteTime -gt $LastFullBackupTime)
            }

            # Ensure all files within modified directories are included
            $ModifiedDirectories = $ItemsToBackup | Where-Object { $_.PSIsContainer }
            foreach ($dir in $ModifiedDirectories) {
                $ItemsToBackup += Get-ChildItem -Path $dir.FullName -Recurse -Force
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Differential backup. Skipping backup." -ForegroundColor Cyan
                PauseForUser
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                PauseForUser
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
        "BackupType"     = "Disk-$BackupType"
        "LastBackupTime" = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        "ItemsBackedUp"  = $ItemsBackedUp
        "BackupFolderName" = $BackupFolderName
    }

    try {
        $NewBackupLog | ConvertTo-Json -Depth 3 | Set-Content -Path $BackupLogFileInBackupPath
        Write-Host "Log file created in backup path: $BackupLogFileInBackupPath" -ForegroundColor Green
    } catch {
        Write-Host "Failed to create log file in backup path: $_" -ForegroundColor Red
    }

    try {
        $NewBackupLog | ConvertTo-Json -Depth 3 | Set-Content -Path $BackupLogFileInLogDirectory
        Write-Host "Log file created in log directory: $BackupLogFileInLogDirectory" -ForegroundColor Green
    } catch {
        Write-Host "Failed to create log file in log directory: $_" -ForegroundColor Red
    }

    # Generate the restore script
    GenerateRestoreScript -BackupPath $BackupPath

    Write-Host "$BackupType Backup completed successfully." -ForegroundColor Green
    PauseForUser
}

# Main logic to determine which backup function to call
if ($BackupCategory -eq "File") {
    PerformFileBackup -BackupType $BackupType -SourcePath $SourcePath -BackupPath $BackupPath
} elseif ($BackupCategory -eq "Disk") {
    PerformDiskBackup -BackupType $BackupType -SourcePath $SourcePath -BackupPath $BackupPath
} else {
    Write-Host "Invalid BackupCategory specified. Please use 'File' or 'Disk'." -ForegroundColor Red
}

# Log the backup operation
if ($LogFile) {
    $logContent = "BackupCategory: $BackupCategory`nBackupType: $BackupType`nSourcePath: $SourcePath`nBackupPath: $BackupPath`nDateTime: $(Get-Date)"
    $logContent | Out-File -FilePath $LogFile -Append
}