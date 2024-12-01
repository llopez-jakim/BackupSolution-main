do {
    # Display the main menu
    Clear-Host
    Write-Host "--Advanced Backup Solution--"
    Write-Host "1. Create Backup"
    Write-Host "2. Restore Backup"
    Write-Host "3. Schedule Backup"
    Write-Host "4. View Logs"
    Write-Host "5. Exit"

    # Get the user's choice
    $choice = [int](Read-Host "Enter your choice (1-5) =>")

    # Process the user's choice
    switch ($choice) {
        1 {
            do {
                Clear-Host
                Write-Host "-- Back Up Menu --"
                Write-Host "1. Full Back Up"
                Write-Host "2. Regular Back Up"
                Write-Host "3. Selective Back Up"
                Write-Host "4. Back to Main Menu"

                $choice1 = [int](Read-Host "Enter your choice (1-4) =>")

                switch ($choice1) {
                    1 {
                        Write-Host "Performing Full Back Up..."
                        # Add logic for full backup here
                    }

                    2 {
                        Write-Host "Performing Regular Back Up..."
                        # Add logic for regular backup here
                    }

                    3 {
                        $SourcePath = Read-Host "Enter the source path to back up files from (e.g., C:\Users\YourName\Documents)"
                        $BackupPath = Read-Host "Enter the backup destination path (e.g., D:\BackupFolder)"
                        $FileFilter = Read-Host "Enter the file type you want to filter (e.g., *.txt, *.docx, *.csv)"
                        $DaysAgo = [int](Read-Host "Enter the number of days for filtering files")

                        # Ensure the source and backup paths are valid
                        if (!(Test-Path -Path $SourcePath)) {
                            Write-Host "The source path does not exist. Please try again."
                            continue  # This keeps the user in the "Selective Back Up" menu
                        }

                        if (!(Test-Path -Path $BackupPath)) {
                            New-Item -ItemType Directory -Path $BackupPath | Out-Null
                            Write-Host "Created backup folder at: $BackupPath"
                        }

                        # File selection criteria
                        $CutoffDate = (Get-Date).AddDays(-$DaysAgo)

                        # Select files to backup
                        $FilesToBackup = Get-ChildItem -Path $SourcePath -Recurse -Filter $FileFilter |
                            Where-Object { $_.LastWriteTime -ge $CutoffDate }

                        if ($FilesToBackup.Count -eq 0) {
                            Write-Host "No files found to back up within the specified criteria."
                        } else {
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
                            Write-Host "Files have been backed up in your backup folder!"
                        }
                    }

                    4 {
                        Write-Host "Returning to Main Menu..."
                    }

                    default {
                        Write-Host "Invalid choice. Please try again."
                    }
                }
            } while ($choice1 -ne 4)
        }

        2 {
            Write-Host "Restoring Backup..."
            Read-Host "Press Enter to return to the main menu"
        }

        3 {
            Write-Host "Setting up Scheduled Backup..."
            Read-Host "Press Enter to return to the main menu"
        }

        4 {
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
