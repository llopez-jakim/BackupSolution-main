function PerformFileBackup {
    param (
        [string]$SourcePath,           # Source directory path
        [string]$BackupPath            # Destination backup path
    )

    # Display a simple menu for the user to choose between Backup or Restore
    Write-Host "Select an operation:" -ForegroundColor Cyan
    Write-Host "1. Perform Backup"
    Write-Host "2. Perform Restore"
    $choice = Read-Host "Enter your choice (1 or 2)"

    # Validate the choice input
    if ($choice -notin @("1", "2")) {
        Write-Host "Invalid selection. Please choose 1 or 2." -ForegroundColor Red
        return
    }

    if ($choice -eq "1") {
        # Backup logic
        $BackupType = Read-Host "Enter backup type (Full, Incremental, Differential)"
        
        # Validate the backup type input
        if ($BackupType -notin @("Full", "Incremental", "Differential")) {
            Write-Host "Invalid backup type. Please choose Full, Incremental, or Differential." -ForegroundColor Red
            return
        }

        # Validate source and backup paths
        if (-not $SourcePath -or -not $BackupPath) {
            Write-Host "Both source and backup paths must be specified." -ForegroundColor Red
            return
        }

        # Ensure source path exists
        if (-not (Test-Path $SourcePath)) {
            Write-Host "Source path does not exist: $SourcePath" -ForegroundColor Red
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
        Write-Host "Gathering items to back up..." -ForegroundColor Cyan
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

        try {
            $NewBackupLog | ConvertTo-Json -Depth 3 | Set-Content -Path $BackupLogFile
            Write-Host "$BackupType Backup completed successfully." -ForegroundColor Green
        } catch {
            Write-Host "Error writing to backup log: $_" -ForegroundColor Red
        }
    }
    elseif ($choice -eq "2") {
        # Restore logic
        $BackupPath = Read-Host "Enter the path where the backup is stored"
        $RestorePath = Read-Host "Enter the path where the files should be restored"
        
        # Validate paths
        if (-not $BackupPath -or -not $RestorePath) {
            Write-Host "Both backup path and restore path must be specified." -ForegroundColor Red
            return
        }

        # Ensure restore path exists
        if (-not (Test-Path $RestorePath)) {
            Write-Host "Restore path does not exist. Creating directory..." -ForegroundColor Yellow
            New-Item -ItemType Directory -Path $RestorePath -Force
        }

        # Log file for backup
        $BackupLogFile = Join-Path -Path $BackupPath -ChildPath "Backup_Log.json"
        if (-not (Test-Path $BackupLogFile)) {
            Write-Host "Backup log not found. Cannot perform restore without a log file." -ForegroundColor Red
            return
        }

        # Read the backup log file to get the list of backed up items
        $BackupLog = Get-Content $BackupLogFile | ConvertFrom-Json
        $ItemsBackedUp = $BackupLog.ItemsBackedUp
        Write-Host "Restoring from backup log at $BackupLogFile..." -ForegroundColor Green

        # Loop through each item in the backup log and restore it
        foreach ($Item in $ItemsBackedUp) {
            $SourceItem = Join-Path -Path $BackupPath -ChildPath $Item
            $DestinationItem = Join-Path -Path $RestorePath -ChildPath $Item

            if (Test-Path $SourceItem) {
                # If the item is a directory, create it
                if ((Get-Item $SourceItem).PSIsContainer) {
                    if (-not (Test-Path $DestinationItem)) {
                        Write-Host "Creating directory: $DestinationItem" -ForegroundColor Cyan
                        New-Item -ItemType Directory -Path $DestinationItem -Force
                    }
                } else {
                    # Restore the file
                    try {
                        Copy-Item -Path $SourceItem -Destination $DestinationItem -Force
                        Write-Host "Successfully restored file: $Item" -ForegroundColor Green
                    } catch {
                        Write-Host "Failed to restore file: $Item" -ForegroundColor Red
                    }
                }
            } else {
                Write-Host "Backup item not found: $Item" -ForegroundColor Red
            }
        }

        Write-Host "Restore completed successfully." -ForegroundColor Green
    }
}
