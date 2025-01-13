[void][System.Reflection.Assembly]::LoadWithPartialName('presentationframework')

# Place xaml code from visual studio in here string (in the blank line between @ symbols)
$input = @'
<Window x:Class="SyncSecure.MainWindow"
        xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Backup Tool" Height="400" Width="600" Background="White" ResizeMode="NoResize">
    <Grid>
        <Grid.ColumnDefinitions>
            <ColumnDefinition Width="78*"/>
            <ColumnDefinition Width="155*"/>
            <ColumnDefinition Width="367*"/>
        </Grid.ColumnDefinitions>
        <Grid.RowDefinitions>
            <RowDefinition Height="11*"/>
            <RowDefinition Height="373*"/>
        </Grid.RowDefinitions>
        <!-- Main Menu -->
        <Grid x:Name="MainMenu" Visibility="Visible" Grid.RowSpan="2" Grid.ColumnSpan="3">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="49*"/>
                <ColumnDefinition Width="71*"/>
            </Grid.ColumnDefinitions>
            <Image x:Name="LowerLeftBorderMW" HorizontalAlignment="Left" Height="172" Margin="0,212,0,0" VerticalAlignment="Top" Width="421" Source="/Image/BRD2.png" Grid.ColumnSpan="2"/>
            <Image x:Name="UpperRightBorderMW" HorizontalAlignment="Left" Height="172" Margin="46,0,0,0" VerticalAlignment="Top" Width="421" Source="/Image/BRD1.png" Grid.Column="1"/>
            <Image x:Name="ShadowDownMW" HorizontalAlignment="Left" Width="590" Height="172" VerticalAlignment="Top" Source="/Image/SHAD2.png" Stretch="Fill" Margin="10,202,0,0" Grid.ColumnSpan="2" Opacity="0.8"/>
            <Image x:Name="ShadowUpMW" HorizontalAlignment="Left" Width="590" Height="172" VerticalAlignment="Top" Source="/Image/SHAD1.png" Stretch="Fill" Grid.ColumnSpan="2" Margin="7,-9,0,0" Opacity="0.7"/>

            <StackPanel HorizontalAlignment="Left" VerticalAlignment="Top" Margin="170,30,0,0"/>

            <Grid HorizontalAlignment="Left" VerticalAlignment="Center" Grid.ColumnSpan="2" Margin="52,0,0,0">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto" />
                    <ColumnDefinition Width="30" />
                    <ColumnDefinition Width="Auto" />
                    <ColumnDefinition Width="30" />
                    <ColumnDefinition Width="Auto" />
                    <ColumnDefinition Width="30" />
                    <ColumnDefinition Width="Auto" />
                </Grid.ColumnDefinitions>

                <!-- Create Backup Button -->
                <StackPanel Grid.Column="0" Orientation="Vertical" HorizontalAlignment="Center">
                    <Button x:Name="CreateBackupButton" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="CreateBackupButton_Click" Cursor="Hand">
                        <Button.Template>
                            <ControlTemplate>
                                <Grid>
                                    <Image Source="Image/Create_backup_icon.png" Width="100" Height="100" />
                                </Grid>
                            </ControlTemplate>
                        </Button.Template>
                        <Button.Style>
                            <Style TargetType="Button">
                                <Setter Property="Opacity" Value="1"/>
                                <Style.Triggers>
                                    <Trigger Property="IsMouseOver" Value="True">
                                        <Setter Property="Opacity" Value="0.6"/>
                                    </Trigger>
                                </Style.Triggers>
                            </Style>
                        </Button.Style>
                    </Button>
                    <TextBlock Text="CREATE BACKUP" FontSize="12" HorizontalAlignment="Center" Margin="0,5,0,0" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" />
                </StackPanel>



                <!-- Restore Backup Button -->
                <StackPanel Grid.Column="2" Orientation="Vertical" HorizontalAlignment="Center">
                    <Button x:Name="RestoreBackupButton" Width="100" Height="100" Background="Transparent" BorderThickness="0" Cursor="Hand" Click="RestoreBackupButton_Click">
                        <Button.Template>
                            <ControlTemplate>
                                <Grid>
                                    <Image Source="Image/Restore_backup_icon.png" Width="100" Height="100" />
                                </Grid>
                            </ControlTemplate>
                        </Button.Template>
                        <Button.Style>
                            <Style TargetType="Button">
                                <Setter Property="Opacity" Value="1"/>
                                <Style.Triggers>
                                    <Trigger Property="IsMouseOver" Value="True">
                                        <Setter Property="Opacity" Value="0.6"/>
                                    </Trigger>
                                </Style.Triggers>
                            </Style>
                        </Button.Style>
                    </Button>
                    <TextBlock Text="RESTORE BACKUP" FontSize="12" HorizontalAlignment="Center" Margin="0,5,0,0" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" />
                </StackPanel>

                <!-- Options Button -->
                <StackPanel Grid.Column="4" Orientation="Vertical" HorizontalAlignment="Center">
                    <Button x:Name="OptionsButton" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="OptionsButton_Click" Cursor="Hand">
                        <Button.Template>
                            <ControlTemplate>
                                <Grid>
                                    <Image Source="Image/Options_icon.png" Width="100" Height="100" />
                                </Grid>
                            </ControlTemplate>
                        </Button.Template>
                        <Button.Style>
                            <Style TargetType="Button">
                                <Setter Property="Opacity" Value="1"/>
                                <Style.Triggers>
                                    <Trigger Property="IsMouseOver" Value="True">
                                        <Setter Property="Opacity" Value="0.6"/>
                                    </Trigger>
                                </Style.Triggers>
                            </Style>
                        </Button.Style>
                    </Button>
                    <TextBlock Text="OPTION" FontSize="12" HorizontalAlignment="Center" Margin="0,5,0,0" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" />
                </StackPanel>

                <!-- View Log Button -->
                <StackPanel Grid.Column="6" Orientation="Vertical" HorizontalAlignment="Center">
                    <Button x:Name="ViewLogButton" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="ViewLogButton_Click" Cursor="Hand">
                        <Button.Template>
                            <ControlTemplate>
                                <Grid>
                                    <Image Source="Image/View_log_icon.png" Width="100" Height="100" />
                                </Grid>
                            </ControlTemplate>
                        </Button.Template>
                        <Button.Style>
                            <Style TargetType="Button">
                                <Setter Property="Opacity" Value="1"/>
                                <Style.Triggers>
                                    <Trigger Property="IsMouseOver" Value="True">
                                        <Setter Property="Opacity" Value="0.6"/>
                                    </Trigger>
                                </Style.Triggers>
                            </Style>
                        </Button.Style>
                    </Button>
                    <TextBlock Text="VIEW LOG" FontSize="12" HorizontalAlignment="Center" Margin="0,5,0,0" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" />
                </StackPanel>
            </Grid>
            <Image HorizontalAlignment="Left" Height="50" Margin="10,10,0,0" VerticalAlignment="Top" Width="155" Source="/Image/MainLogo.png"/>
        </Grid>

        <!-- Options Panel -->

        <!-- Create Backup Panel -->
        <Grid x:Name="CreateBackupPanel" Visibility="Collapsed" Background="White" Grid.RowSpan="2" Grid.ColumnSpan="3">
            <Grid.RowDefinitions>
                <RowDefinition Height="73*"/>
                <RowDefinition Height="23*"/>
            </Grid.RowDefinitions>

            <Image x:Name="CornerCBP1" HorizontalAlignment="Left" Height="172" Margin="0,212,0,0" VerticalAlignment="Top" Width="421" Source="/Image/BRD2.png" Grid.RowSpan="2"/>
            <Image x:Name="ShadowCBP1" HorizontalAlignment="Left" Width="590" Height="172" VerticalAlignment="Top" Source="/Image/SHAD1.png" Stretch="Fill" Margin="7,-9,0,0" Opacity="0.7"/>
            <Image x:Name="MainLogoCBP" HorizontalAlignment="Left" Height="50" Margin="10,10,0,0" VerticalAlignment="Top" Width="155" Source="/Image/MainLogo.png"/>
            <Grid VerticalAlignment="Top">
                <TextBlock Text="CREATE BACKUP" FontSize="16" Margin="431,30,0,20" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" HorizontalAlignment="Left" Width="81" />
                <Image Source="Image/Create_backup_icon.png" Margin="517,6,0,0" HorizontalAlignment="Left" Width="62" />

            </Grid>

            <!-- Other elements inside CreateBackupPanel -->

            <!-- File Backup Button inside CreateBackupPanel -->
            <StackPanel Orientation="Vertical" Margin="0,170,400,0" HorizontalAlignment="Right" Width="100" Grid.RowSpan="2" >
                <Button x:Name="FileBackupButton" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="FileBackupButton_Click" Cursor="Hand">
                    <Button.Template>
                        <ControlTemplate>
                            <Grid>
                                <Image Source="Image/File_backup_icon.png" Width="100" Height="100" />
                            </Grid>
                        </ControlTemplate>
                    </Button.Template>
                    <Button.Style>
                        <Style TargetType="{x:Type Button}">
                            <Setter Property="Opacity" Value="1"/>
                            <Style.Triggers>
                                <Trigger Property="IsMouseOver" Value="True">
                                    <Setter Property="Opacity" Value="0.6"/>
                                </Trigger>
                            </Style.Triggers>
                        </Style>
                    </Button.Style>
                </Button>
                <TextBlock Text="FILE BACKUP" FontSize="12" HorizontalAlignment="Center" Margin="0,5,0,0" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" />
            </StackPanel>

            <!-- Disk Backup Button inside CreateBackupPanel -->
            <StackPanel Orientation="Vertical" Margin="0,170,250,0" HorizontalAlignment="Right" Width="100" Grid.RowSpan="2" >
                <Button x:Name="DiskBackupButton" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="DiskBackupButton_Click" Cursor="Hand">
                    <Button.Template>
                        <ControlTemplate>
                            <Grid>
                                <Image Source="Image/Disk_backup_icon.png" Width="100" Height="100" />
                            </Grid>
                        </ControlTemplate>
                    </Button.Template>
                    <Button.Style>
                        <Style TargetType="{x:Type Button}">
                            <Setter Property="Opacity" Value="1"/>
                            <Style.Triggers>
                                <Trigger Property="IsMouseOver" Value="True">
                                    <Setter Property="Opacity" Value="0.6"/>
                                </Trigger>
                            </Style.Triggers>
                        </Style>
                    </Button.Style>
                </Button>
                <TextBlock Text="DISK BACKUP" FontSize="12" HorizontalAlignment="Center" Margin="0,5,0,0" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" />
            </StackPanel>

            <!-- OS Backup Button inside CreateBackupPanel -->
            <StackPanel Orientation="Vertical" Margin="0,170,100,0" Grid.RowSpan="2" HorizontalAlignment="Right" Width="100" >
                <Button x:Name="OSBackupButton" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="OSBackupButton_Click" Cursor="Hand">
                    <Button.Template>
                        <ControlTemplate>
                            <Grid>
                                <Image Source="Image/Os_backup_icon.png" Width="100" Height="100" />
                            </Grid>
                        </ControlTemplate>
                    </Button.Template>
                    <Button.Style>
                        <Style TargetType="{x:Type Button}">
                            <Setter Property="Opacity" Value="1"/>
                            <Style.Triggers>
                                <Trigger Property="IsMouseOver" Value="True">
                                    <Setter Property="Opacity" Value="0.6"/>
                                </Trigger>
                            </Style.Triggers>
                        </Style>
                    </Button.Style>
                </Button>
                <TextBlock Text="OS BACKUP" FontSize="12" HorizontalAlignment="Center" Margin="0,5,0,0" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" />
            </StackPanel>

            <TextBlock Text="SELECT BACKUP TYPE:" FontSize="20" HorizontalAlignment="Left" Margin="233,120,0,136" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" RenderTransformOrigin="0.693,0.508" />


            <Button Content="Back" HorizontalAlignment="Left" VerticalAlignment="Bottom" Width="64" Height="26" Margin="500,0,0,20" 
            Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="2,2,2,2" 
            Cursor="Hand" Click="BackButton_Click" Grid.Row="1" />



        </Grid>

        <!-- Restore Backup Panel -->
        <Grid x:Name="RestoreBackupPanel" Visibility="Collapsed" Background="White" Grid.RowSpan="2" Grid.ColumnSpan="3">
            <Grid.RowDefinitions>
                <RowDefinition Height="73*"/>
                <RowDefinition Height="23*"/>
            </Grid.RowDefinitions>
            <Image x:Name="CornerRestore" HorizontalAlignment="Left" Height="172" Margin="0,212,0,0" VerticalAlignment="Top" Width="421" Source="/Image/BRD2.png" Grid.RowSpan="2"/>
            <Image x:Name="ShadowRestore" HorizontalAlignment="Left" Width="590" Height="172" VerticalAlignment="Top" Source="/Image/SHAD1.png" Stretch="Fill" Margin="7,-9,0,0" Opacity="0.7"/>
            <Image x:Name="MainLogoRestore" HorizontalAlignment="Left" Height="50" Margin="10,10,0,0" VerticalAlignment="Top" Width="155" Source="/Image/MainLogo.png"/>
            <Grid VerticalAlignment="Top">
                <TextBlock x:Name="Restore" Text="RESTORE" FontSize="16" Margin="460,30,0,20" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" HorizontalAlignment="Left" Width="81" />
                <Image Source="/Image/Restore_backup_icon.png" Margin="517,6,0,0" HorizontalAlignment="Left" Width="62" />

            </Grid>

            <Button Content="Back" HorizontalAlignment="Left" VerticalAlignment="Bottom" Width="64" Height="26" Margin="500,0,0,20" 
            Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="2,2,2,2" 
            Cursor="Hand" Click="RestorefileButton_Click" Grid.Row="1" />
            <TextBlock x:Name="Restore_Copy" Text="BACKUP LOG FILE" FontSize="16" Margin="98,113,0,0" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" HorizontalAlignment="Left" Width="169" TextAlignment="Center" VerticalAlignment="Top" />
            <TextBlock x:Name="Restore_Copy1" Text="RESTORE PATH" FontSize="16" Margin="348,113,0,0" FontFamily="Bahnschrift SemiBold Condensed" Foreground="#FF7C4A97" FontWeight="Bold" HorizontalAlignment="Left" Width="169" TextAlignment="Center" VerticalAlignment="Top" />
            <TextBox TextWrapping="Wrap" TextChanged="TextBox_TextChanged" Margin="321,137,56,24" Text=""/>
            <TextBox TextWrapping="Wrap" TextChanged="TextBox_TextChanged" Margin="69,137,308,24" Text=""/>
            <Button Content="Select" HorizontalAlignment="Left" VerticalAlignment="Bottom" Width="64" Height="26" Margin="145,0,0,78" 
                Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="2,2,2,2" 
                Cursor="Hand" RenderTransformOrigin="0.537,0.731" Grid.RowSpan="2" Click="Button_Click_5" />
            <Button Content="Select" HorizontalAlignment="Left" VerticalAlignment="Bottom" Width="64" Height="26" Margin="409,0,0,78" 
                Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="2,2,2,2" 
                Cursor="Hand" RenderTransformOrigin="0.537,0.731" Grid.RowSpan="2" Click="Button_Click_6" />

        </Grid>

        <!-- Option Main Panel -->
        <Grid x:Name="OptionsPanel" Visibility="Collapsed" Grid.RowSpan="2" Grid.ColumnSpan="3" Margin="2,2,-2,-2">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="49*"/>
                <ColumnDefinition Width="251*"/>
            </Grid.ColumnDefinitions>


            <!-- Option Settings -->
            <Image HorizontalAlignment="Left" Height="384" VerticalAlignment="Top" Width="410" Source="/Image/SHADW.png" Stretch="Fill" Grid.ColumnSpan="2" Margin="-1,-2,0,0"/>
            <StackPanel HorizontalAlignment="Left" VerticalAlignment="Center" Grid.Column="1" Margin="152,0,0,0">
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Center"/>
            </StackPanel>

            <!-- Navigation Buttons -->

            <Button x:Name="BackUpScheduling" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_BackupScheduling_Click" Cursor="Hand" Margin="-3,33,1,251">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File Scheduling.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="Compression" Width="100" Height="100" Background="Transparent" BorderThickness="0"  Cursor="Hand" Margin="-3,157,1,127">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File compression.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="Encryption" Width="100" Height="100" Background="Transparent" BorderThickness="0" Cursor="Hand" Margin="-3,214,1,70">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File Encryption.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="FileAging" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_FileAging_Click" Cursor="Hand" Margin="-3,91,0,193" HorizontalAlignment="Left">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File aging.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="Filtering" Width="100" Height="100" Background="Transparent" BorderThickness="0"  Cursor="Hand" Margin="-3,276,1,8">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/Filtering.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <!-- Labels and Icons -->
            <TextBlock x:Name="OPTION" FontSize="15" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Grid.ColumnSpan="2" Margin="44,24,0,0" Text="   OPTION" HorizontalAlignment="Left" VerticalAlignment="Top" Width="65"/>
            <Image HorizontalAlignment="Left" Height="35" Margin="13,9,0,0" VerticalAlignment="Top" Width="39" Source="/Image/Options_icon.png"/>
            <TextBlock x:Name="BackUpSchedulingT" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="84,80,0,0" FontSize="13" Grid.ColumnSpan="2" HorizontalAlignment="Left" VerticalAlignment="Top" Width="101"><Run Language="en-ph" Text="   "/><Run Text="BACKUP SCHEDULING"/></TextBlock>
            <TextBlock x:Name="File_AgingT" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="89,138,0,0" Grid.ColumnSpan="2" HorizontalAlignment="Left" VerticalAlignment="Top" Width="112"><Run Text="  "/><Run Language="en-ph" Text=" "/><Run Text="FILE AGING   "/></TextBlock>
            <TextBlock x:Name="CompressionT" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="82,199,0,0" Text="      COMPRESSION   " HorizontalAlignment="Left" VerticalAlignment="Top" Width="103" Grid.ColumnSpan="2"/>
            <TextBlock x:Name="EncryptionT" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Grid.ColumnSpan="2" Margin="87,258,0,0" Text="    ENCRYPTION   " HorizontalAlignment="Left" VerticalAlignment="Top"/>
            <TextBlock x:Name="FilteringT" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="82,318,0,0" HorizontalAlignment="Left" VerticalAlignment="Top" Text="      FILTERING    " Grid.ColumnSpan="2"/>

            <!-- Checkboxes -->
            <CheckBox x:Name="CompressionCB" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="6,214,0,0" VerticalAlignment="Top" Width="18" Grid.Column="1" IsChecked="False" IsEnabled="False"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="29,215,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Enable"/></TextBlock>
            <CheckBox x:Name="EncryptionCB" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="6,274,0,0" VerticalAlignment="Top" Width="18" RenderTransformOrigin="-0.274,0.593" Grid.Column="1" IsChecked="False" IsEnabled="False"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="30,275,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Enable"/></TextBlock>
            <CheckBox x:Name="FilteringCB" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="6,336,0,0" VerticalAlignment="Top" Width="18" Grid.Column="1" IsChecked="False" IsEnabled="False"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="30,337,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Enable"/></TextBlock>

            <!-- Dividers -->
            <Rectangle Grid.ColumnSpan="2" HorizontalAlignment="Left" Height="1" Margin="10,47,0,0" Stroke="#7C4A97" VerticalAlignment="Top" Width="170" RenderTransformOrigin="0.5,0.5">
                <Rectangle.RenderTransform>
                    <TransformGroup>
                        <ScaleTransform ScaleY="-1"/>
                        <SkewTransform/>
                        <RotateTransform/>
                        <TranslateTransform/>
                    </TransformGroup>
                </Rectangle.RenderTransform>
            </Rectangle>
            <Rectangle HorizontalAlignment="Left" Height="1" Margin="110,48,0,0" Stroke="#7C4A97" VerticalAlignment="Top" Width="376" RenderTransformOrigin="0.5,0.5" Grid.Column="1">
                <Rectangle.RenderTransform>
                    <TransformGroup>
                        <ScaleTransform ScaleY="1"/>
                        <SkewTransform/>
                        <RotateTransform/>
                        <TranslateTransform/>
                    </TransformGroup>
                </Rectangle.RenderTransform>
            </Rectangle>

            <TextBlock Text="Please select your preferred backup option." Margin="171,187,63,139" Grid.Column="1" FontFamily="Bahnschrift SemiBold SemiCondensed" FontSize="15" Foreground="#FFC3BABA"/>
            <Image x:Name="Logo" HorizontalAlignment="Left" Height="45" Margin="360,3,0,0" VerticalAlignment="Top" Width="126" Source="/Image/logoR.png" RenderTransformOrigin="10.656,0.575" Grid.Column="1" Stretch="Fill"/>

            <!-- Action Buttons -->
            <Button Content="BACK" HorizontalAlignment="Right" VerticalAlignment="Bottom" Width="58" Height="15" Margin="0,0,21,11" 
     Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="0.6,0.6,0.6,0.6" 
     Cursor="Hand" Click="BackButton_Click" Grid.Column="1" FontSize="11" FontFamily="Bahnschrift SemiBold Condensed" RenderTransformOrigin="0.5,1.01" />
        </Grid>


        <!-- Option Backup Scheduling Panel -->
        <Grid x:Name="BackupSchedulingPanel" Visibility="Collapsed" Grid.RowSpan="2" Grid.ColumnSpan="3" Margin="2,2,-2,-2">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="49*"/>
                <ColumnDefinition Width="251*"/>
            </Grid.ColumnDefinitions>


            <!-- Option Settings -->
            <Image HorizontalAlignment="Left" Height="384" VerticalAlignment="Top" Width="410" Source="/Image/SHADW.png" Stretch="Fill" Grid.ColumnSpan="2" Margin="-1,-2,0,0"/>
            <StackPanel HorizontalAlignment="Left" VerticalAlignment="Center" Grid.Column="1" Margin="152,0,0,0">
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Center"/>
            </StackPanel>

            <!-- Navigation Buttons -->
            <Button x:Name="DateTimeBSP" Content="DATE AND TIME" HorizontalAlignment="Left" VerticalAlignment="Top" Width="76" Height="18" Margin="265,202,0,0" 
     Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="0.5,0.5,0.5,0.5" 
     Cursor="Hand" Click="DateButtonBSP_Click" Grid.Column="1" FontSize="13" FontFamily="Bahnschrift SemiBold Condensed" RenderTransformOrigin="0.5,1.01" />

            <Button x:Name="BackUpSchedulingBSP" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_BackupScheduling_Click" Cursor="Hand" Margin="-3,33,1,251">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File Scheduling.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="CompressionBSP" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Options_CompressionBSP_Click" Cursor="Hand" Margin="-3,157,1,127">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File compression.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="EncryptionBSP" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_EncryptionBSP_Click" Cursor="Hand" Margin="-3,214,1,70">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File Encryption.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="FileAgingBSP" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_FileAgingBSP_Click" Cursor="Hand" Margin="-3,91,1,193">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File aging.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="FilteringBSP" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_FilteringBSP_Click" Cursor="Hand" Margin="-3,276,1,8">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/Filtering.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <!-- Labels and Icons -->
            <TextBlock x:Name="OPTIONBSP" FontSize="15" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Grid.ColumnSpan="2" Margin="44,24,0,0" Text="   OPTION" HorizontalAlignment="Left" VerticalAlignment="Top" Width="65"/>
            <Image HorizontalAlignment="Left" Height="35" Margin="13,9,0,0" VerticalAlignment="Top" Width="39" Source="/Image/Options_icon.png"/>
            <TextBlock x:Name="BackUpSchedulingTBSP" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="84,80,0,0" FontSize="13" Grid.ColumnSpan="2" HorizontalAlignment="Left" VerticalAlignment="Top" Width="101"><Run Language="en-ph" Text="   "/><Run Text="BACKUP SCHEDULING"/></TextBlock>
            <TextBlock x:Name="File_AgingTBSP" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="89,138,0,0" Grid.ColumnSpan="2" HorizontalAlignment="Left" VerticalAlignment="Top" Width="112"><Run Text="  "/><Run Language="en-ph" Text=" "/><Run Text="FILE AGING   "/></TextBlock>
            <TextBlock x:Name="CompressionTBSP" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="82,199,0,0" Text="      COMPRESSION   " HorizontalAlignment="Left" VerticalAlignment="Top" Width="103" Grid.ColumnSpan="2"/>
            <TextBlock x:Name="EncryptionTBSP" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Grid.ColumnSpan="2" Margin="87,258,0,0" Text="    ENCRYPTION   " HorizontalAlignment="Left" VerticalAlignment="Top"/>
            <TextBlock x:Name="FilteringTBSP" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="82,318,0,0" HorizontalAlignment="Left" VerticalAlignment="Top" Text="      FILTERING    " Grid.ColumnSpan="2"/>

            <!-- Checkboxes for Side Panel -->
            <CheckBox x:Name="CompressionCBBSP" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="6,214,0,0" VerticalAlignment="Top" Width="18" Grid.Column="1" IsChecked="False" IsEnabled="False"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="29,215,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Enable"/></TextBlock>
            <CheckBox x:Name="EncryptionCBBSP" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="6,274,0,0" VerticalAlignment="Top" Width="18" RenderTransformOrigin="-0.274,0.593" Grid.Column="1" IsChecked="False" IsEnabled="False"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="30,275,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Enable"/></TextBlock>
            <CheckBox x:Name="FilteringCBBSP" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="6,336,0,0" VerticalAlignment="Top" Width="18" Grid.Column="1" IsChecked="False" IsEnabled="False"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="30,337,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Enable"/></TextBlock>

            <!-- Dividers -->
            <Rectangle Grid.ColumnSpan="2" HorizontalAlignment="Left" Height="1" Margin="10,47,0,0" Stroke="#7C4A97" VerticalAlignment="Top" Width="170" RenderTransformOrigin="0.5,0.5">
                <Rectangle.RenderTransform>
                    <TransformGroup>
                        <ScaleTransform ScaleY="-1"/>
                        <SkewTransform/>
                        <RotateTransform/>
                        <TranslateTransform/>
                    </TransformGroup>
                </Rectangle.RenderTransform>
            </Rectangle>
            <Rectangle HorizontalAlignment="Left" Height="1" Margin="110,48,0,0" Stroke="#7C4A97" VerticalAlignment="Top" Width="376" RenderTransformOrigin="0.5,0.5" Grid.Column="1">
                <Rectangle.RenderTransform>
                    <TransformGroup>
                        <ScaleTransform ScaleY="1"/>
                        <SkewTransform/>
                        <RotateTransform/>
                        <TranslateTransform/>
                    </TransformGroup>
                </Rectangle.RenderTransform>
            </Rectangle>
            <Rectangle HorizontalAlignment="Left" Height="1" Margin="112,232,0,0" Stroke="#7C4A97" VerticalAlignment="Top" Width="376" RenderTransformOrigin="0.5,0.5" Grid.Column="1">
                <Rectangle.RenderTransform>
                    <TransformGroup>
                        <ScaleTransform ScaleY="1"/>
                        <SkewTransform/>
                        <RotateTransform/>
                        <TranslateTransform/>
                    </TransformGroup>
                </Rectangle.RenderTransform>
            </Rectangle>

            <Image x:Name="FlowBSP" Source="/Image/flow.png" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="254,88,0,0" Grid.Column="1" Width="100" Height="100"/>

            <TextBlock FontSize="18" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="237,69,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top" Width="140"><Run Text="    "/><Run Text="BACKUP SCHEDULING"/><Run Language="en-ph" Text="    "/></TextBlock>
            <TextBlock FontSize="18" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="269,244,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top" Width="71"><Run Text="    "/><Run Text="BACKUP"/><Run Language="en-ph" Text="    "/></TextBlock>

            <Image x:Name="LogoBSP" HorizontalAlignment="Left" Height="45" Margin="360,3,0,0" VerticalAlignment="Top" Width="126" Source="/Image/logoR.png" RenderTransformOrigin="10.656,0.575" Grid.Column="1" Stretch="Fill"/>

            <!-- Action Buttons -->
            <Button Content="BACK" HorizontalAlignment="Right" VerticalAlignment="Bottom" Width="58" Height="15" Margin="0,0,21,11" 
     Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="0.6,0.6,0.6,0.6" 
     Cursor="Hand" Click="BackButton_BSP_Click" Grid.Column="1" FontSize="11" FontFamily="Bahnschrift SemiBold Condensed" RenderTransformOrigin="0.5,1.01" />
            <TextBlock x:Name="SourcePathTBSP" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="171,182,0,0" HorizontalAlignment="Left" VerticalAlignment="Top" Width="112" Grid.Column="1"><Run Language="en-ph" Text="SOURCE PATH"/><Run Text="  "/></TextBlock>
            <TextBlock x:Name="BackUpPathTBSP" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="390,182,0,0" HorizontalAlignment="Left" VerticalAlignment="Top" Width="85" Grid.Column="1"><Run Language="en-ph" Text="BACKUP"/><Run Text=" PATH"/><Run Text="  "/></TextBlock>


            <!-- Additional Buttons -->
            <Button x:Name="SourcePathBSP" Background="Transparent" BorderThickness="0" Cursor="Hand" Margin="139,83,242,186" Grid.Column="1">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/SOURCE_PATH.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="BackUpPathBSP" Background="Transparent" BorderThickness="0" Cursor="Hand" Margin="358,83,36,194" Grid.Column="1">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/BACKUP_PATH.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <!-- Backup Buttons for scheduling -->
            <Button x:Name="FullBackupBSP" Content="FULL BACKUP" VerticalAlignment="Top" Height="25" Margin="124,278,297,0" 
Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="1,1,1,1" 
Cursor="Hand" Click="FullBackupButton_Click" Grid.Column="1" FontSize="15" FontFamily="Bahnschrift SemiBold Condensed" RenderTransformOrigin="0.5,1.01" />

            <Button x:Name="DifferentialBackupBSP" Content="DIFFERENTIAL BACKUP" VerticalAlignment="Top" Height="25" Margin="210,278,156,0" 
Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="1,1,1,1" 
Cursor="Hand" Click="DifferentialBackupButton_Click" Grid.Column="1" FontSize="15" FontFamily="Bahnschrift SemiBold Condensed" RenderTransformOrigin="0.5,1.01" />

            <Button x:Name="IncrementalBackupBSP" Content="INCREMENTAL BACKUP" VerticalAlignment="Top" Height="25" Margin="351,278,16,0" 
Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="1,1,1,1" 
Cursor="Hand" Click="IncrementalBackupButton_Click" Grid.Column="1" FontSize="15" FontFamily="Bahnschrift SemiBold Condensed" RenderTransformOrigin="0.5,1.01" />

            <!-- Checkboxes for Backup Scheduling -->
            <CheckBox x:Name="FullBackupCBBSP" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="126,307,0,0" VerticalAlignment="Top" Width="18" Grid.Column="1" IsChecked="False" IsEnabled="False" Checked="FullBackupCBBSP_Checked"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="144,308,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Initial Backup"/></TextBlock>
            <CheckBox x:Name="DifferentialCBBSP" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="245,307,0,0" VerticalAlignment="Top" Width="18" RenderTransformOrigin="-0.274,0.593" Grid.Column="1" IsChecked="False" IsEnabled="False" Checked="DifferentialCBBSP_Checked"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="262,308,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Daily Backup"/></TextBlock>
            <CheckBox x:Name="IncrementalCBBSP" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="363,307,0,0" VerticalAlignment="Top" Width="18" Grid.Column="1" IsChecked="False" IsEnabled="False" Checked="IncrementalCBBSP_Checked"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="381,308,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Weekly/Monthly Backup"/></TextBlock>
        </Grid>

        <!-- Option File Aging Panel -->
        <Grid x:Name="FileAgingPanel" Visibility="Collapsed" Grid.RowSpan="2" Grid.ColumnSpan="3" Margin="2,2,-2,-2">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="49*"/>
                <ColumnDefinition Width="251*"/>
            </Grid.ColumnDefinitions>


            <!-- Option Settings -->
            <Image HorizontalAlignment="Left" Height="384" VerticalAlignment="Top" Width="410" Source="/Image/SHADW.png" Stretch="Fill" Grid.ColumnSpan="2" Margin="-1,-2,0,0"/>
            <StackPanel HorizontalAlignment="Left" VerticalAlignment="Center" Grid.Column="1" Margin="152,0,0,0">
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Center"/>
            </StackPanel>

            <!-- Navigation Buttons -->
            <Button x:Name="DateTimeFA" Content="DATE AND TIME" HorizontalAlignment="Left" VerticalAlignment="Top" Width="76" Height="18" Margin="265,202,0,0" 
     Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="0.5,0.5,0.5,0.5" 
     Cursor="Hand" Click="DateButtonFA_Click" Grid.Column="1" FontSize="13" FontFamily="Bahnschrift SemiBold Condensed" RenderTransformOrigin="0.5,1.01" />

            <Button x:Name="BackUpSchedulingFA" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_BackupSchedulingFA_Click" Cursor="Hand" Margin="-3,33,1,251">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File Scheduling.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="CompressionFA" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Options_CompressionFA_Click" Cursor="Hand" Margin="-3,157,1,127">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File compression.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="EncryptionFA" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_EncryptionFA_Click" Cursor="Hand" Margin="-3,214,1,70">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File Encryption.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="FileAgingFA" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_FileAging_Click" Cursor="Hand" Margin="-3,91,1,193">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/File aging.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="FilteringFA" Width="100" Height="100" Background="Transparent" BorderThickness="0" Click="Option_FilteringFA_Click" Cursor="Hand" Margin="-3,276,1,8">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/Filtering.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <!-- Labels and Icons -->
            <TextBlock x:Name="OPTIONFA" FontSize="15" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Grid.ColumnSpan="2" Margin="44,24,0,0" Text="   OPTION" HorizontalAlignment="Left" VerticalAlignment="Top" Width="65"/>
            <Image HorizontalAlignment="Left" Height="35" Margin="13,9,0,0" VerticalAlignment="Top" Width="39" Source="/Image/Options_icon.png"/>
            <TextBlock x:Name="BackUpSchedulingTFA" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="84,80,0,0" FontSize="13" Grid.ColumnSpan="2" HorizontalAlignment="Left" VerticalAlignment="Top" Width="101"><Run Language="en-ph" Text="   "/><Run Text="BACKUP SCHEDULING"/></TextBlock>
            <TextBlock x:Name="File_AgingTFA" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="89,138,0,0" Grid.ColumnSpan="2" HorizontalAlignment="Left" VerticalAlignment="Top" Width="112"><Run Text="  "/><Run Language="en-ph" Text=" "/><Run Text="FILE AGING   "/></TextBlock>
            <TextBlock x:Name="CompressionTFA" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="82,199,0,0" Text="      COMPRESSION   " HorizontalAlignment="Left" VerticalAlignment="Top" Width="103" Grid.ColumnSpan="2"/>
            <TextBlock x:Name="EncryptionTFA" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Grid.ColumnSpan="2" Margin="87,258,0,0" Text="    ENCRYPTION   " HorizontalAlignment="Left" VerticalAlignment="Top"/>
            <TextBlock x:Name="FilteringTFA" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="82,318,0,0" HorizontalAlignment="Left" VerticalAlignment="Top" Text="      FILTERING    " Grid.ColumnSpan="2"/>

            <!-- Checkboxes for Side Panel -->
            <CheckBox x:Name="CompressionCBFA" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="6,214,0,0" VerticalAlignment="Top" Width="18" Grid.Column="1" IsChecked="False" IsEnabled="False"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="29,215,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Enable"/></TextBlock>
            <CheckBox x:Name="EncryptionCBFA" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="6,274,0,0" VerticalAlignment="Top" Width="18" RenderTransformOrigin="-0.274,0.593" Grid.Column="1" IsChecked="False" IsEnabled="False"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="30,275,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Enable"/></TextBlock>
            <CheckBox x:Name="FilteringCBFA" Content="CheckBox" HorizontalAlignment="Left" Height="14" Margin="6,336,0,0" VerticalAlignment="Top" Width="18" Grid.Column="1" IsChecked="False" IsEnabled="False"/>
            <TextBlock FontSize="11" FontWeight="Bold" Foreground="#FF665F6A" FontFamily="Bahnschrift SemiBold Condensed" Margin="30,337,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top"><Run Language="en-ph" Text="Enable"/></TextBlock>

            <!-- Dividers -->
            <Rectangle Grid.ColumnSpan="2" HorizontalAlignment="Left" Height="1" Margin="10,47,0,0" Stroke="#7C4A97" VerticalAlignment="Top" Width="170" RenderTransformOrigin="0.5,0.5">
                <Rectangle.RenderTransform>
                    <TransformGroup>
                        <ScaleTransform ScaleY="-1"/>
                        <SkewTransform/>
                        <RotateTransform/>
                        <TranslateTransform/>
                    </TransformGroup>
                </Rectangle.RenderTransform>
            </Rectangle>
            <Rectangle HorizontalAlignment="Left" Height="1" Margin="110,48,0,0" Stroke="#7C4A97" VerticalAlignment="Top" Width="376" RenderTransformOrigin="0.5,0.5" Grid.Column="1">
                <Rectangle.RenderTransform>
                    <TransformGroup>
                        <ScaleTransform ScaleY="1"/>
                        <SkewTransform/>
                        <RotateTransform/>
                        <TranslateTransform/>
                    </TransformGroup>
                </Rectangle.RenderTransform>
            </Rectangle>
            <Rectangle HorizontalAlignment="Left" Height="1" Margin="112,232,0,0" Stroke="#7C4A97" VerticalAlignment="Top" Width="376" RenderTransformOrigin="0.5,0.5" Grid.Column="1">
                <Rectangle.RenderTransform>
                    <TransformGroup>
                        <ScaleTransform ScaleY="1"/>
                        <SkewTransform/>
                        <RotateTransform/>
                        <TranslateTransform/>
                    </TransformGroup>
                </Rectangle.RenderTransform>
            </Rectangle>

            <Image x:Name="FlowFA" Source="/Image/flow.png" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="254,88,0,0" Grid.Column="1" Width="100" Height="100"/>

            <TextBlock FontSize="18" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="261,69,0,0" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Top" Width="86"><Run Text="    "/><Run Text="FILE AGING"/><Run Language="en-ph" Text="    "/></TextBlock>
            <Image x:Name="LogoFA" HorizontalAlignment="Left" Height="45" Margin="360,3,0,0" VerticalAlignment="Top" Width="126" Source="/Image/logoR.png" RenderTransformOrigin="10.656,0.575" Grid.Column="1" Stretch="Fill"/>

            <!-- Action Buttons -->
            <Button Content="BACK" HorizontalAlignment="Right" VerticalAlignment="Bottom" Width="58" Height="15" Margin="0,0,21,11" 
     Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="0.6,0.6,0.6,0.6" 
     Cursor="Hand" Click="BackButton_FA_Click" Grid.Column="1" FontSize="11" FontFamily="Bahnschrift SemiBold Condensed" RenderTransformOrigin="0.5,1.01" />
            <TextBlock x:Name="SourcePathTFA" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="171,182,0,0" HorizontalAlignment="Left" VerticalAlignment="Top" Width="112" Grid.Column="1"><Run Language="en-ph" Text="SOURCE PATH"/><Run Text="  "/></TextBlock>
            <TextBlock x:Name="BackUpPathTFA" FontSize="13" FontWeight="Bold" Foreground="#FF7C4A97" FontFamily="Bahnschrift SemiBold Condensed" Margin="390,182,0,0" HorizontalAlignment="Left" VerticalAlignment="Top" Width="85" Grid.Column="1"><Run Language="en-ph" Text="BACKUP"/><Run Text=" PATH"/><Run Text="  "/></TextBlock>


            <!-- Additional Buttons -->
            <Button x:Name="SourcePathFA" Background="Transparent" BorderThickness="0" Cursor="Hand" Margin="139,83,242,186" Grid.Column="1">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/SOURCE_PATH.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <Button x:Name="BackUpPathFA" Background="Transparent" BorderThickness="0" Cursor="Hand" Margin="358,83,36,194" Grid.Column="1">
                <Button.Template>
                    <ControlTemplate>
                        <Grid>
                            <Image Source="/Image/BACKUP_PATH.png" Width="100" Height="100" />
                        </Grid>
                    </ControlTemplate>
                </Button.Template>
                <Button.Style>
                    <Style TargetType="{x:Type Button}">
                        <Setter Property="Opacity" Value="1" />
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.6" />
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </Button.Style>
            </Button>

            <!-- Backup Buttons for scheduling -->
            <Button x:Name="DeleteFA" Content="DELETE BACKUP" VerticalAlignment="Top" Height="21" Margin="264,278,152,0" 
Background="White" BorderBrush="#FF866AF6" Foreground="#FF7C4A97" FontWeight="Bold" BorderThickness="1,1,1,1" 
Cursor="Hand" Click="DeleteButtonFA_Click" Grid.Column="1" FontSize="12" FontFamily="Bahnschrift SemiBold Condensed" RenderTransformOrigin="0.5,1.01" />

        </Grid>
    </Grid>
</Window>
'@

$input = $input -replace '^<Window.*', '<Window' -replace 'mc:Ignorable="d"','' -replace "x:N",'N' 
[xml]$xaml = $input
$xmlreader=(New-Object System.Xml.XmlNodeReader $xaml)
$xamlForm=[Windows.Markup.XamlReader]::Load( $xmlreader )

$xaml.SelectNodes("//*[@Name]") | ForEach-Object -Process {
    Set-Variable -Name ($_.Name) -Value $xamlForm.FindName($_.Name)
    }

# code to run before button click event
#-----------------------------------


# code to run when button is clicked
#-----------------------------------

$xamlForm.ShowDialog() | out-null