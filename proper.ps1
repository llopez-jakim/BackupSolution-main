# Main Menu
function ShowMainMenu {
    Clear-Host
    Write-Host "----------------------------------------"
    Write-Host "Backup Script Main Menu"
    Write-Host "----------------------------------------"
    Write-Host "1. File Backup"
    Write-Host "2. Disk Backup"
    Write-Host "3. OS Backup"
    Write-Host "4. Exit"
    Write-Host "----------------------------------------"
}

# Function to get user choice with input validation
function GetUserChoice {
    $choice = Read-Host "Select an option (1-4)"
    return $choice
}

# File Backup Menu
function ShowFileBackupMenu {
    Clear-Host
    Write-Host "--[FILE BACKUP SCRIPT MENU]--"
    Write-Host "1. Backup Files"
    Write-Host "2. Back to Main Menu"
    $subChoice = Read-Host "Select an option (1-2)"
    return $subChoice
}

# Disk Backup Menu
function ShowDiskBackupMenu {
    Clear-Host
    Write-Host "--[DISK BACKUP SCRIPT MENU]--"
    Write-Host "1. Full Backup"
    Write-Host "2. Incremental Backup"
    Write-Host "3. Differential Backup"
    Write-Host "4. Back to Main Menu"
    $subChoice = Read-Host "Select an option (1-4)"
    return $subChoice
}

# OS Backup Menu
function ShowOSBackupMenu {
    Clear-Host
    Write-Host "--[OS BACKUP SCRIPT MENU]--"
    Write-Host "1. Create System Image"
    Write-Host "2. Back to Main Menu"
    $subChoice = Read-Host "Select an option (1-2)"
    return $subChoice
}

# Main menu logic
do {
    ShowMainMenu
    $choice = GetUserChoice

    switch ($choice) {
        1 {  # File Backup
            $returnToMainMenu = $false

            do {
                $subChoice = ShowFileBackupMenu
                switch ($subChoice) {
                    1 { 
                        Write-Host "File Backup process initiated..."
                        # Perform the file backup logic here
                    }
                    2 { 
                        $returnToMainMenu = $true
                    }
                    default { 
                        Write-Host "Invalid choice. Please select 1 or 2." -ForegroundColor Red 
                    }
                }

                # Ask if the user wants to perform another file backup
                if ($subChoice -eq 1) {
                    $continue = Read-Host "Do you want to perform another file backup? (y/n)"
                    $continue = $continue.ToLower()

                    if ($continue -eq 'y') {
                        continue
                    } elseif ($continue -eq 'n') {
                        $returnToMainMenu = $true
                    } else {
                        Write-Host "Invalid choice." -ForegroundColor Red
                    }
                }

            } while (-not $returnToMainMenu)
        }

        2 {  # Disk Backup
            $returnToMainMenu = $false

            do {
                $subChoice = ShowDiskBackupMenu
                switch ($subChoice) {
                    1 { Write-Host "Disk Full Backup process initiated..." }
                    2 { Write-Host "Incremental disk backup process initiated..." }
                    3 { Write-Host "Differential disk backup process initiated..." }
                    4 { 
                        $returnToMainMenu = $true
                    }
                    default { Write-Host "Invalid choice. Please select 1-4." -ForegroundColor Red }
                }

                # Ask if the user wants to perform another disk backup
                if ($subChoice -ne 4) {
                    $continue = Read-Host "Do you want to perform another disk backup? (y/n)"
                    $continue = $continue.ToLower()

                    if ($continue -eq 'y') {
                        continue
                    } elseif ($continue -eq 'n') {
                        $returnToMainMenu = $true
                    } else {
                        Write-Host "Invalid choice." -ForegroundColor Red
                    }
                }

            } while (-not $returnToMainMenu)
        }

        3 {  # OS Backup
            $returnToMainMenu = $false

            do {
                $subChoice = ShowOSBackupMenu
                switch ($subChoice) {
                    1 { Write-Host "Creating System Image..." }
                    2 { 
                        $returnToMainMenu = $true
                    }
                    default { Write-Host "Invalid choice. Please select 1 or 2." -ForegroundColor Red }
                }

                # Ask if the user wants to perform another OS backup
                if ($subChoice -eq 1) {
                    $continue = Read-Host "Do you want to perform another OS backup? (y/n)"
                    $continue = $continue.ToLower()

                    if ($continue -eq 'y') {
                        continue
                    } elseif ($continue -eq 'n') {
                        $returnToMainMenu = $true
                    } else {
                        Write-Host "Invalid choice." -ForegroundColor Red
                    }
                }

            } while (-not $returnToMainMenu)
        }

        4 {  # Exit
            Write-Host "Exiting the backup script..."
            break
        }

        default {
            Write-Host "Invalid choice. Please select a valid option (1-4)." -ForegroundColor Red
        }
    }

} while ($choice -ne 4)
