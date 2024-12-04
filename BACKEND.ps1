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
        # Full backup includes all files and folders
        Write-Host "Performing a Full backup..." -ForegroundColor Green
        $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force
    } elseif ($BackupType -eq "Incremental") {
        if ($LastBackupTime) {
            # Perform Incremental backup based on last backup time
            Write-Host "Performing an Incremental backup based on last backup time: $LastBackupTime" -ForegroundColor Green
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force | Where-Object {
                ($_.CreationTime -gt $LastBackupTime) -or 
                ($_.LastWriteTime -gt $LastBackupTime)
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Incremental backup. Skipping backup." -ForegroundColor Cyan
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
            }
        } else {
            # No last backup time for incremental; default to full backup
            Write-Host "No previous Incremental backup log found. Defaulting to Full Backup." -ForegroundColor Yellow
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force
        }
    } elseif ($BackupType -eq "Differential") {
        if ($LastBackupTime) {
            # Perform Differential backup based on last Full backup time
            Write-Host "Performing a Differential backup based on last Full backup time: $LastBackupTime" -ForegroundColor Green
            $ItemsToBackup = Get-ChildItem -Path $SourcePath -Recurse -Force | Where-Object {
                ($_.CreationTime -gt $LastBackupTime) -or 
                ($_.LastWriteTime -gt $LastBackupTime)
            }

            if (-not $ItemsToBackup -or $ItemsToBackup.Count -eq 0) {
                Write-Host "No files or folders modified or created since the last Differential backup. Skipping backup." -ForegroundColor Cyan
                return
            } else {
                Write-Host "$($ItemsToBackup.Count) files or folders need to be backed up." -ForegroundColor Green
            }
        } else {
            # No last backup time for differential; default to Full backup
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
            # Ensure folder structure is created
            if (-not (Test-Path $Destination)) {
                New-Item -ItemType Directory -Path $Destination -Force
                Write-Host "Created folder: $RelativePath" -ForegroundColor Cyan
            }
        } else {
            # Copy files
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

    # Create or overwrite the log file
    $NewBackupLog | ConvertTo-Json -Depth 3 | Set-Content -Path $BackupLogFile

    Write-Host "$BackupType Backup completed successfully." -ForegroundColor Green
}

function ShowMainMenu {
    while ($true) {
        Clear-Host
        Write-Host "============================="
        Write-Host "       Backup Utility       "
        Write-Host "============================="
        Write-Host "1. Perform Backup"
        Write-Host "2. Exit"
        Write-Host "============================="

        $choice = Read-Host "Enter your choice (1-2)"
        switch ($choice) {
            "1" {
                Write-Host "`n--- Perform Backup ---`n"
                $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
                $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
                $backupType = Read-Host "Enter the backup type (Full, Incremental, or Differential)"
                
                # Call the PerformFileBackup function
                PerformFileBackup -BackupType $backupType -SourcePath $sourcePath -BackupPath $backupPath
                
                Write-Host "`nBackup operation completed. Press Enter to return to the main menu..."
                Read-Host
            }
            "2" {
                Write-Host "Exiting the program. Goodbye!"
                break
            }
            default {
                Write-Host "Invalid choice. Please select a valid option (1 or 2)." -ForegroundColor Red
                Start-Sleep -Seconds 2
            }
        }
    }
}

# Start the program
ShowMainMenu
