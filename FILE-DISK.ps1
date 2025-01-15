param (
    [string]$BackupCategory,
    [string]$BackupType,
    [string]$SourcePath,
    [string]$BackupPath,
    [string]$LogFile,
    [string]$LogFilePath
)

# ADDITIONAL FEATURES:

# 1.) Function to generate a restore script
function GenerateRestoreScript {
    param (
        [string]$BackupPath  # Path to the backup directory
    )

    # Find the most recent log file in the backup directory
    $BackupLogFile = Get-ChildItem -Path $BackupPath -Filter "*_Backup_Log_*.json" | Sort-Object LastWriteTime -Descending | Select-Object -First 1

    if (-not $BackupLogFile) {
        Write-Host "No backup log file found in the backup directory: $BackupPath" -ForegroundColor Red
        return
    }

    # Extract the backup type from the log file name
    $BackupType = (Split-Path -Leaf $BackupLogFile.Name).Split('_')[0]

    # Generate a unique restore script name based on the backup type and timestamp
    $RestoreScriptName = "$BackupType-RestoreBackup_$((Get-Date).ToString('yyyyMMdd_HHmmss')).ps1"
    $RestoreScriptPath = Join-Path -Path $BackupPath -ChildPath $RestoreScriptName

    $restoreScriptContent = @"
param (
    [string]`$RestorePath
)

if (-not `$RestorePath) {
    `$RestorePath = Read-Host "Enter the restore path (e.g., C:\RestoredFiles)"
}

function RestoreBackup {
    param (
        [string]`$BackupLogFile = "$($BackupLogFile.FullName)", # Path to the backup log file
        [string]`$RestorePath     # Destination path for restoring files
    )

    Write-Host "Starting restore process..." -ForegroundColor Cyan

    # Validate input paths
    if ([string]::IsNullOrWhiteSpace(`$RestorePath)) {
        Write-Host "Restore path must be specified." -ForegroundColor Red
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
}

