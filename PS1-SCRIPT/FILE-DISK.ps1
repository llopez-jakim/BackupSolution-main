param (
    [string]$BackupType,
    [string]$SourcePath,
    [string]$BackupPath,
    [string]$LogFile,
    [bool]$Compression = $false,
    [bool]$Encryption = $false,
    [bool]$Filtering = $false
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
        Show-ErrorDialog -Message "Both source and backup paths must be specified."
        return
    }

    # Ensure SourcePath is a valid folder path (not a drive letter)
    if ($SourcePath -match '^[A-Z]:\\?$' -or -not (Test-Path $SourcePath -PathType Container)) {
        Show-ErrorDialog -Message "Invalid source path. Please specify a valid directory path (e.g., 'C:\Folder')."
        return
    }

    # Normalize the source and backup paths
    $SourcePath = $SourcePath.TrimEnd("\") + "\"
    $BackupPath = $BackupPath.TrimEnd("\") + "\"

    # Prevent backup if SourcePath and BackupPath are the same
    if ($SourcePath -ieq $BackupPath) {
        Show-ErrorDialog -Message "SourcePath and BackupPath cannot be the same. Please choose a different backup location."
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
    Show-SuccessDialog -Message "$BackupType Backup completed successfully."
    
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
        Show-ErrorDialog -Message "Both source and backup paths must be specified."
        return
    }

    # Ensure SourcePath is a single drive letter followed by a colon and nothing else
    if ($SourcePath -notmatch '^[A-Z]:$') {
        Show-ErrorDialog -Message "Invalid source path. Please specify a single drive letter followed by a colon (e.g., 'C:')."
        return
    }

    # Normalize the source and backup paths
    $SourcePath = $SourcePath.TrimEnd("\") + "\"
    $BackupPath = $BackupPath.TrimEnd("\") + "\"

    # Prevent backup if SourcePath and BackupPath are the same
    if ($SourcePath -ieq $BackupPath) {
        Show-ErrorDialog -Message "SourcePath and BackupPath cannot be the same. Please choose a different backup location."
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
    Show-SuccessDialog -Message "$BackupType Backup completed successfully."
    
}

# Restore Backup Function
function RestoreBackup {
    param (
        [string]$BackupLogFile,  # Path to the backup log file
        [string]$RestorePath     # Destination path for restoring files
    )

    # Validate input paths
    if ([string]::IsNullOrWhiteSpace($BackupLogFile) -or [string]::IsNullOrWhiteSpace($RestorePath)) {
        Show-ErrorDialog -Message "Both backup log file and restore paths must be specified."
        return
    }

    # Ensure backup log file exists
    if (-not (Test-Path $BackupLogFile -PathType Leaf)) {
        Show-ErrorDialog -Message "Backup log file does not exist: $BackupLogFile"
        return
    }

    # Ensure restore directory exists
    if (-not (Test-Path $RestorePath)) {
        Write-Host "Restore path does not exist. Creating directory..." -ForegroundColor Yellow
        New-Item -ItemType Directory -Path $RestorePath -Force
    }

    # Load the backup log file
    Write-Host "Loading backup log file: $BackupLogFile" -ForegroundColor Cyan
    $BackupLog = Get-Content $BackupLogFile | ConvertFrom-Json
    $BackupFolder = Split-Path -Path $BackupLogFile -Parent

    # Read the backup folder name from the log file
    $BackupFolderName = $BackupLog.BackupFolderName
    if (-not $BackupFolderName) {
        Show-ErrorDialog -Message "Backup folder name not found in log file: $BackupLogFile"
        return
    }

    $BackupFolderPath = Join-Path -Path $BackupFolder -ChildPath $BackupFolderName

    # Ensure the backup folder exists
    if (-not (Test-Path $BackupFolderPath -PathType Container)) {
        Show-ErrorDialog -Message "Backup folder does not exist: $BackupFolderPath"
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
            Show-ErrorDialog -Message "Failed to access or modify attributes of the backup folder: $_"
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
        Show-SuccessDialog -Message "Backup restored successfully to: $RestorePath"
    } catch {
        Show-ErrorDialog -Message "Failed to restore backup: $_"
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
            Show-ErrorDialog -Message "Failed to reapply hidden attribute: $_"
        }
    }
}

# Function to display a success dialog
function Show-SuccessDialog {
    param (
        [string]$Message
    )
    Add-Type -AssemblyName PresentationFramework
    [System.Windows.MessageBox]::Show($Message, "Success", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
}

# Function to display an error dialog
function Show-ErrorDialog {
    param (
        [string]$Message
    )
    Add-Type -AssemblyName PresentationFramework
    [System.Windows.MessageBox]::Show($Message, "Error", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Error) | Out-Null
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

# _____________________________________________________________

# ADDTIONAL FEATURES:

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
Add-Type -AssemblyName System.Windows.Forms

param (
    [string]`$RestorePath
)

if (-not `$RestorePath) {
    `$folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
    `$folderBrowser.Description = "Select the Restore Path"
    if (`$folderBrowser.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        `$RestorePath = `$folderBrowser.SelectedPath
    } else {
        Write-Host "Restore path selection was canceled." -ForegroundColor Red
        exit
    }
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

    # Convert the PowerShell script to an executable using PS2EXE
    $ps2exePath = "C:\PS2EXE-master\Module\ps2exe.ps1"
    & $ps2exePath -inputFile $RestoreScriptPath -outputFile ($RestoreScriptPath -replace ".ps1$", ".exe")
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