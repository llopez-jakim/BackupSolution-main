using System.Windows;

namespace BackupSolutionApp
{
    public partial class MainWindow : Window
    {
        public MainWindow()
        {
            InitializeComponent();
        }

        private void btnCreateBackup_Click(object sender, RoutedEventArgs e)
        {
            MessageBox.Show("Create Backup functionality");
        }

        private void btnRestoreBackup_Click(object sender, RoutedEventArgs e)
        {
            MessageBox.Show("Restore Backup functionality");
        }

        private void btnScheduleBackup_Click(object sender, RoutedEventArgs e)
        {
            MessageBox.Show("Schedule Backup functionality");
        }

        private void btnViewLogs_Click(object sender, RoutedEventArgs e)
        {
            MessageBox.Show("View Logs functionality");
        }

        private void btnExit_Click(object sender, RoutedEventArgs e)
        {
            this.Close();
        }
    }
}
