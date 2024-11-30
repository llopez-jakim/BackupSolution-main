# KALELLE-SELECTIVE-BACKUP
do {
    # Display the main menu
    Clear-Host
    Write-Host "Advanced Backup Solution"
    Write-Host "1. Create Backup"
    Write-Host "2. Restore Backup"
    Write-Host "3. Schedule Backup"
    Write-Host "4. View Logs"
    Write-Host "5. Exit"

    # Get the user's choice
    $choice = Read-Host "Enter your choice"

    # Process the user's choice
    switch ($choice) {
        1 {
            # Create Backup
            $SourcePath = "C:\Users\kal\OneDrive\Documents\HTML"
            $BackupPath = "C:\Users\kal\OneDrive\Documents\BackUp Folder"

            # Ensure the destination folder exists
            if (!(Test-Path -Path $BackupPath)){
                New-Item -ItemType Directory -Path $BackupPath | Out-Null
            }

            # File selection criteria
            $DaysAgo = 7
            $FileFilter = "*.txt"
            $CutoffDate = (Get-Date).AddDays(-$DaysAgo)

            # Get files that match the criteria
            $FilesToBackup = Get-ChildItem -Path $SourcePath -Recurse -Filter $FileFilter | 
                Where-Object { $_.LastWriteTime -ge $CutoffDate }

            foreach ($File in $FilesToBackup) {
                # Preserve the folder structure
                $RelativePath = $File.DirectoryName.Substring($SourcePath.Length).TrimStart("\")
                $Destination = Join-Path -Path $BackupPath -ChildPath $RelativePath

                # Ensure the sub-directory exists in the backup folder
                if (!(Test-Path -Path $Destination)) {
                    New-Item -ItemType Directory -Path $Destination | Out-Null
                }

                # Copy the file
                Copy-Item -Path $File.FullName -Destination $Destination -Force
                Write-Host "Backed up: $($File.FullName) to $Destination"
            }

            Write-Host "Selective Backup completed!"
            Read-Host "Press Enter to return to the main menu"
        }

        2 {
            # Placeholder for restoring backup
            Write-Host "Restoring Backup..."
            Read-Host "Press Enter to return to the main menu"
        }

        3 {
            # Placeholder for scheduling backup
            Write-Host "Setting up Scheduled Backup..."
            Read-Host "Press Enter to return to the main menu"
        }

        4 {
            # Placeholder for viewing logs
            Write-Host "Displaying Logs..."
            Read-Host "Press Enter to return to the main menu"
        }

        5 {
            Write-Host "Exiting Program"
        }

        default {
            Write-Host "Invalid choice, please try again."
            Read-Host "Press Enter to return to the main menu"
        }
    }
} while ($choice -ne 5)
