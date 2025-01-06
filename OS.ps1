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

<<<<<<< HEAD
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
=======
# Main menu logic   
Test-Administrator
>>>>>>> origin/jakim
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

        } # end of restore 

        3 {
            # Options logic
<<<<<<< HEAD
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
=======
            Write-Host "Options functionality is not yet implemented." -ForegroundColor Yellow
            PauseForUser
        } # end of options 
>>>>>>> origin/jakim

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