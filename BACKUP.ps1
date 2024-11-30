#NEWB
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
            Write-Host "Starting Backup..."
            Read-Host "Press Enter to return to the main menu"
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
            Write-Host "Exiting Program"; break
        }
        default {
            Write-Host "Invalid choice, please try again."
            Read-Host "Press Enter to return to the main menu"
        }
    }
} while ($choice -ne 5)
