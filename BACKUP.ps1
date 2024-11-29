Write-Host "Advanced Backup Solution"
Write-Host "1. Create Backup"
Write-Host "2. Restore Backup"
Write-Host "3. Schedule Backup"
Write-Host "4. View Logs"
Write-Host "5. Exit"

$choice = Read-Host "Enter your choice"

switch ($choice) {
    1 { Write-Host "Starting Backup..." }
    2 { Write-Host "Restoring Backup..." }
    3 { Write-Host "Setting up Scheduled Backup..." }
    4 { Write-Host "Displaying Logs..." }
    5 { Write-Host "Exiting Program"; exit }
    default { Write-Host "Invalid choice, please try again." }
}
