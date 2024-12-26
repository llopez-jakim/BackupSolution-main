# File Backup Function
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

# Function to display the main menu
function ShowMainMenu {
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
    Write-Host "----------------------------------------"
    Write-Host "-- File Backup Menu --" -ForegroundColor Yellow
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Return to Main Menu"
    Write-Host "----------------------------------------"
    return (Read-Host "Enter your choice")
}

function ShowDiskBackupMenu {
    Write-Host "----------------------------------------"
    Write-Host "-- Disk Backup Menu --" -ForegroundColor Yellow
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Return to Main Menu"
    Write-Host "----------------------------------------"
    return (Read-Host "Enter your choice")
}

function ShowOSBackupMenu {
    Write-Host "----------------------------------------"
    Write-Host "-- OS Backup Menu --" -ForegroundColor Yellow
    Write-Host "1. Backup OS"
    Write-Host "2. Return to Main Menu"
    Write-Host "----------------------------------------"
    return (Read-Host "Enter your choice")
}

#----------------------------------------User Management Features (Options/Settings) - JC dec 23 --------------------------------------------------------

# Function to display the main menu
function Show-MainMenu {
    Write-Host "1. Option 1"
    Write-Host "2. Option 2"
    Write-Host "3. Backup Management"
    Write-Host "4. Exit"
}