# Call the RestoreBackup function
RestoreBackup -RestorePath `$RestorePath
"@

    $restoreScriptContent | Set-Content -Path $RestoreScriptPath
}

# 2.) Function to add a warning file to the backup folder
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
        
        return
    }

    # Ensure SourcePath is a valid folder path (not a drive letter)
    if ($SourcePath -match '^[A-Z]:\\?$' -or -not (Test-Path $SourcePath -PathType Container)) {
        Write-Host "Invalid source path. Please specify a valid directory path (e.g., 'C:\Folder')." -ForegroundColor Red
        
        return
    }

    # Normalize the source and backup paths
    $SourcePath = $SourcePath.TrimEnd("\") + "\"
    $BackupPath = $BackupPath.TrimEnd("\") + "\"

    # Prevent backup if SourcePath and BackupPath are the same
    if ($SourcePath -ieq $BackupPath) {
        Write-Host "SourcePath and BackupPath cannot be the same. Please choose a different backup location." -ForegroundColor Red
        
        return
    }

    # Ensure backup directory exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
        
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
        
    } else {
        Write-Host "No previous Full backup log found. Performing a Full Backup." -ForegroundColor Yellow
        $BackupType = "Full"
        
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
        
        $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force
    } elseif ($BackupType -eq "Incremental") {
        if ($LastBackupTime) {
            Write-Host "Performing an Incremental backup based on last backup time: $LastBackupTime" -ForegroundColor Green
            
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
                
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                
            }
        }
    } elseif ($BackupType -eq "Differential") {
        if ($LastBackupTime) {
            Write-Host "Performing a Differential backup based on last Full backup time: $LastBackupTime" -ForegroundColor Green
            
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
                
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                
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
        
        return
    }

    # Ensure SourcePath is a single drive letter followed by a colon and nothing else
    if ($SourcePath -notmatch '^[A-Z]:$') {
        Write-Host "Invalid source path. Please specify a single drive letter followed by a colon (e.g., 'C:')." -ForegroundColor Red
        
        return
    }

    # Normalize the source and backup paths
    $SourcePath = $SourcePath.TrimEnd("\") + "\"
    $BackupPath = $BackupPath.TrimEnd("\") + "\"

    # Prevent backup if SourcePath and BackupPath are the same
    if ($SourcePath -ieq $BackupPath) {
        Write-Host "SourcePath and BackupPath cannot be the same. Please choose a different backup location." -ForegroundColor Red
        
        return
    }

    # Ensure backup directory exists
    if (-not (Test-Path $BackupPath)) {
        Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
        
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
        
    } else {
        Write-Host "No previous Full backup log found. Performing a Full Backup." -ForegroundColor Yellow
        $BackupType = "Full"
        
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
        
        $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force
    } elseif ($BackupType -eq "Incremental") {
        if ($LastBackupTime) {
            Write-Host "Performing an Incremental backup based on last backup time: $LastBackupTime" -ForegroundColor Green
            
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
                
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                
            }
        }
    } elseif ($BackupType -eq "Differential") {
        if ($LastBackupTime) {
            Write-Host "Performing a Differential backup based on last Full backup time: $LastBackupTime" -ForegroundColor Green
            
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
                
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
                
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
    
}

# Function to delete old backups based on file age
function DeleteOldBackups {
    param (
        [string]$LogDirectory,
        [int]$FileAge
    )

    $cutoffDate = (Get-Date).AddDays(-$FileAge)
    $oldBackups = Get-ChildItem -Path $LogDirectory -Filter "*.json" | Where-Object { $_.LastWriteTime -lt $cutoffDate }

    foreach ($backupLog in $oldBackups) {
        try {
            $backupLogContent = Get-Content $backupLog.FullName | ConvertFrom-Json
            $backupFolderPath = Join-Path -Path (Split-Path -Path $backupLog.FullName -Parent) -ChildPath $backupLogContent.BackupFolderName

            if (Test-Path $backupFolderPath) {
                Remove-Item -Path $backupFolderPath -Recurse -Force
                Write-Host "Deleted old backup: $backupFolderPath" -ForegroundColor Green
            }

            Remove-Item -Path $backupLog.FullName -Force
            Write-Host "Deleted old backup log: $($backupLog.FullName)" -ForegroundColor Green
        } catch {
            Write-Host "Failed to delete old backup or log: $($backupLog.FullName)" -ForegroundColor Red
        }
    }
}

# Function to delete old backups based on selected log file
function DeleteBackupByLogFile {
    param (
        [string]$LogFilePath
    )

    try {
        $backupLogContent = Get-Content $LogFilePath | ConvertFrom-Json
        $backupFolderPath = Join-Path -Path (Split-Path -Path $LogFilePath -Parent) -ChildPath $backupLogContent.BackupFolderName

        if (Test-Path $backupFolderPath) {
            Remove-Item -Path $backupFolderPath -Recurse -Force
            Write-Host "Deleted backup folder: $backupFolderPath" -ForegroundColor Green
        }

        # Locate and delete the restore script
        $restoreScriptName = "*-RestoreBackup_*.ps1"
        $restoreScriptPath = Join-Path -Path (Split-Path -Path $LogFilePath -Parent) -ChildPath $restoreScriptName
        $restoreScript = Get-ChildItem -Path $restoreScriptPath -ErrorAction SilentlyContinue

        if ($restoreScript) {
            Remove-Item -Path $restoreScript.FullName -Force
            Write-Host "Deleted restore script: $($restoreScript.FullName)" -ForegroundColor Green
        }

        # Delete the log file from the source path
        Remove-Item -Path $LogFilePath -Force
        Write-Host "Deleted log file from source path: $LogFilePath" -ForegroundColor Green

        # Delete the log file from the log directory
        $logDirectory = "C:\Sync-Secure-Logs"
        $logFileInLogDirectory = Join-Path -Path $logDirectory -ChildPath (Split-Path -Leaf $LogFilePath)
        if (Test-Path $logFileInLogDirectory) {
            Remove-Item -Path $logFileInLogDirectory -Force
            Write-Host "Deleted log file from log directory: $logFileInLogDirectory" -ForegroundColor Green
        }
    } catch {
        Write-Host "Failed to delete backup or log file: $LogFilePath" -ForegroundColor Red
    }
}

# Main logic to determine which backup function to call
if ($BackupCategory -eq "File") {
    PerformFileBackup -BackupType $BackupType -SourcePath $SourcePath -BackupPath $BackupPath
} elseif ($BackupCategory -eq "Disk") {
    PerformDiskBackup -BackupType $BackupType -SourcePath $SourcePath -BackupPath $BackupPath
} elseif ($LogFilePath) {
    DeleteBackupByLogFile -LogFilePath $LogFilePath
} else {
    Write-Host "Invalid BackupCategory specified. Please use 'File' or 'Disk'." -ForegroundColor Red
}

# Log the backup operation
if ($LogFile) {
    $logContent = "BackupCategory: $BackupCategory`nBackupType: $BackupType`nSourcePath: $SourcePath`nBackupPath: $BackupPath`nDateTime: $(Get-Date)"
    $logContent | Out-File -FilePath $LogFile -Append
}