# Function to handle Backup Management
function Backup-Management {
    Write-Host "Backup Management Menu"
    Write-Host "1. Backup Scheduling"
    Write-Host "2. Compression"
    Write-Host "3. Encryption"
    Write-Host "4. File Age Management"
    Write-Host "5. File Filtering"
    Write-Host "6. Return to Main Menu"

    $choice = Read-Host "Enter your choice"
    switch ($choice) {
        "1" {
            Write-Host "Do you want to enable or disable backup scheduling?"
            $action = Read-Host "Enter 'enable' to enable or 'disable' to disable"

            if ($action -eq "enable") {
                Write-Host "Backup Scheduling"
                $schedule = Read-Host "Enter schedule (daily, weekly)"
                Write-Host "Schedule set to $schedule"

            # Define the backup script path
            $backupScriptPath = "C:\POWERSHELL\BackupSolution-main\BackupScript.ps1"

            # Create a scheduled task trigger based on the user input
            if ($schedule -eq "daily") {
                $trigger = New-ScheduledTaskTrigger -Daily -At 2am
            } elseif ($schedule -eq "weekly") {
                $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Monday -At 2am
            } else {
                Write-Host "Invalid schedule. Please enter 'daily' or 'weekly'."
            return
            }

            # Create the action to run the backup script
            $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-File "$backupScriptPath""

            # Register the scheduled task
            Register-ScheduledTask -Action $action -Trigger $trigger -TaskName "BackupTask" -Description "Automated backup task" -User "SYSTEM" -RunLevel Highest

            Write-Host "Scheduled backup task created successfully."
            } elseif ($action -eq "disable") {
                Unregister-ScheduledTask -TaskName "BackupTask" -Confirm:$false
                Write-Host "Scheduled backup task disabled successfully."
            } else {
                Write-Host "Invalid action. Please enter 'enable' or 'disable'."
            }
            }
        "2" {
            Write-Host "Compression Management"
            $compression = Read-Host "Enable compression? (yes/no)"
            if ($compression -eq "yes") {
            Write-Host "Compression enabled"
        
            # Define the source and destination paths
            $sourcePath = "C:\POWERSHELL\BackupSolution-main\BackupFolder"
            $destinationPath = "C:\POWERSHELL\BackupSolution-main\BackupFolder.zip"
        
            # Compress the backup folder
            Compress-Archive -Path $sourcePath -DestinationPath $destinationPath -Force
        
            Write-Host "Backup folder compressed successfully to $destinationPath"
            } else {
                Write-Host "Compression disabled"
            }
        }
        "3" {
            Write-Host "Encryption Management"
            $action = Read-Host "Do you want to enable or disable encryption? (enable/disable)"

            if ($action -eq "enable") {
            $password = Read-Host "Enter password for encryption" -AsSecureString
            Write-Host "Encryption enabled with password"

            # Define the source and destination paths
            $sourcePath = "C:\POWERSHELL\BackupSolution-main\BackupFolder"
            $destinationPath = "C:\POWERSHELL\BackupSolution-main\BackupFolderEncrypted.zip"

            # Compress and encrypt the backup folder
            Compress-Archive -Path $sourcePath -DestinationPath $destinationPath -Force

            # Encrypt the compressed file
            $encryptedFile = "$destinationPath.encrypted"
            $passwordBytes = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($password)
            $passwordString = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordBytes)
            $passwordKey = ConvertTo-SecureString -String $passwordString -AsPlainText -Force

            $aes = New-Object System.Security.Cryptography.AesManaged
            $aes.Key = [System.Text.Encoding]::UTF8.GetBytes($passwordKey)
            $aes.IV = New-Object byte[] 16
            $aes.Mode = [System.Security.Cryptography.CipherMode]::CBC

            $encryptor = $aes.CreateEncryptor()
            $inputFile = [System.IO.File]::OpenRead($destinationPath)
            $outputFile = [System.IO.File]::OpenWrite($encryptedFile)

            $cryptoStream = New-Object System.Security.Cryptography.CryptoStream($outputFile, $encryptor, [System.Security.Cryptography.CryptoStreamMode]::Write)
            $inputFile.CopyTo($cryptoStream)
            $cryptoStream.Close()
            $inputFile.Close()
            $outputFile.Close()

            Remove-Item -Path $destinationPath -Force
            Write-Host "Backup folder encrypted successfully to $encryptedFile"
            } elseif ($action -eq "disable") {
            Write-Host "Encryption disabled"
            } else {
            Write-Host "Invalid action. Please enter 'enable' or 'disable'."
            }
        }
        "4" {
            Write-Host "File Age Management"
            $action = Read-Host "Do you want to enable or disable file age management? (enable/disable)"
            
            if ($action -eq "enable") {
            $fileAge = Read-Host "Enter the age limit for files to delete (in days)"
            Write-Host "Deleting files older than $fileAge days"

            # Define the path where files need to be managed
            $path = Read-Host "Enter the path to manage files (e.g., C:\MyFiles)"
            
            # Get the current date
            $currentDate = Get-Date

            # Get all files older than the specified age
            $filesToDelete = Get-ChildItem -Path $path -Recurse | Where-Object {
                ($currentDate - $_.LastWriteTime).Days -gt $fileAge
            }

            # Delete the files
            foreach ($file in $filesToDelete) {
                try {
                Remove-Item -Path $file.FullName -Force
                Write-Host "Deleted file: $($file.FullName)" -ForegroundColor Green
                } catch {
                Write-Host "Failed to delete file: $($file.FullName). Error: $_" -ForegroundColor Red
                }
            }

            Write-Host "File age management completed. Deleted $($filesToDelete.Count) files." -ForegroundColor Green
            } elseif ($action -eq "disable") {
            Write-Host "File age management disabled."
            } else {
            Write-Host "Invalid action. Please enter 'enable' or 'disable'."
            }
        }
        "5" {
            Write-Host "File Filtering"
            $action = Read-Host "Do you want to enable or disable file filtering? (enable/disable)"
            
            if ($action -eq "enable") {
            $fileTypes = Read-Host "Enter file types to backup (e.g., .txt, .docx, .pdf)"
            $backupDays = Read-Host "Enter days for backup"
            Write-Host "Filtering files of types $fileTypes modified in the last $backupDays days"

            # Define the source and destination paths
            $sourcePath = Read-Host "Enter the source path (e.g., C:\MyFiles)"
            $backupPath = Read-Host "Enter the backup path (e.g., D:\Backups)"
            
            # Ensure backup directory exists
            if (-not (Test-Path $backupPath)) {
                Write-Host "Backup path does not exist. Creating directory..." -ForegroundColor Yellow
                New-Item -ItemType Directory -Path $backupPath -Force
            }

            # Get the current date
            $currentDate = Get-Date

            # Get all files of specified types modified in the last specified days
            $fileTypesArray = $fileTypes -split ",\s*"
            $itemsToBackup = Get-ChildItem -Path $sourcePath -Recurse -Force | Where-Object {
                ($fileTypesArray -contains $_.Extension) -and (($currentDate - $_.LastWriteTime).Days -le $backupDays)
            }

            # Perform the backup
            $itemsBackedUp = @()
            foreach ($item in $itemsToBackup) {
                $relativePath = $item.FullName.Substring($sourcePath.Length).TrimStart("\")
                $destination = Join-Path -Path $backupPath -ChildPath $relativePath

                if ($item.PSIsContainer) {
                if (-not (Test-Path $destination)) {
                    New-Item -ItemType Directory -Path $destination -Force
                    Write-Host "Created folder: $relativePath" -ForegroundColor Cyan
                }
                } else {
                try {
                    Copy-Item -Path $item.FullName -Destination $destination -Force
                    Write-Host "Successfully backed up file: $($item.Name)" -ForegroundColor Green
                    $itemsBackedUp += $relativePath
                } catch {
                    Write-Host "Failed to back up $($item.Name): $_" -ForegroundColor Red
                }
                }
            }

            # Update the log file for the file filtering backup
            $backupLogFile = Join-Path -Path $backupPath -ChildPath "File_Filtering_Backup_Log.json"
            $newBackupLog = @{
                "BackupType"     = "File Filtering"
                "LastBackupTime" = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
                "ItemsBackedUp"  = $itemsBackedUp
            }

            $newBackupLog | ConvertTo-Json -Depth 3 | Set-Content -Path $backupLogFile

            Write-Host "File Filtering Backup completed successfully." -ForegroundColor Green
            } elseif ($action -eq "disable") {
            Write-Host "File filtering disabled."
            } else {
            Write-Host "Invalid action. Please enter 'enable' or 'disable'."
            }
        }
        "6" {
            Write-Host "Returning to Main Menu"
        }
        default {
            Write-Host "Invalid choice, please try again."
        }
    }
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
                                4 { $returnToMainMenu = $true }
                                default {
                                    Write-Host "Invalid choice. Returning to File Backup Menu." -ForegroundColor Red
                                }
                            }
                        } while (-not $returnToMainMenu)
                    }
                    2 {
                        # Disk Backup Menu
                        do {
                            $subChoice = ShowDiskBackupMenu
                            switch ($subChoice) {
                                1 { Write-Host "Disk Full Backup process initiated..." }
                                2 { Write-Host "Incremental disk backup process initiated..." }
                                3 { Write-Host "Differential disk backup process initiated..." }
                                4 { $returnToMainMenu = $true }
                                default { Write-Host "Invalid choice. Returning to Disk Backup Menu." -ForegroundColor Red }
                            }
                        } while (-not $returnToMainMenu)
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
                                2 { $returnToMainMenu = $true }
                                default {
                                    Write-Host "Invalid choice. Returning to OS Backup Menu." -ForegroundColor Red
                                }
                            }
                        } while (-not $returnToMainMenu)
                    }
                    4 { $returnToMainMenu = $true }
                    default { Write-Host "Invalid choice. Returning to Backup Menu." -ForegroundColor Red }
                }
            } while (-not $returnToMainMenu)
        }

        2 {
            # Restore Backup logic
            Write-Host "Restore Backup functionality is not yet implemented." -ForegroundColor Yellow
        }

        3 {
            # Options logic
            while ($true) {
                Show-MainMenu
                $mainChoice = Read-Host "Enter your choice"
                switch ($mainChoice) {
                    "1" {
                        Write-Host "You selected Option 1"
                        # Add functionality for Option 1
                    }
                    "2" {
                        Write-Host "You selected Option 2"
                        # Add functionality for Option 2
                    }
                    "3" {
                        Backup-Management
                    }
                    "4" {
                        Write-Host "Returning to Main Menu."
                        break
                    }
                    default {
                        Write-Host "Invalid choice, please try again."
                    }
                }
            }
        }

        4 {
            # View Logs logic
            Write-Host "View Logs functionality is not yet implemented." -ForegroundColor Yellow
        }

        5 {
            # Exit
            Write-Host "Exiting Advanced Backup Solution. Goodbye!" -ForegroundColor Green
            break
        }

        default {
            Write-Host "Invalid choice. Please select a valid option." -ForegroundColor Red
        }
    }

} while ($choice -ne 5)
