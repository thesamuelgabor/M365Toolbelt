<#
.SYNOPSIS
    M365 Toolbelt - your M365 and Intune admin tools, one click away.
    Normally started from the desktop / Start menu shortcut.
    Manually: powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File .\M365Toolbelt.ps1
#>
param(
    # testing helpers: render the window to a PNG and exit
    [string]$Snapshot,
    [ValidateSet('tools', 'catalog', 'modules', 'settings', 'help')][string]$Page = 'tools',
    [string]$Theme,
    [string]$Accent,
    [switch]$ShowAdd,
    [switch]$ShowActivity,
    [string]$TestOp
)

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

$ModPath = Join-Path $PSScriptRoot 'lib\M365Toolbelt.psm1'
$CliPath = Join-Path $PSScriptRoot 'toolbelt.ps1'
Import-Module $ModPath -Force
Initialize-TbConfig

#region XAML -----------------------------------------------------------------------------
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="M365 Toolbelt" Width="1180" Height="760" MinWidth="900" MinHeight="560"
        WindowStartupLocation="CenterScreen" Background="{DynamicResource Bg}"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" Foreground="{DynamicResource Fg}"
        UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <SolidColorBrush x:Key="Bg" Color="#F4F7FA"/>
    <SolidColorBrush x:Key="Surface" Color="#FFFFFF"/>
    <SolidColorBrush x:Key="Surface2" Color="#F1F5F9"/>
    <SolidColorBrush x:Key="Line" Color="#E2E8F0"/>
    <SolidColorBrush x:Key="Fg" Color="#0F172A"/>
    <SolidColorBrush x:Key="Fg2" Color="#64748B"/>
    <SolidColorBrush x:Key="Accent" Color="#06B6D4"/>
    <SolidColorBrush x:Key="AccentSoft" Color="#2206B6D4"/>
    <SolidColorBrush x:Key="AccentFg" Color="#FFFFFF"/>
    <SolidColorBrush x:Key="Backdrop" Color="#660F172A"/>
    <FontFamily x:Key="Icons">Segoe Fluent Icons, Segoe MDL2 Assets</FontFamily>

    <!-- Buttons -->
    <Style x:Key="BtnBase" TargetType="Button">
      <Setter Property="Background" Value="{DynamicResource Surface2}"/>
      <Setter Property="Foreground" Value="{DynamicResource Fg}"/>
      <Setter Property="Padding" Value="14,8"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="10" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.7"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="bd" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="{DynamicResource Accent}"/>
      <Setter Property="Foreground" Value="{DynamicResource AccentFg}"/>
    </Style>
    <Style x:Key="Soft" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="{DynamicResource AccentSoft}"/>
      <Setter Property="Foreground" Value="{DynamicResource Accent}"/>
    </Style>
    <Style x:Key="Ghost" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="10" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="{DynamicResource Surface2}"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="IconBtn" TargetType="Button" BasedOn="{StaticResource Ghost}">
      <Setter Property="Width" Value="34"/>
      <Setter Property="Height" Value="34"/>
      <Setter Property="Padding" Value="0"/>
      <Setter Property="FontFamily" Value="{StaticResource Icons}"/>
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="Foreground" Value="{DynamicResource Fg2}"/>
    </Style>

    <!-- Sidebar navigation -->
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{DynamicResource Fg2}"/>
      <Setter Property="Margin" Value="0,2"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="GroupName" Value="nav"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="bd" Background="Transparent" CornerRadius="10" Padding="12,9">
              <StackPanel Orientation="Horizontal">
                <TextBlock Text="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}" FontFamily="{StaticResource Icons}" FontSize="16" VerticalAlignment="Center" Width="26"/>
                <ContentPresenter VerticalAlignment="Center" Margin="4,0,0,0"/>
              </StackPanel>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="{DynamicResource Surface2}"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="bd" Property="Background" Value="{DynamicResource AccentSoft}"/>
                <Setter Property="Foreground" Value="{DynamicResource Accent}"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Chips / segmented buttons -->
    <Style x:Key="Chip" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{DynamicResource Fg2}"/>
      <Setter Property="Margin" Value="0,0,8,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="bd" Background="{DynamicResource Surface}" BorderBrush="{DynamicResource Line}" BorderThickness="1" CornerRadius="16" Padding="14,6">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="bd" Property="Background" Value="{DynamicResource Accent}"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource Accent}"/>
                <Setter Property="Foreground" Value="{DynamicResource AccentFg}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Toggle switch -->
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Border x:Name="track" Width="40" Height="22" CornerRadius="11" Background="{DynamicResource Line}">
              <Ellipse x:Name="knob" Width="16" Height="16" Fill="White" HorizontalAlignment="Left" Margin="3,0"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="track" Property="Background" Value="{DynamicResource Accent}"/>
                <Setter TargetName="knob" Property="HorizontalAlignment" Value="Right"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Text boxes -->
    <Style TargetType="TextBox">
      <Setter Property="Background" Value="{DynamicResource Surface}"/>
      <Setter Property="Foreground" Value="{DynamicResource Fg}"/>
      <Setter Property="CaretBrush" Value="{DynamicResource Fg}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource Line}"/>
      <Setter Property="Padding" Value="10,8"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="10">
              <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Slim scrollbars -->
    <ControlTemplate x:Key="ThumbTpl" TargetType="Thumb">
      <Border CornerRadius="4" Background="{DynamicResource Line}" Margin="2"/>
    </ControlTemplate>
    <Style TargetType="ScrollBar">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Width" Value="10"/>
      <Setter Property="MinWidth" Value="10"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb><Thumb Template="{StaticResource ThumbTpl}"/></Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Horizontal">
          <Setter Property="Width" Value="Auto"/>
          <Setter Property="MinWidth" Value="0"/>
          <Setter Property="Height" Value="10"/>
          <Setter Property="MinHeight" Value="10"/>
          <Setter Property="Template">
            <Setter.Value>
              <ControlTemplate TargetType="ScrollBar">
                <Track x:Name="PART_Track" IsDirectionReversed="False">
                  <Track.Thumb><Thumb Template="{StaticResource ThumbTpl}"/></Track.Thumb>
                </Track>
              </ControlTemplate>
            </Setter.Value>
          </Setter>
        </Trigger>
      </Style.Triggers>
    </Style>

    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="{DynamicResource Surface}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource Line}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="16"/>
    </Style>
    <Style x:Key="HoverCard" TargetType="Border" BasedOn="{StaticResource Card}">
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="H2" TargetType="TextBlock">
      <Setter Property="FontSize" Value="16"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Margin" Value="0,0,0,6"/>
    </Style>
    <Style x:Key="Muted" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{DynamicResource Fg2}"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
    </Style>

    <!-- Tool card -->
    <DataTemplate x:Key="ToolCard">
      <Grid Margin="0,0,16,16">
        <Border Style="{StaticResource HoverCard}" Width="300" Height="184" Padding="16" Visibility="{Binding CardVis}" Cursor="Hand">
          <Border.Effect><DropShadowEffect BlurRadius="16" ShadowDepth="2" Direction="270" Opacity="0.07"/></Border.Effect>
          <Grid>
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
            <DockPanel>
              <Border Width="46" Height="46" CornerRadius="13" Background="{Binding IconBrush}" DockPanel.Dock="Left">
                <Grid>
                  <TextBlock Text="{Binding Glyph}" FontFamily="{StaticResource Icons}" FontSize="22" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="{Binding GlyphVis}"/>
                  <Image Source="{Binding IconImage}" Width="30" Height="30" Visibility="{Binding ImageVis}"/>
                </Grid>
              </Border>
              <Button Style="{StaticResource IconBtn}" Content="&#xE712;" Uid="more" Tag="{Binding Id}" DockPanel.Dock="Right" VerticalAlignment="Top" ToolTip="More"/>
              <StackPanel Margin="12,2,4,0">
                <TextBlock Text="{Binding Name}" FontSize="15" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
                <TextBlock Text="{Binding Sub}" Foreground="{DynamicResource Fg2}" FontSize="12" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </DockPanel>
            <TextBlock Grid.Row="1" Text="{Binding Description}" Foreground="{DynamicResource Fg2}" TextWrapping="Wrap" TextTrimming="CharacterEllipsis" Margin="0,12,0,0" FontSize="12.5" LineHeight="18" MaxHeight="54"/>
            <DockPanel Grid.Row="2" LastChildFill="False">
              <Border CornerRadius="9" Padding="9,3" Background="{Binding StatusBg}" VerticalAlignment="Center">
                <TextBlock Text="{Binding StatusText}" Foreground="{Binding StatusFg}" FontSize="11.5" FontWeight="SemiBold"/>
              </Border>
              <TextBlock Text="{Binding VersionText}" Foreground="{DynamicResource Fg2}" FontSize="11.5" VerticalAlignment="Center" Margin="8,0,0,0"/>
              <Button DockPanel.Dock="Right" Style="{StaticResource Primary}" Uid="{Binding PrimaryAction}" Tag="{Binding Id}" Padding="14,7">
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="{Binding PrimaryGlyph}" FontFamily="{StaticResource Icons}" FontSize="12" VerticalAlignment="Center" Margin="0,0,7,0"/>
                  <TextBlock Text="{Binding PrimaryText}"/>
                </StackPanel>
              </Button>
              <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Uid="update" Tag="{Binding Id}" Padding="10,7" Margin="0,0,8,0" Visibility="{Binding UpdateVis}" ToolTip="Update to the latest version">
                <TextBlock Text="&#xE896;" FontFamily="{StaticResource Icons}" FontSize="13"/>
              </Button>
            </DockPanel>
          </Grid>
        </Border>
        <Border Width="300" Height="184" CornerRadius="16" BorderThickness="2" BorderBrush="{DynamicResource Line}" Visibility="{Binding AddVis}" Background="Transparent" Cursor="Hand">
          <Button Style="{StaticResource Ghost}" Uid="add" HorizontalAlignment="Stretch" VerticalAlignment="Stretch" Foreground="{DynamicResource Fg2}">
            <StackPanel HorizontalAlignment="Center">
              <Border Width="46" Height="46" CornerRadius="23" Background="{DynamicResource AccentSoft}" HorizontalAlignment="Center">
                <TextBlock Text="&#xE710;" FontFamily="{StaticResource Icons}" FontSize="18" Foreground="{DynamicResource Accent}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
              </Border>
              <TextBlock Text="Add a tool" FontSize="14" Margin="0,10,0,2" HorizontalAlignment="Center" Foreground="{DynamicResource Fg}"/>
              <TextBlock Text="GitHub, PowerShell Gallery or catalog" FontSize="12" FontWeight="Normal" HorizontalAlignment="Center"/>
            </StackPanel>
          </Button>
        </Border>
      </Grid>
    </DataTemplate>

    <!-- Catalog card -->
    <DataTemplate x:Key="CatalogCard">
      <Border Style="{StaticResource HoverCard}" Width="300" Height="184" Padding="16" Margin="0,0,16,16">
        <Border.Effect><DropShadowEffect BlurRadius="16" ShadowDepth="2" Direction="270" Opacity="0.07"/></Border.Effect>
        <Grid>
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
          <DockPanel>
            <Border Width="46" Height="46" CornerRadius="13" Background="{Binding IconBrush}">
              <TextBlock Text="{Binding Glyph}" FontFamily="{StaticResource Icons}" FontSize="22" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <StackPanel Margin="12,2,0,0">
              <TextBlock Text="{Binding Name}" FontSize="15" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
              <TextBlock Text="{Binding Sub}" Foreground="{DynamicResource Fg2}" FontSize="12" Margin="0,2,0,0"/>
            </StackPanel>
          </DockPanel>
          <TextBlock Grid.Row="1" Text="{Binding Description}" Foreground="{DynamicResource Fg2}" TextWrapping="Wrap" TextTrimming="CharacterEllipsis" Margin="0,12,0,0" FontSize="12.5" LineHeight="18" MaxHeight="54"/>
          <DockPanel Grid.Row="2" LastChildFill="False">
            <Button Style="{StaticResource Ghost}" Uid="page" Tag="{Binding Id}" Padding="8,6" Foreground="{DynamicResource Fg2}">
              <StackPanel Orientation="Horizontal">
                <TextBlock Text="&#xE8A7;" FontFamily="{StaticResource Icons}" FontSize="12" VerticalAlignment="Center" Margin="0,0,6,0"/>
                <TextBlock Text="Project page" FontWeight="Normal"/>
              </StackPanel>
            </Button>
            <Button DockPanel.Dock="Right" Style="{StaticResource Primary}" Uid="addcatalog" Tag="{Binding Id}" IsEnabled="{Binding CanAdd}" Padding="14,7">
              <StackPanel Orientation="Horizontal">
                <TextBlock Text="{Binding ButtonGlyph}" FontFamily="{StaticResource Icons}" FontSize="12" VerticalAlignment="Center" Margin="0,0,7,0"/>
                <TextBlock Text="{Binding ButtonText}"/>
              </StackPanel>
            </Button>
          </DockPanel>
        </Grid>
      </Border>
    </DataTemplate>

    <!-- Module row -->
    <DataTemplate x:Key="ModuleRow">
      <Border Style="{StaticResource HoverCard}" Padding="16,12" Margin="0,0,0,10">
        <DockPanel>
          <CheckBox Style="{StaticResource Switch}" IsChecked="{Binding Enabled, Mode=OneWay}" Uid="toggle" Tag="{Binding Name}" VerticalAlignment="Center" DockPanel.Dock="Left" ToolTip="Install this module during setup and 'Update all'"/>
          <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Uid="install" Tag="{Binding Name}" Padding="14,7" VerticalAlignment="Center" Margin="12,0,0,0">
            <TextBlock Text="{Binding ButtonText}"/>
          </Button>
          <Border DockPanel.Dock="Right" CornerRadius="9" Padding="9,3" Background="{Binding StatusBg}" VerticalAlignment="Center" Width="128">
            <TextBlock Text="{Binding StatusText}" Foreground="{Binding StatusFg}" FontSize="11.5" FontWeight="SemiBold" HorizontalAlignment="Center"/>
          </Border>
          <TextBlock DockPanel.Dock="Right" Text="{Binding VersionText}" Foreground="{DynamicResource Fg2}" VerticalAlignment="Center" Width="190" TextAlignment="Right" Margin="0,0,14,0"/>
          <Border DockPanel.Dock="Right" CornerRadius="8" Padding="8,2" Background="{DynamicResource Surface2}" VerticalAlignment="Center" Margin="0,0,14,0">
            <TextBlock Text="{Binding HostText}" FontSize="11.5" Foreground="{DynamicResource Fg2}"/>
          </Border>
          <StackPanel Margin="16,0,10,0" VerticalAlignment="Center">
            <TextBlock Text="{Binding Name}" FontSize="14" FontWeight="SemiBold"/>
            <TextBlock Text="{Binding Description}" Foreground="{DynamicResource Fg2}" FontSize="12" TextTrimming="CharacterEllipsis" Margin="0,2,0,0"/>
          </StackPanel>
        </DockPanel>
      </Border>
    </DataTemplate>
  </Window.Resources>

  <Grid Background="{DynamicResource Bg}">
    <Grid.ColumnDefinitions><ColumnDefinition Width="236"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>

    <!-- ===== Sidebar ===== -->
    <Border Background="{DynamicResource Surface}" BorderBrush="{DynamicResource Line}" BorderThickness="0,0,1,0">
      <DockPanel Margin="16,20,16,16">
        <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="6,0,0,26">
          <Image x:Name="Logo" Width="38" Height="38"/>
          <StackPanel Margin="11,0,0,0" VerticalAlignment="Center">
            <TextBlock Text="M365 Toolbelt" FontSize="18" FontWeight="Bold"/>
            <TextBlock x:Name="VersionLabel" Text="v1.0.0" FontSize="11.5" Foreground="{DynamicResource Fg2}"/>
          </StackPanel>
        </StackPanel>
        <StackPanel DockPanel.Dock="Bottom">
          <Border x:Name="PwshWarning" CornerRadius="12" Background="#22F59E0B" Padding="12,10" Margin="0,0,0,10" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Text="PowerShell 7 is missing" FontWeight="SemiBold" Foreground="#D97706"/>
              <TextBlock Text="Some tools need it. Settings → Install PowerShell 7." Style="{StaticResource Muted}" FontSize="12"/>
            </StackPanel>
          </Border>
          <Button x:Name="AppUpdateBtn" Style="{StaticResource Soft}" HorizontalAlignment="Stretch" Visibility="Collapsed" Margin="0,0,0,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock Text="&#xE896;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center" Margin="0,0,8,0"/>
              <TextBlock x:Name="AppUpdateText" Text="Update M365 Toolbelt"/>
            </StackPanel>
          </Button>
          <TextBlock Text="Made for M365 &amp; Intune admins" Style="{StaticResource Muted}" FontSize="11.5" Margin="6,0,0,0"/>
        </StackPanel>
        <StackPanel>
          <RadioButton x:Name="NavTools" Style="{StaticResource Nav}" Tag="&#xE8A9;" Content="My tools" IsChecked="True"/>
          <RadioButton x:Name="NavCatalog" Style="{StaticResource Nav}" Tag="&#xE719;" Content="Catalog"/>
          <RadioButton x:Name="NavModules" Style="{StaticResource Nav}" Tag="&#xE7B8;" Content="PowerShell modules"/>
          <Border Height="1" Background="{DynamicResource Line}" Margin="6,12"/>
          <RadioButton x:Name="NavSettings" Style="{StaticResource Nav}" Tag="&#xE713;" Content="Settings"/>
          <RadioButton x:Name="NavHelp" Style="{StaticResource Nav}" Tag="&#xE897;" Content="Help &amp; guide"/>
        </StackPanel>
      </DockPanel>
    </Border>

    <!-- ===== Content ===== -->
    <Grid Grid.Column="1">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>

      <!-- Header -->
      <DockPanel Margin="32,26,32,14">
        <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
          <Grid x:Name="SearchBox" Width="240" Margin="0,0,10,0">
            <TextBox x:Name="Search" Padding="34,8,10,8"/>
            <TextBlock Text="&#xE721;" FontFamily="{StaticResource Icons}" Foreground="{DynamicResource Fg2}" Margin="13,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            <TextBlock x:Name="SearchHint" Text="Search" Foreground="{DynamicResource Fg2}" Margin="35,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
          </Grid>
          <Button x:Name="BtnRefresh" Style="{StaticResource IconBtn}" Content="&#xE72C;" ToolTip="Check for new versions" Margin="0,0,6,0" Width="38" Height="38"/>
          <Button x:Name="BtnUpdateAll" Style="{StaticResource BtnBase}" Margin="0,0,10,0">
            <StackPanel Orientation="Horizontal">
              <TextBlock Text="&#xE896;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center" Margin="0,0,8,0"/>
              <TextBlock x:Name="BtnUpdateAllText" Text="Update all"/>
            </StackPanel>
          </Button>
          <Button x:Name="BtnAdd" Style="{StaticResource Primary}">
            <StackPanel Orientation="Horizontal">
              <TextBlock Text="&#xE710;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center" Margin="0,0,8,0"/>
              <TextBlock Text="Add tool"/>
            </StackPanel>
          </Button>
        </StackPanel>
        <StackPanel VerticalAlignment="Center">
          <TextBlock x:Name="PageTitle" Text="My tools" FontSize="26" FontWeight="Bold" Foreground="{DynamicResource Fg}"/>
          <TextBlock x:Name="PageSub" Text="" Foreground="{DynamicResource Fg2}" Margin="0,3,0,0"/>
        </StackPanel>
      </DockPanel>

      <!-- Pages -->
      <Grid Grid.Row="1">
        <!-- My tools -->
        <DockPanel x:Name="PageTools" Margin="32,0,16,0">
          <WrapPanel x:Name="CategoryChips" DockPanel.Dock="Top" Margin="0,4,0,8"/>
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <ItemsControl x:Name="ToolCards" ItemTemplate="{StaticResource ToolCard}" Margin="0,4,0,16">
              <ItemsControl.ItemsPanel><ItemsPanelTemplate><WrapPanel/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
            </ItemsControl>
          </ScrollViewer>
        </DockPanel>

        <!-- Catalog -->
        <ScrollViewer x:Name="PageCatalog" VerticalScrollBarVisibility="Auto" Visibility="Collapsed" Margin="32,0,16,0">
          <StackPanel>
            <Border Style="{StaticResource Card}" Background="{DynamicResource AccentSoft}" BorderThickness="0" Padding="18,14" Margin="0,4,16,18">
              <DockPanel>
                <TextBlock Text="&#xE946;" FontFamily="{StaticResource Icons}" FontSize="18" Foreground="{DynamicResource Accent}" VerticalAlignment="Center" Margin="0,0,12,0"/>
                <TextBlock Style="{StaticResource Muted}" Foreground="{DynamicResource Fg}">Popular community tools, ready to go. Click <Bold>Add</Bold> and M365 Toolbelt installs the tool and the modules it needs. Missing a tool? Use <Bold>Add tool</Bold> and paste its GitHub or PowerShell Gallery link.</TextBlock>
              </DockPanel>
            </Border>
            <ItemsControl x:Name="CatalogCards" ItemTemplate="{StaticResource CatalogCard}">
              <ItemsControl.ItemsPanel><ItemsPanelTemplate><WrapPanel/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
            </ItemsControl>
          </StackPanel>
        </ScrollViewer>

        <!-- Modules -->
        <ScrollViewer x:Name="PageModules" VerticalScrollBarVisibility="Auto" Visibility="Collapsed" Margin="32,0,32,0">
          <StackPanel Margin="0,4,0,16">
            <ItemsControl x:Name="ModuleRows" ItemTemplate="{StaticResource ModuleRow}"/>
            <DockPanel Margin="2,6,0,0">
              <Button x:Name="BtnEditModules" Style="{StaticResource Ghost}" Padding="10,6" DockPanel.Dock="Left" Foreground="{DynamicResource Accent}">
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="&#xE70F;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center" Margin="0,0,8,0"/>
                  <TextBlock Text="Add or remove modules (modules.json)"/>
                </StackPanel>
              </Button>
            </DockPanel>
          </StackPanel>
        </ScrollViewer>

        <!-- Settings -->
        <ScrollViewer x:Name="PageSettings" VerticalScrollBarVisibility="Auto" Visibility="Collapsed" Margin="32,0,32,0">
          <StackPanel Margin="0,4,0,24" MaxWidth="820" HorizontalAlignment="Left">
            <Border Style="{StaticResource Card}" Padding="22" Margin="0,0,0,16">
              <StackPanel>
                <TextBlock Text="Appearance" Style="{StaticResource H2}"/>
                <TextBlock Text="Theme" Style="{StaticResource Muted}" Margin="0,8,0,8"/>
                <WrapPanel>
                  <RadioButton x:Name="ThemeLight" Style="{StaticResource Chip}" GroupName="theme"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE706;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center" Margin="0,0,8,0"/><TextBlock Text="Light"/></StackPanel></RadioButton>
                  <RadioButton x:Name="ThemeDark" Style="{StaticResource Chip}" GroupName="theme"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE708;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center" Margin="0,0,8,0"/><TextBlock Text="Dark"/></StackPanel></RadioButton>
                  <RadioButton x:Name="ThemeSystem" Style="{StaticResource Chip}" GroupName="theme"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE7F4;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center" Margin="0,0,8,0"/><TextBlock Text="Same as Windows"/></StackPanel></RadioButton>
                </WrapPanel>
                <TextBlock Text="Accent color" Style="{StaticResource Muted}" Margin="0,12,0,10"/>
                <WrapPanel x:Name="AccentPanel"/>
              </StackPanel>
            </Border>

            <Border Style="{StaticResource Card}" Padding="22" Margin="0,0,0,16">
              <StackPanel>
                <TextBlock Text="Sync your tool list" Style="{StaticResource H2}"/>
                <TextBlock Style="{StaticResource Muted}">Keep tools.json and modules.json in a OneDrive or SharePoint folder and every PC (or your whole team) gets the same toolbelt.</TextBlock>
                <DockPanel Margin="0,12,0,0">
                  <Button x:Name="BtnConfigReset" Style="{StaticResource BtnBase}" DockPanel.Dock="Right" Content="Default" Margin="8,0,0,0"/>
                  <Button x:Name="BtnConfigBrowse" Style="{StaticResource Soft}" DockPanel.Dock="Right" Content="Choose folder…" Margin="8,0,0,0"/>
                  <TextBox x:Name="ConfigPath" IsReadOnly="True"/>
                </DockPanel>
                <WrapPanel Margin="0,12,0,0">
                  <Button x:Name="BtnOpenData" Style="{StaticResource BtnBase}" Content="Open data folder" Margin="0,0,8,0"/>
                  <Button x:Name="BtnEditTools" Style="{StaticResource BtnBase}" Content="Edit tools.json" Margin="0,0,8,0"/>
                </WrapPanel>
              </StackPanel>
            </Border>

            <Border Style="{StaticResource Card}" Padding="22" Margin="0,0,0,16">
              <StackPanel>
                <TextBlock Text="System" Style="{StaticResource H2}"/>
                <TextBlock x:Name="PwshStatus" Style="{StaticResource Muted}"/>
                <WrapPanel Margin="0,12,0,0">
                  <Button x:Name="BtnInstallPwsh" Style="{StaticResource Soft}" Content="Install PowerShell 7" Margin="0,0,8,0"/>
                  <Button x:Name="BtnShortcut" Style="{StaticResource BtnBase}" Content="Recreate desktop shortcut" Margin="0,0,8,0"/>
                </WrapPanel>
              </StackPanel>
            </Border>

            <Border Style="{StaticResource Card}" Padding="22">
              <StackPanel>
                <TextBlock Text="M365 Toolbelt updates" Style="{StaticResource H2}"/>
                <TextBlock x:Name="AboutText" Style="{StaticResource Muted}"/>
                <TextBlock Text="GitHub repository of M365 Toolbelt (owner/M365Toolbelt)" Style="{StaticResource Muted}" Margin="0,12,0,6"/>
                <DockPanel>
                  <Button x:Name="BtnCheckApp" Style="{StaticResource Soft}" DockPanel.Dock="Right" Content="Check for updates" Margin="8,0,0,0"/>
                  <TextBox x:Name="RepoBox"/>
                </DockPanel>
              </StackPanel>
            </Border>
          </StackPanel>
        </ScrollViewer>

        <!-- Help -->
        <ScrollViewer x:Name="PageHelp" VerticalScrollBarVisibility="Auto" Visibility="Collapsed" Margin="32,0,32,0">
          <StackPanel x:Name="HelpContent" Margin="0,4,0,24" MaxWidth="860" HorizontalAlignment="Left"/>
        </ScrollViewer>
      </Grid>

      <!-- Activity panel -->
      <Border x:Name="Activity" Grid.Row="2" Style="{StaticResource Card}" Margin="32,0,32,20" Padding="18,14" Visibility="Collapsed">
        <Border.Effect><DropShadowEffect BlurRadius="24" ShadowDepth="4" Direction="270" Opacity="0.12"/></Border.Effect>
        <StackPanel>
          <DockPanel>
            <Button x:Name="ActClose" Style="{StaticResource IconBtn}" Content="&#xE711;" DockPanel.Dock="Right" ToolTip="Hide"/>
            <Button x:Name="ActLogToggle" Style="{StaticResource Ghost}" DockPanel.Dock="Right" Padding="10,6" Foreground="{DynamicResource Accent}" Content="Show details" Margin="0,0,4,0"/>
            <TextBlock x:Name="ActIcon" Text="&#xE896;" FontFamily="{StaticResource Icons}" FontSize="18" Foreground="{DynamicResource Accent}" VerticalAlignment="Center" Margin="0,0,12,0"/>
            <StackPanel VerticalAlignment="Center">
              <TextBlock x:Name="ActTitle" Text="Working…" FontWeight="SemiBold" FontSize="14"/>
              <TextBlock x:Name="ActStatus" Text="" Foreground="{DynamicResource Fg2}" FontSize="12" TextTrimming="CharacterEllipsis" Margin="0,2,0,0"/>
            </StackPanel>
          </DockPanel>
          <Grid Margin="0,12,0,0" Height="8">
            <Border CornerRadius="4" Background="{DynamicResource Surface2}"/>
            <Border x:Name="ActBar" CornerRadius="4" Background="{DynamicResource Accent}" HorizontalAlignment="Left" Width="0"/>
          </Grid>
          <TextBox x:Name="ActLog" Visibility="Collapsed" Margin="0,12,0,0" Height="180" IsReadOnly="True" FontFamily="Cascadia Mono, Consolas" FontSize="12"
                   VerticalScrollBarVisibility="Auto" TextWrapping="NoWrap" HorizontalScrollBarVisibility="Auto" VerticalContentAlignment="Top"/>
        </StackPanel>
      </Border>

      <!-- Toast -->
      <Border x:Name="Toast" Grid.RowSpan="3" HorizontalAlignment="Center" VerticalAlignment="Top" Margin="0,18,0,0" CornerRadius="12" Background="{DynamicResource Fg}" Padding="18,10" Visibility="Collapsed">
        <Border.Effect><DropShadowEffect BlurRadius="20" ShadowDepth="3" Direction="270" Opacity="0.2"/></Border.Effect>
        <TextBlock x:Name="ToastText" Foreground="{DynamicResource Bg}" FontWeight="SemiBold"/>
      </Border>
    </Grid>

    <!-- ===== Add tool dialog (overlay) ===== -->
    <Grid x:Name="AddOverlay" Grid.ColumnSpan="2" Background="{DynamicResource Backdrop}" Visibility="Collapsed">
      <Border Style="{StaticResource Card}" Width="640" VerticalAlignment="Center" HorizontalAlignment="Center" Padding="26,22,14,22" Margin="0,24" BorderThickness="0">
        <Border.Effect><DropShadowEffect BlurRadius="40" ShadowDepth="8" Direction="270" Opacity="0.25"/></Border.Effect>
        <ScrollViewer VerticalScrollBarVisibility="Auto">
        <StackPanel Margin="0,0,12,0">
          <DockPanel>
            <Button x:Name="AddClose" Style="{StaticResource IconBtn}" Content="&#xE711;" DockPanel.Dock="Right"/>
            <TextBlock Text="Add a tool" FontSize="22" FontWeight="Bold"/>
          </DockPanel>
          <WrapPanel Margin="0,14,0,6">
            <RadioButton x:Name="AddModeLink" Style="{StaticResource Chip}" GroupName="addmode" IsChecked="True" Content="From a link"/>
            <RadioButton x:Name="AddModeCmd" Style="{StaticResource Chip}" GroupName="addmode" Content="PowerShell command"/>
          </WrapPanel>

          <StackPanel x:Name="LinkPanel">
            <TextBlock Style="{StaticResource Muted}" Margin="0,0,0,8">Paste a <Bold>GitHub repository</Bold>, a <Bold>PowerShell Gallery</Bold> link or just a package name. M365 Toolbelt figures out the rest.</TextBlock>
            <DockPanel>
              <Button x:Name="BtnDetect" Style="{StaticResource Primary}" DockPanel.Dock="Right" Content="Detect" Margin="8,0,0,0"/>
              <TextBox x:Name="AddSource"/>
            </DockPanel>
            <TextBlock Style="{StaticResource Muted}" FontSize="12" Margin="2,6,0,0" Text="e.g. https://github.com/Micke-K/IntuneManagement  ·  powershellgallery.com/packages/IntuneAssignmentChecker  ·  DeviceOffboardingManager"/>
            <TextBlock x:Name="DetectStatus" Margin="2,10,0,0" TextWrapping="Wrap" Visibility="Collapsed"/>
          </StackPanel>

          <StackPanel x:Name="DetailPanel" Margin="0,8,0,0">
            <Grid Margin="0,8,0,0">
              <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="16"/><ColumnDefinition/></Grid.ColumnDefinitions>
              <StackPanel>
                <TextBlock Text="Name" Style="{StaticResource Muted}" Margin="0,0,0,6"/>
                <TextBox x:Name="AddName"/>
              </StackPanel>
              <StackPanel Grid.Column="2">
                <TextBlock Text="Category" Style="{StaticResource Muted}" Margin="0,0,0,6"/>
                <TextBox x:Name="AddCategory"/>
              </StackPanel>
            </Grid>
            <WrapPanel x:Name="CategorySuggest" Margin="0,8,0,0"/>
            <TextBlock x:Name="LaunchLabel" Text="Start script" Style="{StaticResource Muted}" Margin="0,6,0,6"/>
            <TextBox x:Name="AddLaunch"/>
            <WrapPanel x:Name="LaunchSuggest" Margin="0,8,0,0"/>
            <Grid Margin="0,6,0,0">
              <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="16"/><ColumnDefinition/></Grid.ColumnDefinitions>
              <StackPanel>
                <TextBlock x:Name="ArgsLabel" Text="Arguments (optional)" Style="{StaticResource Muted}" Margin="0,0,0,6"/>
                <TextBox x:Name="AddArgs"/>
              </StackPanel>
              <StackPanel Grid.Column="2">
                <TextBlock Text="Required modules (optional, comma separated)" Style="{StaticResource Muted}" Margin="0,0,0,6"/>
                <TextBox x:Name="AddRequires"/>
              </StackPanel>
            </Grid>
            <TextBlock Text="Runs in" Style="{StaticResource Muted}" Margin="0,12,0,8"/>
            <WrapPanel>
              <RadioButton x:Name="HostPwsh" Style="{StaticResource Chip}" GroupName="host" Content="PowerShell 7" IsChecked="True"/>
              <RadioButton x:Name="HostWin" Style="{StaticResource Chip}" GroupName="host" Content="Windows PowerShell 5.1"/>
              <CheckBox x:Name="AddNoExit" Style="{StaticResource Switch}" Margin="14,0,8,8" VerticalAlignment="Center"/>
              <TextBlock Text="Keep console open" VerticalAlignment="Center" Margin="0,0,0,8"/>
            </WrapPanel>
            <TextBlock Text="Icon" Style="{StaticResource Muted}" Margin="0,8,0,8"/>
            <WrapPanel x:Name="IconPicker"/>
          </StackPanel>

          <DockPanel Margin="0,18,0,0">
            <Button x:Name="AddGoCatalog" Style="{StaticResource Ghost}" Foreground="{DynamicResource Accent}" Padding="8,8" Content="Browse the catalog instead"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
              <Button x:Name="AddCancel" Style="{StaticResource BtnBase}" Content="Cancel" Margin="0,0,8,0"/>
              <Button x:Name="AddConfirm" Style="{StaticResource Primary}">
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="&#xE896;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center" Margin="0,0,8,0"/>
                  <TextBlock Text="Add &amp; install"/>
                </StackPanel>
              </Button>
            </StackPanel>
          </DockPanel>
        </StackPanel>
        </ScrollViewer>
      </Border>
    </Grid>
  </Grid>
</Window>
'@
#endregion

#region Window + helpers -------------------------------------------------------------------

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in $xaml.SelectNodes("//*[@*[local-name()='Name']]")) {
    $name = $n.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($name -and -not $ui.ContainsKey($name)) { $el = $win.FindName($name); if ($el) { $ui[$name] = $el } }
}

$paths = Get-TbPaths
$app = Get-TbAppInfo
$icoPath = Join-Path $paths.Assets 'M365Toolbelt.ico'
$logoPath = Join-Path $paths.Assets 'logo.png'
if (Test-Path $icoPath) { try { $win.Icon = [System.Windows.Media.Imaging.BitmapFrame]::Create([Uri]$icoPath) } catch {} }
if (Test-Path $logoPath) { $ui.Logo.Source = New-Object System.Windows.Media.Imaging.BitmapImage ([Uri]$logoPath) }
$ui.VersionLabel.Text = "v$($app.Version)"

function New-Brush([string]$Hex, [int]$Alpha = 255) {
    $c = [System.Windows.Media.ColorConverter]::ConvertFromString($Hex)
    $b = New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.Color]::FromArgb([byte]$Alpha, $c.R, $c.G, $c.B))
    $b.Freeze(); return $b
}

function New-IconBrush([string]$Hex) {
    $c = [System.Windows.Media.ColorConverter]::ConvertFromString($Hex)
    $light = [System.Windows.Media.Color]::FromRgb([byte]($c.R + (255 - $c.R) * 0.35), [byte]($c.G + (255 - $c.G) * 0.35), [byte]($c.B + (255 - $c.B) * 0.35))
    $b = New-Object System.Windows.Media.LinearGradientBrush $light, $c, (New-Object System.Windows.Point 0, 0), (New-Object System.Windows.Point 1, 1)
    $b.Freeze(); return $b
}

$script:Glyphs = [ordered]@{
    intune = 0xE977; devices = 0xE7F8; offboard = 0xE74D; assignment = 0xF0E3; report = 0xE9F9; diagnostics = 0xE9D9
    shield = 0xEA18; graph = 0xE774; mail = 0xE715; teams = 0xE716; sharepoint = 0xE8F1; cloud = 0xE753
    terminal = 0xE756; script = 0xE943; wrench = 0xE90F; package = 0xE7B8; key = 0xE8D7; users = 0xE902
    search = 0xE721; chart = 0xE9D2; folder = 0xE8B7; fingerprint = 0xE928
}
$script:Palette = '#06B6D4', '#0EA5E9', '#3B82F6', '#6366F1', '#8B5CF6', '#14B8A6', '#10B981', '#F59E0B', '#F43F5E', '#EC4899'

function Get-Glyph([string]$Key) {
    $code = $script:Glyphs[$Key]
    if (-not $code) { $code = $script:Glyphs['script'] }
    return [string][char]$code
}

function Get-AutoColor([string]$Name) {
    $sum = 0; foreach ($ch in $Name.ToCharArray()) { $sum += [int]$ch }
    return $script:Palette[$sum % $script:Palette.Count]
}

function Guess-Icon([string]$Text) {
    switch -Regex ($Text) {
        'offboard|retire|wipe'       { return 'offboard' }
        'assign'                     { return 'assignment' }
        'autopilot|device'           { return 'devices' }
        'intune'                     { return 'intune' }
        'exchange|mail'              { return 'mail' }
        'teams'                      { return 'teams' }
        'sharepoint|pnp|spo'         { return 'sharepoint' }
        'zero ?trust|security|defender|conditional' { return 'shield' }
        'log|diagnos|troubleshoot'   { return 'diagnostics' }
        'report|export|document'     { return 'report' }
        'graph'                      { return 'graph' }
        'azure|cloud'                { return 'cloud' }
        'user|group'                 { return 'users' }
    }
    return 'script'
}

#endregion

#region Themes -------------------------------------------------------------------------------

$script:Accents = [ordered]@{
    cyan = '#06B6D4'; sky = '#0EA5E9'; blue = '#3B82F6'; teal = '#14B8A6'; emerald = '#10B981'
    indigo = '#6366F1'; violet = '#8B5CF6'; pink = '#EC4899'; orange = '#F97316'
}
$script:Settings = Get-TbSettings
$script:Dark = $false

function Test-WindowsDark {
    try { return ((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction Stop).AppsUseLightTheme -eq 0) } catch { return $false }
}

function Set-TbTheme {
    $mode = if ($Theme) { $Theme } else { $script:Settings.theme }
    $acc = if ($Accent) { $Accent } else { $script:Settings.accent }
    $script:Dark = ($mode -eq 'dark') -or ($mode -eq 'system' -and (Test-WindowsDark))
    $accHex = $script:Accents[$acc]; if (-not $accHex) { $accHex = $script:Accents['cyan'] }
    $colors = if ($script:Dark) {
        @{ Bg = '#0B1220'; Surface = '#121B2E'; Surface2 = '#1B2740'; Line = '#26344F'; Fg = '#E6EDF7'; Fg2 = '#93A3BC' }
    } else {
        @{ Bg = '#F4F7FA'; Surface = '#FFFFFF'; Surface2 = '#F1F5F9'; Line = '#E2E8F0'; Fg = '#0F172A'; Fg2 = '#64748B' }
    }
    $set = { param($key, [System.Windows.Media.Brush]$brush) $win.Resources[$key] = $brush }
    foreach ($k in $colors.Keys) { & $set $k (New-Brush $colors[$k]) }
    if ($script:Dark) { & $set 'Backdrop' (New-Brush '#000000' 150); & $set 'AccentSoft' (New-Brush $accHex 46) }
    else { & $set 'Backdrop' (New-Brush '#0F172A' 110); & $set 'AccentSoft' (New-Brush $accHex 34) }
    & $set 'Accent' (New-Brush $accHex)
    & $set 'AccentFg' (New-Brush '#FFFFFF')
    $ui.ThemeLight.IsChecked = ($mode -eq 'light'); $ui.ThemeDark.IsChecked = ($mode -eq 'dark'); $ui.ThemeSystem.IsChecked = ($mode -eq 'system')
    Update-AccentPanel $acc
}

function Update-AccentPanel([string]$Current) {
    $ui.AccentPanel.Children.Clear()
    foreach ($k in $script:Accents.Keys) {
        $b = New-Object System.Windows.Controls.Border
        $b.Width = 34; $b.Height = 34; $b.CornerRadius = 17; $b.Margin = '0,0,10,0'; $b.Cursor = 'Hand'
        $b.Background = New-Brush $script:Accents[$k]
        $b.BorderThickness = 3
        $b.BorderBrush = if ($k -eq $Current) { $win.Resources['Fg'] } else { [System.Windows.Media.Brushes]::Transparent }
        $b.ToolTip = (Get-Culture).TextInfo.ToTitleCase($k)
        $b.Tag = $k
        if ($k -eq $Current) {
            $t = New-Object System.Windows.Controls.TextBlock
            $t.Text = [string][char]0xE73E; $t.FontFamily = $win.Resources['Icons']; $t.Foreground = [System.Windows.Media.Brushes]::White
            $t.HorizontalAlignment = 'Center'; $t.VerticalAlignment = 'Center'; $t.FontSize = 13
            $b.Child = $t
        }
        $b.Add_MouseLeftButtonUp({ param($s, $e) Set-TbSetting 'accent' $s.Tag; $script:Settings = Get-TbSettings; Set-TbTheme; Update-AllViews })
        [void]$ui.AccentPanel.Children.Add($b)
    }
}

function Get-StatusStyle([string]$Status) {
    $kind = switch ($Status) {
        { $_ -in 'up to date', 'installed' } { 'ok' }
        'update available' { 'update' }
        { $_ -in 'not installed', 'check failed', 'PowerShell 7 missing' } { 'missing' }
        'command' { 'info' }
        default { 'off' }
    }
    $fg = switch ($kind) {
        'ok'      { if ($script:Dark) { '#34D399' } else { '#059669' } }
        'update'  { if ($script:Dark) { '#FBBF24' } else { '#B45309' } }
        'missing' { if ($script:Dark) { '#F87171' } else { '#DC2626' } }
        'info'    { $null }
        default   { if ($script:Dark) { '#94A3B8' } else { '#64748B' } }
    }
    if (-not $fg) { return @{ Fg = $win.Resources['Accent']; Bg = $win.Resources['AccentSoft'] } }
    return @{ Fg = (New-Brush $fg); Bg = (New-Brush $fg 34) }
}

#endregion

#region Data -> view models ------------------------------------------------------------------

$script:ToolStatus = @()
$script:ModuleStatus = @()
$script:Category = 'All'

function Get-ToolIconImage($Def) {
    $file = Get-TbProp $Def 'iconFile'
    if (-not $file) { return $null }
    $folder = Get-TbToolFolder $Def
    if (-not $folder) { return $null }
    $p = Join-Path $folder $file
    if (-not (Test-Path $p)) { return $null }
    try {
        if ($p -match '\.ico$') {
            $dec = New-Object System.Windows.Media.Imaging.IconBitmapDecoder ([Uri]$p), 'None', 'OnLoad'
            return ($dec.Frames | Sort-Object PixelWidth -Descending | Select-Object -First 1)
        }
        return New-Object System.Windows.Media.Imaging.BitmapImage ([Uri]$p)
    } catch { return $null }
}

function Update-ToolCards {
    $defs = @(Get-TbTools)
    $statusById = @{}; foreach ($s in $script:ToolStatus) { $statusById[$s.Id] = $s }
    $q = $ui.Search.Text.Trim()

    # category chips
    $cats = @('All') + @($defs | ForEach-Object { [string](Get-TbProp $_ 'category' 'Other') } | Sort-Object -Unique)
    if ($cats -notcontains $script:Category) { $script:Category = 'All' }
    $ui.CategoryChips.Children.Clear()
    foreach ($c in $cats) {
        $rb = New-Object System.Windows.Controls.RadioButton
        $rb.Style = $win.Resources['Chip']; $rb.GroupName = 'cat'; $rb.Content = $c; $rb.IsChecked = ($c -eq $script:Category)
        $rb.Add_Checked({ param($s, $e) $script:Category = [string]$s.Content; [void]$win.Dispatcher.BeginInvoke([action] { Update-ToolCards }) })
        [void]$ui.CategoryChips.Children.Add($rb)
    }

    $items = New-Object System.Collections.ArrayList
    foreach ($d in ($defs | Sort-Object { Get-TbProp $_ 'category' 'Other' }, name)) {
        $cat = [string](Get-TbProp $d 'category' 'Other')
        if ($script:Category -ne 'All' -and $cat -ne $script:Category) { continue }
        if ($q -and ("$($d.name) $cat $(Get-TbProp $d 'description' '')" -notmatch [regex]::Escape($q))) { continue }
        $st = $statusById[$d.id]
        $status = if ($st) { $st.Status } else { '…' }
        $type = Get-TbToolType $d
        $color = Get-TbProp $d 'color' (Get-AutoColor $d.name)
        $img = Get-ToolIconImage $d
        $ss = Get-StatusStyle $status
        $needsInstall = $status -eq 'not installed'
        $ver = ''
        if ($st -and $st.Installed) { $ver = "v$($st.Installed)"; if ($st.Status -eq 'update available') { $ver += " → $($st.Latest)" } }
        $hostShort = if ((Get-TbProp $d 'host' 'powershell') -eq 'pwsh') { 'PS 7' } else { 'PS 5.1' }
        $author = Get-TbProp $d 'author'
        $sub = "$cat · $hostShort" + $(if ($author) { " · $author" } else { '' })
        [void]$items.Add([pscustomobject]@{
            Id = $d.id; Name = $d.name; Sub = $sub; Description = [string](Get-TbProp $d 'description' '')
            Glyph = Get-Glyph (Get-TbProp $d 'icon' 'script')
            IconBrush = [System.Windows.Media.Brush]$(if ($img) { New-Brush $color 40 } else { New-IconBrush $color })
            IconImage = [System.Windows.Media.ImageSource]$img; GlyphVis = $(if ($img) { 'Collapsed' } else { 'Visible' }); ImageVis = $(if ($img) { 'Visible' } else { 'Collapsed' })
            StatusText = $status; StatusBg = [System.Windows.Media.Brush]$ss.Bg; StatusFg = [System.Windows.Media.Brush]$ss.Fg; VersionText = $ver
            PrimaryAction = $(if ($needsInstall) { 'install' } else { 'launch' })
            PrimaryText = $(if ($needsInstall) { 'Install' } else { 'Open' })
            PrimaryGlyph = $(if ($needsInstall) { [string][char]0xE896 } else { [string][char]0xE768 })
            UpdateVis = $(if ($status -eq 'update available') { 'Visible' } else { 'Collapsed' })
            CardVis = 'Visible'; AddVis = 'Collapsed'
        })
    }
    if (-not $q) { [void]$items.Add([pscustomobject]@{ Id = ''; CardVis = 'Collapsed'; AddVis = 'Visible' }) }
    $ui.ToolCards.ItemsSource = $items

    $n = @($defs).Count
    $upd = @($script:ToolStatus | Where-Object { $_.Status -eq 'update available' }).Count
    $script:SubTools = "$n tools" + $(if ($upd) { " · $upd update$(if ($upd -gt 1) {'s'}) available" } else { '' })
    if ($script:PageName -eq 'tools') { $ui.PageSub.Text = $script:SubTools }
}

function Update-CatalogCards {
    $have = @(Get-TbTools | ForEach-Object { $_.id })
    $q = $ui.Search.Text.Trim()
    $items = New-Object System.Collections.ArrayList
    foreach ($c in Get-TbCatalog) {
        if ($q -and ("$($c.name) $($c.category) $($c.description) $($c.author)" -notmatch [regex]::Escape($q))) { continue }
        $added = $have -contains $c.id
        $hostShort = if ($c.host -eq 'pwsh') { 'PS 7' } else { 'PS 5.1' }
        [void]$items.Add([pscustomobject]@{
            Id = $c.id; Name = $c.name; Sub = "$($c.category) · $hostShort · by $($c.author)"
            Description = $c.description; Glyph = Get-Glyph $c.icon
            IconBrush = [System.Windows.Media.Brush](New-IconBrush (Get-TbProp $c 'color' (Get-AutoColor $c.name)))
            CanAdd = (-not $added); ButtonText = $(if ($added) { 'Added' } else { 'Add' })
            ButtonGlyph = $(if ($added) { [string][char]0xE73E } else { [string][char]0xE710 })
        })
    }
    $ui.CatalogCards.ItemsSource = $items
}

function Update-ModuleRows {
    $items = New-Object System.Collections.ArrayList
    foreach ($m in $script:ModuleStatus) {
        $ss = Get-StatusStyle $m.Status
        $ver = if ($m.Installed -and $m.Latest -and $m.Status -eq 'update available') { "$($m.Installed) → $($m.Latest)" }
               elseif ($m.Installed) { "v$($m.Installed)" } elseif ($m.Latest) { "latest $($m.Latest)" } else { '' }
        [void]$items.Add([pscustomobject]@{
            Name = $m.Name; Description = $m.Description; Enabled = [bool]$m.Enabled
            HostText = $(if ($m.Host -eq 'pwsh') { 'PS 7' } else { 'PS 5.1' })
            VersionText = $ver; StatusText = $m.Status; StatusBg = [System.Windows.Media.Brush]$ss.Bg; StatusFg = [System.Windows.Media.Brush]$ss.Fg
            ButtonText = $(if ($m.Status -eq 'update available') { 'Update' } elseif ($m.Installed) { 'Reinstall' } else { 'Install' })
        })
    }
    $ui.ModuleRows.ItemsSource = $items
    $miss = @($script:ModuleStatus | Where-Object { $_.Status -in 'not installed', 'update available' }).Count
    $script:SubModules = "$(@($script:ModuleStatus).Count) modules" + $(if ($miss) { " · $miss need attention" } else { ' · all good' })
    if ($script:PageName -eq 'modules') { $ui.PageSub.Text = $script:SubModules }
}

function Update-AllViews { Update-ToolCards; Update-CatalogCards; Update-ModuleRows }

#endregion

#region Async work (background runspaces) -------------------------------------------------------

$script:Async = New-Object System.Collections.ArrayList

function Start-TbAsync {
    # Runs $Script (as text) in a background runspace with the M365 Toolbelt module loaded.
    param([scriptblock]$Script, [object[]]$Arguments = @(), [scriptblock]$OnDone)
    $ps = [powershell]::Create()
    [void]$ps.AddScript("Import-Module '$($ModPath -replace "'", "''")' -Force")
    [void]$ps.AddStatement().AddScript($Script.ToString())
    foreach ($a in $Arguments) { [void]$ps.AddArgument($a) }
    [void]$script:Async.Add(@{ PS = $ps; Handle = $ps.BeginInvoke(); OnDone = $OnDone })
}

$script:Refreshing = $false
function Start-Refresh([switch]$Offline) {
    if ($script:Refreshing) { return }
    $script:Refreshing = $true
    $ui.BtnRefresh.IsEnabled = $false
    if (-not $Offline) { Show-Toast 'Checking GitHub and PowerShell Gallery for new versions…' }
    Start-TbAsync -Arguments @([bool]$Offline) -Script {
        param($off)
        [pscustomobject]@{ Tools = @(Get-TbToolStatus -Offline:$off); Modules = @(Get-TbModuleStatus -Offline:$off) }
    } -OnDone {
        param($res, $err)
        $script:Refreshing = $false
        $ui.BtnRefresh.IsEnabled = $true
        if ($err) { Show-Toast "Version check failed: $err"; return }
        $script:ToolStatus = @($res.Tools); $script:ModuleStatus = @($res.Modules)
        Update-AllViews
        if ($script:LastRefreshOffline -and -not $Snapshot) { $script:LastRefreshOffline = $false; Start-Refresh }
    }
    $script:LastRefreshOffline = [bool]$Offline
}

#endregion

#region Operations (install / update) with progress ----------------------------------------------

$script:Op = $null

function Start-TbOperation([string]$Title, [string[]]$CliArgs) {
    if ($script:Op) { Show-Toast 'Another task is still running - please wait.'; return }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = Get-TbHostPath 'powershell'
    $psi.Arguments = "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$CliPath`" " + ($CliArgs -join ' ')
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.EnvironmentVariables['TOOLBELT_PIPE'] = '1'
    if ($env:TOOLBELT_HOME) { $psi.EnvironmentVariables['TOOLBELT_HOME'] = $env:TOOLBELT_HOME }
    $proc = [System.Diagnostics.Process]::Start($psi)
    $errTask = $proc.StandardError.ReadToEndAsync()
    $queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
    $reader = [powershell]::Create()
    [void]$reader.AddScript({ param($p, $q) while ($null -ne ($l = $p.StandardOutput.ReadLine())) { $q.Enqueue($l) } }).AddArgument($proc).AddArgument($queue)
    $script:Op = @{ Proc = $proc; Queue = $queue; Reader = $reader; Handle = $reader.BeginInvoke(); ErrTask = $errTask; Title = $Title; Errors = 0; Log = New-Object System.Text.StringBuilder }

    $ui.ActTitle.Text = $Title
    $ui.ActStatus.Text = 'Starting…'
    $ui.ActIcon.Text = [string][char]0xE896
    $ui.ActIcon.Foreground = $win.Resources['Accent']
    $ui.ActBar.Width = 0
    $ui.ActLog.Text = ''
    $ui.Activity.Visibility = 'Visible'
    $script:ActHideAt = $null
}

function Set-ActivityProgress([double]$Fraction) {
    $track = $ui.ActBar.Parent.ActualWidth
    if ($track -le 0) { $track = 600 }
    $ui.ActBar.Width = [Math]::Max(0, [Math]::Min(1, $Fraction)) * $track
}

function Add-ActivityLog([string]$Text) {
    [void]$script:Op.Log.AppendLine($Text)
    $ui.ActLog.AppendText("$Text`r`n")
    $ui.ActLog.ScrollToEnd()
}

function Receive-OperationOutput {
    $op = $script:Op
    if (-not $op) { return }
    $line = $null
    $count = 0
    while ($count -lt 200 -and $op.Queue.TryDequeue([ref]$line)) {
        $count++
        if ($line -match '^@@P\|(-?\d+)\|(\d+)\|([^|]*)\|(.*)$') {
            $cur = [int]$Matches[1]; $tot = [int]$Matches[2]
            if ($tot -gt 0) { Set-ActivityProgress ($cur / $tot); $ui.ActStatus.Text = "$($Matches[3]) · $cur of $tot · $($Matches[4])" }
            elseif ($cur -ge 0) { $ui.ActStatus.Text = "$($Matches[3]) · $($Matches[4])" }
        } elseif ($line -match '^@@L\|(\w+)\|(.*)$') {
            $lvl = $Matches[1]; $msg = $Matches[2]
            if ($lvl -eq 'error') { $op.Errors++ }
            $prefix = @{ ok = '✓ '; error = '✗ '; warn = '! '; step = '› '; info = '  ' }[$lvl]
            Add-ActivityLog "$prefix$msg"
        } elseif ($line.Trim()) {
            Add-ActivityLog "  $line"
        }
    }
    if ($op.Handle.IsCompleted -and $op.Queue.IsEmpty) {
        try { $op.Reader.EndInvoke($op.Handle) } catch {}
        $op.Reader.Dispose()
        $op.Proc.WaitForExit(5000) | Out-Null
        $stderr = ''; try { $stderr = $op.ErrTask.Result } catch {}
        if ($stderr -and $stderr.Trim()) { foreach ($l in ($stderr -split "`r?`n" | Where-Object { $_.Trim() })) { Add-ActivityLog "✗ $l"; $op.Errors++ } }
        Set-ActivityProgress 1
        if ($op.Errors) {
            $ui.ActTitle.Text = "$($op.Title) - finished with $($op.Errors) problem$(if ($op.Errors -gt 1) {'s'})"
            $ui.ActStatus.Text = 'Open the details to see what went wrong.'
            $ui.ActIcon.Text = [string][char]0xE7BA; $ui.ActIcon.Foreground = New-Brush '#F59E0B'
            $ui.ActLog.Visibility = 'Visible'; $ui.ActLogToggle.Content = 'Hide details'
        } else {
            $ui.ActTitle.Text = "$($op.Title) - done"
            $ui.ActStatus.Text = 'Everything finished successfully.'
            $ui.ActIcon.Text = [string][char]0xE73E; $ui.ActIcon.Foreground = New-Brush '#10B981'
            $script:ActHideAt = (Get-Date).AddSeconds(6)
        }
        $script:Op = $null
        Start-Refresh
    }
}

#endregion

#region UI actions ------------------------------------------------------------------------------

function Show-Toast([string]$Text) {
    $ui.ToastText.Text = $Text
    $ui.Toast.Visibility = 'Visible'
    $script:ToastHideAt = (Get-Date).AddSeconds(3.5)
}

function Show-Error([string]$Text) { [void][System.Windows.MessageBox]::Show($win, $Text, 'M365 Toolbelt', 'OK', 'Error') }

function Get-ToolDef([string]$Id) { Get-TbTools | Where-Object { $_.id -eq $Id } | Select-Object -First 1 }

function Invoke-ToolAction([string]$Action, [string]$Id, $Source) {
    $t = Get-ToolDef $Id
    try {
        switch ($Action) {
            'launch'  { if ($t) { Start-TbTool $t; Show-Toast "Starting $($t.name)…" } }
            'install' { if ($t) { Start-TbOperation "Installing $($t.name)" @('tools', '-Id', $t.id) } }
            'update'  { if ($t) { Start-TbOperation "Updating $($t.name)" @('tools', '-Id', $t.id) } }
            'add'     { Show-AddDialog }
            'more'    { Show-ToolMenu $t $Source }
        }
    } catch { Show-Error $_.Exception.Message }
}

function Show-ToolMenu($Tool, $Anchor) {
    if (-not $Tool) { return }
    $cm = New-Object System.Windows.Controls.ContextMenu
    $add = {
        param($header, [int]$glyph, $action)
        $mi = New-Object System.Windows.Controls.MenuItem
        $mi.Header = $header
        $ic = New-Object System.Windows.Controls.TextBlock; $ic.Text = [string][char]$glyph; $ic.FontFamily = $win.Resources['Icons']
        $mi.Icon = $ic
        $mi.Tag = @{ Action = $action; Id = $Tool.id }
        $mi.Add_Click({ param($s, $e) Invoke-MenuAction $s.Tag.Action $s.Tag.Id })
        [void]$cm.Items.Add($mi)
    }
    & $add 'Open' 0xE768 'launch'
    & $add 'Reinstall' 0xE72C 'reinstall'
    if (Get-TbToolFolder $Tool) { & $add 'Open folder' 0xE838 'folder' }
    if (Get-TbProp $Tool 'url') { & $add 'Project page' 0xE8A7 'page' }
    & $add 'Edit tools.json' 0xE70F 'edit'
    [void]$cm.Items.Add((New-Object System.Windows.Controls.Separator))
    & $add 'Remove from toolbelt' 0xE74D 'remove'
    $cm.PlacementTarget = $Anchor
    $cm.Placement = 'Bottom'
    $cm.IsOpen = $true
}

function Invoke-MenuAction([string]$Action, [string]$Id) {
    $t = Get-ToolDef $Id
    if (-not $t) { return }
    try {
        switch ($Action) {
            'launch'    { Start-TbTool $t; Show-Toast "Starting $($t.name)…" }
            'reinstall' { Start-TbOperation "Reinstalling $($t.name)" @('tools', '-Id', $t.id, '-Force') }
            'folder'    { Start-Process explorer.exe (Get-TbToolFolder $t) }
            'page'      { Start-Process $t.url }
            'edit'      { Start-Process notepad.exe (Join-Path (Get-TbPaths).Config 'tools.json') }
            'remove' {
                $r = [System.Windows.MessageBox]::Show($win, "Remove '$($t.name)' from your toolbelt?`n`nDownloaded files in the M365 Toolbelt folder are deleted. Modules stay installed.", 'M365 Toolbelt', 'YesNo', 'Question')
                if ($r -eq 'Yes') { Remove-TbTool $t.id; $script:ToolStatus = @($script:ToolStatus | Where-Object { $_.Id -ne $t.id }); Update-AllViews; Show-Toast "$($t.name) removed" }
            }
        }
    } catch { Show-Error $_.Exception.Message }
}

function Set-Page([string]$Name) {
    $script:PageName = $Name
    foreach ($p in 'PageTools', 'PageCatalog', 'PageModules', 'PageSettings', 'PageHelp') { $ui[$p].Visibility = 'Collapsed' }
    $showSearch = $Name -in 'tools', 'catalog'
    $ui.SearchBox.Visibility = $(if ($showSearch) { 'Visible' } else { 'Collapsed' })
    $ui.BtnUpdateAll.Visibility = $(if ($Name -in 'tools', 'modules') { 'Visible' } else { 'Collapsed' })
    $ui.BtnRefresh.Visibility = $(if ($Name -in 'tools', 'modules') { 'Visible' } else { 'Collapsed' })
    $ui.BtnAdd.Visibility = $(if ($Name -in 'tools', 'catalog') { 'Visible' } else { 'Collapsed' })
    switch ($Name) {
        'tools'    { $ui.PageTools.Visibility = 'Visible'; $ui.PageTitle.Text = 'My tools'; $ui.PageSub.Text = $script:SubTools; $ui.BtnUpdateAllText.Text = 'Update all'; $ui.NavTools.IsChecked = $true }
        'catalog'  { $ui.PageCatalog.Visibility = 'Visible'; $ui.PageTitle.Text = 'Catalog'; $ui.PageSub.Text = 'Community tools for M365 and Intune admins'; $ui.NavCatalog.IsChecked = $true }
        'modules'  { $ui.PageModules.Visibility = 'Visible'; $ui.PageTitle.Text = 'PowerShell modules'; $ui.PageSub.Text = $script:SubModules; $ui.BtnUpdateAllText.Text = 'Update enabled'; $ui.NavModules.IsChecked = $true }
        'settings' { $ui.PageSettings.Visibility = 'Visible'; $ui.PageTitle.Text = 'Settings'; $ui.PageSub.Text = 'Make M365 Toolbelt yours'; $ui.NavSettings.IsChecked = $true; Update-SettingsPage }
        'help'     { $ui.PageHelp.Visibility = 'Visible'; $ui.PageTitle.Text = 'Help & guide'; $ui.PageSub.Text = 'Everything you need in two minutes'; $ui.NavHelp.IsChecked = $true }
    }
}

function Update-SettingsPage {
    $p = Get-TbPaths
    $ui.ConfigPath.Text = $p.Config
    $pw = Get-TbHostPath 'pwsh'
    $ui.PwshStatus.Text = if ($pw) { "PowerShell 7: $pw" } else { 'PowerShell 7 is not installed. Tools marked "PS 7" need it.' }
    $ui.BtnInstallPwsh.Visibility = $(if ($pw) { 'Collapsed' } else { 'Visible' })
    $a = Get-TbAppInfo
    $ui.AboutText.Text = "M365 Toolbelt $($a.Version) · data folder: $($p.Data)"
    $ui.RepoBox.Text = $a.Repo
}

#endregion

#region Add tool dialog ----------------------------------------------------------------------------

$script:Proposal = $null
$script:AddIcon = 'script'

function Show-AddDialog {
    $script:Proposal = $null
    $ui.AddModeLink.IsChecked = $true
    $ui.AddSource.Text = ''; $ui.AddName.Text = ''; $ui.AddCategory.Text = ''; $ui.AddLaunch.Text = ''; $ui.AddArgs.Text = ''; $ui.AddRequires.Text = ''
    $ui.AddNoExit.IsChecked = $false; $ui.HostPwsh.IsChecked = $true
    $ui.DetectStatus.Visibility = 'Collapsed'
    $ui.LaunchSuggest.Children.Clear()
    Set-AddMode 'link'
    Set-AddIcon 'script'
    Update-CategorySuggest
    $ui.AddOverlay.Visibility = 'Visible'
    $ui.AddSource.Focus() | Out-Null
}

function Set-AddMode([string]$Mode) {
    $script:AddMode = $Mode
    if ($Mode -eq 'link') {
        $ui.LinkPanel.Visibility = 'Visible'
        $ui.DetailPanel.Visibility = $(if ($script:Proposal) { 'Visible' } else { 'Collapsed' })
        $ui.LaunchLabel.Text = 'Start script'
    } else {
        $ui.LinkPanel.Visibility = 'Collapsed'
        $ui.DetailPanel.Visibility = 'Visible'
        $ui.LaunchLabel.Text = 'Command to run (e.g. Connect-ExchangeOnline)'
        $ui.AddNoExit.IsChecked = $true
        $ui.LaunchSuggest.Children.Clear()
    }
}

function Add-SuggestChip($Panel, [string]$Text, [scriptblock]$OnClick) {
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $win.Resources['BtnBase']; $b.Padding = '10,4'; $b.Margin = '0,0,6,6'; $b.FontWeight = 'Normal'; $b.FontSize = 12
    $b.Content = $Text; $b.Tag = $Text
    $b.Add_Click($OnClick)
    [void]$Panel.Children.Add($b)
}

function Update-CategorySuggest {
    $ui.CategorySuggest.Children.Clear()
    $cats = @(@(Get-TbTools | ForEach-Object { Get-TbProp $_ 'category' 'Other' }) + 'Intune', 'Entra ID', 'Exchange', 'Teams', 'Security', 'Consoles' | Select-Object -Unique)
    foreach ($c in $cats) { Add-SuggestChip $ui.CategorySuggest $c { param($s, $e) $ui.AddCategory.Text = $s.Tag } }
}

function Set-AddIcon([string]$Key) {
    $script:AddIcon = $Key
    $ui.IconPicker.Children.Clear()
    foreach ($k in $script:Glyphs.Keys) {
        $b = New-Object System.Windows.Controls.Border
        $b.Width = 36; $b.Height = 36; $b.CornerRadius = 10; $b.Margin = '0,0,6,6'; $b.Cursor = 'Hand'; $b.Tag = $k; $b.ToolTip = $k
        $b.Background = if ($k -eq $Key) { $win.Resources['Accent'] } else { $win.Resources['Surface2'] }
        $t = New-Object System.Windows.Controls.TextBlock
        $t.Text = Get-Glyph $k; $t.FontFamily = $win.Resources['Icons']; $t.FontSize = 16
        $t.HorizontalAlignment = 'Center'; $t.VerticalAlignment = 'Center'
        $t.Foreground = if ($k -eq $Key) { [System.Windows.Media.Brushes]::White } else { $win.Resources['Fg2'] }
        $b.Child = $t
        $b.Add_MouseLeftButtonUp({ param($s, $e) Set-AddIcon $s.Tag })
        [void]$ui.IconPicker.Children.Add($b)
    }
}

function Start-Detect {
    $src = $ui.AddSource.Text.Trim()
    if (-not $src) { return }
    $ui.BtnDetect.IsEnabled = $false
    $ui.DetectStatus.Visibility = 'Visible'
    $ui.DetectStatus.Foreground = $win.Resources['Fg2']
    $ui.DetectStatus.Text = 'Looking it up…'
    Start-TbAsync -Arguments @($src) -Script { param($s) Resolve-TbToolSource $s } -OnDone {
        param($res, $err)
        $ui.BtnDetect.IsEnabled = $true
        if ($err -or -not $res) {
            $ui.DetectStatus.Foreground = New-Brush '#EF4444'
            $ui.DetectStatus.Text = if ($err) { $err } else { 'Nothing found.' }
            return
        }
        $script:Proposal = $res
        $kind = switch ($res.source.type) { 'github' { 'GitHub repository' } 'psgallery-script' { 'PowerShell Gallery script' } 'psgallery-module' { 'PowerShell Gallery module' } }
        $ui.DetectStatus.Foreground = New-Brush '#10B981'
        $ui.DetectStatus.Text = [string][char]0x2713 + " Found a $kind. Check the details below and click Add & install." + $(if ($res.description) { "`n$($res.description)" } else { '' })
        $ui.AddName.Text = $res.name
        $guessText = "$($res.name) $($res.description)"
        $ui.AddCategory.Text = if ($guessText -match 'intune|autopilot') { 'Intune' } elseif ($guessText -match 'exchange') { 'Exchange' } elseif ($guessText -match 'entra|azure ad') { 'Entra ID' } elseif ($guessText -match 'security|zero trust|defender') { 'Security' } else { 'Other' }
        $isCmd = [bool](Get-TbProp $res.launch 'command')
        $ui.LaunchLabel.Text = if ($isCmd) { 'Command to run' } else { 'Start script' }
        $ui.AddLaunch.Text = if ($isCmd) { $res.launch.command } else { [string]$res.launch.file }
        $ui.AddNoExit.IsChecked = $isCmd
        if ($res.host -eq 'pwsh') { $ui.HostPwsh.IsChecked = $true } else { $ui.HostWin.IsChecked = $true }
        $ui.LaunchSuggest.Children.Clear()
        foreach ($c in @($res.candidates | Select-Object -First 12)) { Add-SuggestChip $ui.LaunchSuggest $c { param($s, $e) $ui.AddLaunch.Text = $s.Tag } }
        Set-AddIcon (Guess-Icon $guessText)
        $ui.DetailPanel.Visibility = 'Visible'
    }
}

function Confirm-AddTool {
    try {
        $name = $ui.AddName.Text.Trim()
        if (-not $name) { throw 'Please enter a name.' }
        $launchText = $ui.AddLaunch.Text.Trim()
        $requires = @($ui.AddRequires.Text -split '[,;\s]+' | Where-Object { $_ })
        $hostName = if ($ui.HostPwsh.IsChecked) { 'pwsh' } else { 'powershell' }
        if ($script:AddMode -eq 'cmd') {
            if (-not $launchText) { throw 'Enter the command to run.' }
            $source = [pscustomobject]@{ type = 'none' }
            $launch = [pscustomobject]@{ command = $launchText; noExit = [bool]$ui.AddNoExit.IsChecked }
            $url = $null; $desc = 'Custom command'
        } else {
            if (-not $script:Proposal) { throw 'Paste a link and click Detect first.' }
            $p = $script:Proposal
            $source = $p.source
            if (Get-TbProp $p.launch 'command') { $launch = [pscustomobject]@{ command = $launchText; noExit = [bool]$ui.AddNoExit.IsChecked } }
            else {
                if (-not $launchText) { throw 'Enter the start script (for example Start-Tool.ps1).' }
                $launch = [pscustomobject]@{ file = $launchText; noExit = [bool]$ui.AddNoExit.IsChecked }
            }
            $url = $p.url; $desc = $p.description
        }
        if ($ui.AddArgs.Text.Trim()) { $launch | Add-Member -NotePropertyName arguments -NotePropertyValue $ui.AddArgs.Text.Trim() }
        $tool = [pscustomobject][ordered]@{
            name = $name; category = $(if ($ui.AddCategory.Text.Trim()) { $ui.AddCategory.Text.Trim() } else { 'Other' })
            description = $desc; host = $hostName; icon = $script:AddIcon; color = (Get-AutoColor $name)
            url = $url; source = $source; launch = $launch
        }
        if ($requires) { $tool | Add-Member -NotePropertyName requires -NotePropertyValue $requires }
        if ($script:Proposal -and (Get-TbProp $script:Proposal 'iconFile')) { $tool | Add-Member -NotePropertyName iconFile -NotePropertyValue $script:Proposal.iconFile }
        $tool = Add-TbTool $tool
        $ui.AddOverlay.Visibility = 'Collapsed'
        Set-Page 'tools'
        Update-AllViews
        if ($source.type -ne 'none' -or $requires) { Start-TbOperation "Installing $name" @('tools', '-Id', $tool.id) }
        else { Show-Toast "$name added to your toolbelt" }
    } catch { Show-Error $_.Exception.Message }
}

#endregion

#region Help page ------------------------------------------------------------------------------------

function Add-HelpCard([string]$Title, [int]$Glyph, [object[]]$Blocks) {
    $card = New-Object System.Windows.Controls.Border
    $card.Style = $win.Resources['Card']; $card.Padding = '22'; $card.Margin = '0,0,0,16'
    $sp = New-Object System.Windows.Controls.StackPanel
    $head = New-Object System.Windows.Controls.StackPanel; $head.Orientation = 'Horizontal'; $head.Margin = '0,0,0,10'
    $ic = New-Object System.Windows.Controls.Border; $ic.Width = 34; $ic.Height = 34; $ic.CornerRadius = 10
    $ic.SetResourceReference([System.Windows.Controls.Border]::BackgroundProperty, 'AccentSoft')
    $it = New-Object System.Windows.Controls.TextBlock; $it.Text = [string][char]$Glyph; $it.FontFamily = $win.Resources['Icons']; $it.FontSize = 16
    $it.HorizontalAlignment = 'Center'; $it.VerticalAlignment = 'Center'; $it.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'Accent')
    $ic.Child = $it
    $ht = New-Object System.Windows.Controls.TextBlock; $ht.Text = $Title; $ht.FontSize = 17; $ht.FontWeight = 'SemiBold'; $ht.Margin = '12,0,0,0'; $ht.VerticalAlignment = 'Center'
    [void]$head.Children.Add($ic); [void]$head.Children.Add($ht); [void]$sp.Children.Add($head)
    $step = 0
    foreach ($b in $Blocks) {
        if ($b -is [string] -and $b.StartsWith('#')) {
            # numbered step
            $step++
            $row = New-Object System.Windows.Controls.DockPanel; $row.Margin = '0,6,0,6'
            $num = New-Object System.Windows.Controls.Border; $num.Width = 26; $num.Height = 26; $num.CornerRadius = 13; $num.VerticalAlignment = 'Top'
            $num.SetResourceReference([System.Windows.Controls.Border]::BackgroundProperty, 'Accent')
            $nt = New-Object System.Windows.Controls.TextBlock; $nt.Text = "$step"; $nt.Foreground = [System.Windows.Media.Brushes]::White; $nt.FontWeight = 'Bold'
            $nt.HorizontalAlignment = 'Center'; $nt.VerticalAlignment = 'Center'; $num.Child = $nt
            $tx = New-Object System.Windows.Controls.TextBlock; $tx.Text = $b.Substring(1).Trim(); $tx.TextWrapping = 'Wrap'; $tx.Margin = '12,3,0,0'; $tx.LineHeight = 20
            [void]$row.Children.Add($num); [void]$row.Children.Add($tx); [void]$sp.Children.Add($row)
        } elseif ($b -is [string] -and $b.StartsWith('`')) {
            $code = New-Object System.Windows.Controls.TextBox
            $code.Text = $b.Substring(1).Trim(); $code.IsReadOnly = $true; $code.FontFamily = 'Cascadia Mono, Consolas'; $code.FontSize = 12
            $code.TextWrapping = 'Wrap'; $code.Margin = '0,6,0,6'
            $code.SetResourceReference([System.Windows.Controls.TextBox]::BackgroundProperty, 'Surface2')
            [void]$sp.Children.Add($code)
        } else {
            $tx = New-Object System.Windows.Controls.TextBlock; $tx.Text = [string]$b; $tx.TextWrapping = 'Wrap'; $tx.Margin = '0,4,0,4'; $tx.LineHeight = 20
            $tx.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'Fg2')
            [void]$sp.Children.Add($tx)
        }
    }
    $card.Child = $sp
    [void]$ui.HelpContent.Children.Add($card)
}

function Build-HelpPage {
    $p = Get-TbPaths
    $ui.HelpContent.Children.Clear()
    Add-HelpCard 'Add a tool in 3 steps' 0xE710 @(
        '# Click "Add tool" (top right) or the dashed "Add a tool" card.'
        '# Paste a link: a GitHub repository (https://github.com/owner/repo), a PowerShell Gallery page (https://www.powershellgallery.com/packages/Name) or just the package name. Click Detect.'
        '# M365 Toolbelt finds the start script, the PowerShell version it needs and a matching icon. Adjust anything you like and click "Add & install". Progress is shown at the bottom.'
        'Tip: a tool that is only a command (for example Connect-ExchangeOnline) can be added with the "PowerShell command" option.'
    )
    Add-HelpCard 'Or pick from the catalog' 0xE719 @(
        'The Catalog page lists popular community tools (Intune Management, Intune Assignment Checker, Device Offboarding Manager, Zero Trust Assessment and more). One click on Add installs the tool together with the modules it needs.'
    )
    Add-HelpCard 'Keep everything up to date' 0xE896 @(
        'M365 Toolbelt checks GitHub releases and the PowerShell Gallery every time it starts. Cards with a new version show an update button; "Update all" updates every tool, and on the Modules page every enabled module.'
        'Turn modules on or off with the switch on the Modules page. Only enabled modules are installed by "Update enabled" and on a new PC.'
    )
    Add-HelpCard 'Move to a new PC' 0xE8AB @(
        'Copy the M365 Toolbelt folder (or the release ZIP) to the new PC and double-click Install.cmd. Or install straight from GitHub:'
        '`& ([scriptblock]::Create((irm https://raw.githubusercontent.com/thesamuelgabor/M365Toolbelt/main/install.ps1))) -Repo thesamuelgabor/M365Toolbelt'
        'To bring your own tool list along, keep it in a synced folder: Settings → Sync your tool list.'
    )
    Add-HelpCard 'Where things live' 0xE8B7 @(
        "Your tool list and settings: $($p.Config)"
        "Downloaded GitHub tools: $($p.Tools)"
        'Modules and Gallery scripts are installed for your user (Documents\PowerShell and Documents\WindowsPowerShell), exactly like Install-Module and Install-PSResource do.'
    )
    Add-HelpCard 'Troubleshooting' 0xE9D9 @(
        'A tool does not start: open the card menu (…) → Reinstall, or check the details of the last task in the progress panel.'
        'Scripts are blocked: M365 Toolbelt runs tools with -ExecutionPolicy Bypass for that window only. If your company enforces a policy through Group Policy (for example AllSigned), that policy wins.'
        'GitHub rate limit: GitHub allows 60 anonymous requests per hour. With many tools, set a GITHUB_TOKEN environment variable.'
        'Only add tools you trust - they run with your admin permissions in the tenant.'
    )
}

#endregion

#region Events ---------------------------------------------------------------------------------------

$ui.NavTools.Add_Checked({ Set-Page 'tools' })
$ui.NavCatalog.Add_Checked({ Set-Page 'catalog' })
$ui.NavModules.Add_Checked({ Set-Page 'modules' })
$ui.NavSettings.Add_Checked({ Set-Page 'settings' })
$ui.NavHelp.Add_Checked({ Set-Page 'help' })

$ui.Search.Add_TextChanged({
    $ui.SearchHint.Visibility = $(if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' })
    if ($script:PageName -eq 'catalog') { Update-CatalogCards } else { Update-ToolCards }
})

$ui.BtnRefresh.Add_Click({ Start-Refresh })
$ui.BtnAdd.Add_Click({ Show-AddDialog })
$ui.BtnUpdateAll.Add_Click({
    if ($script:PageName -eq 'modules') { Start-TbOperation 'Updating modules' @('modules') }
    else { Start-TbOperation 'Updating all tools' @('tools') }
})

$clickHandler = [System.Windows.RoutedEventHandler] {
    param($sender, $e)
    $b = $e.OriginalSource
    if ($b -isnot [System.Windows.Controls.Primitives.ButtonBase]) { return }
    $action = $b.Uid; $id = [string]$b.Tag
    if (-not $action) { return }
    if ($sender -eq $ui.ToolCards) { Invoke-ToolAction $action $id $b }
    elseif ($sender -eq $ui.CatalogCards) {
        $c = Get-TbCatalog | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if ($action -eq 'page' -and $c.url) { Start-Process $c.url }
        elseif ($action -eq 'addcatalog' -and $c) {
            try {
                [void](Add-TbTool $c)
                Update-AllViews
                Start-TbOperation "Installing $($c.name)" @('tools', '-Id', $c.id)
            } catch { Show-Error $_.Exception.Message }
        }
    } elseif ($sender -eq $ui.ModuleRows) {
        if ($action -eq 'toggle') { Set-TbModuleEnabled $id ([bool]$b.IsChecked); Start-Refresh -Offline }
        elseif ($action -eq 'install') { Start-TbOperation "Installing $id" @('modules', '-Id', $id, '-Force') }
    }
}
foreach ($ic in $ui.ToolCards, $ui.CatalogCards, $ui.ModuleRows) {
    $ic.AddHandler([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent, $clickHandler)
}
$ui.ToolCards.AddHandler([System.Windows.UIElement]::MouseLeftButtonDownEvent, [System.Windows.Input.MouseButtonEventHandler] {
    param($s, $e)
    if ($e.ClickCount -eq 2) {
        $el = $e.OriginalSource
        while ($el -and $el -isnot [System.Windows.Controls.ItemsControl]) {
            if ($el -is [System.Windows.Controls.Primitives.ButtonBase]) { return }
            try { $el = [System.Windows.Media.VisualTreeHelper]::GetParent($el) } catch { $el = $null }
        }
        $item = $e.OriginalSource.DataContext
        if ($item -and $item.Id -and $item.PrimaryAction -eq 'launch') { Invoke-ToolAction 'launch' $item.Id $null }
    }
}, $true)

# Activity panel
$ui.ActClose.Add_Click({ $ui.Activity.Visibility = 'Collapsed' })
$ui.ActLogToggle.Add_Click({
    if ($ui.ActLog.Visibility -eq 'Visible') { $ui.ActLog.Visibility = 'Collapsed'; $ui.ActLogToggle.Content = 'Show details' }
    else { $ui.ActLog.Visibility = 'Visible'; $ui.ActLogToggle.Content = 'Hide details'; $script:ActHideAt = $null }
})

# Add dialog
$ui.AddClose.Add_Click({ $ui.AddOverlay.Visibility = 'Collapsed' })
$ui.AddCancel.Add_Click({ $ui.AddOverlay.Visibility = 'Collapsed' })
$ui.AddGoCatalog.Add_Click({ $ui.AddOverlay.Visibility = 'Collapsed'; Set-Page 'catalog' })
$ui.AddModeLink.Add_Checked({ Set-AddMode 'link' })
$ui.AddModeCmd.Add_Checked({ Set-AddMode 'cmd' })
$ui.BtnDetect.Add_Click({ Start-Detect })
$ui.AddSource.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { Start-Detect } })
$ui.AddConfirm.Add_Click({ Confirm-AddTool })
$win.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Escape' -and $ui.AddOverlay.Visibility -eq 'Visible') { $ui.AddOverlay.Visibility = 'Collapsed' } })

# Modules page
$ui.BtnEditModules.Add_Click({ Start-Process notepad.exe (Join-Path (Get-TbPaths).Config 'modules.json'); Show-Toast 'Save the file, then click the refresh button.' })

# Settings
$ui.ThemeLight.Add_Click({ Set-TbSetting 'theme' 'light'; $script:Settings = Get-TbSettings; Set-TbTheme; Update-AllViews })
$ui.ThemeDark.Add_Click({ Set-TbSetting 'theme' 'dark'; $script:Settings = Get-TbSettings; Set-TbTheme; Update-AllViews })
$ui.ThemeSystem.Add_Click({ Set-TbSetting 'theme' 'system'; $script:Settings = Get-TbSettings; Set-TbTheme; Update-AllViews })
$ui.BtnConfigBrowse.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Folder for tools.json and modules.json (for example in OneDrive)'
    if ($dlg.ShowDialog() -eq 'OK') {
        $old = (Get-TbPaths).Config
        foreach ($f in 'tools.json', 'modules.json') {
            $target = Join-Path $dlg.SelectedPath $f
            if (-not (Test-Path $target) -and (Test-Path (Join-Path $old $f))) { Copy-Item (Join-Path $old $f) $target }
        }
        Set-TbSetting 'configDir' $dlg.SelectedPath
        Update-SettingsPage; Start-Refresh -Offline
        Show-Toast 'Tool list folder changed'
    }
})
$ui.BtnConfigReset.Add_Click({ Set-TbSetting 'configDir' ''; Initialize-TbConfig; Update-SettingsPage; Start-Refresh -Offline; Show-Toast 'Using the default folder' })
$ui.BtnOpenData.Add_Click({ Start-Process explorer.exe (Get-TbPaths).Config })
$ui.BtnEditTools.Add_Click({ Start-Process notepad.exe (Join-Path (Get-TbPaths).Config 'tools.json') })
$ui.BtnInstallPwsh.Add_Click({ Start-TbOperation 'Installing PowerShell 7' @('setup-pwsh') })
$ui.BtnShortcut.Add_Click({ try { New-TbShortcut -Desktop -StartMenu | Out-Null; Show-Toast 'Shortcut created' } catch { Show-Error $_.Exception.Message } })
$ui.BtnCheckApp.Add_Click({
    $repo = $ui.RepoBox.Text.Trim()
    $repo = if ($repo) { ConvertFrom-TbGitHubUrl $repo } else { '' }
    Set-TbSetting 'repo' ([string]$repo)
    Check-AppUpdate -Manual
})
$ui.AppUpdateBtn.Add_Click({ Start-TbOperation 'Updating M365 Toolbelt' @('selfupdate') ; $script:RestartAfterOp = $true })

function Check-AppUpdate([switch]$Manual) {
    $script:ManualCheck = [bool]$Manual
    Start-TbAsync -Script { Get-TbAppUpdate } -OnDone {
        param($res, $err)
        if ($res) {
            $ui.AppUpdateText.Text = "Update to $($res.Version)"
            $ui.AppUpdateBtn.Visibility = 'Visible'
            if ($script:ManualCheck) { Show-Toast "M365 Toolbelt $($res.Version) is available - see the button in the sidebar" }
        } elseif ($script:ManualCheck) {
            if (-not (Get-TbAppInfo).Repo) { Show-Toast 'Enter the GitHub repository first (owner/M365Toolbelt)' }
            else { Show-Toast 'M365 Toolbelt is up to date' }
        }
    }
}

#endregion

#region Timer --------------------------------------------------------------------------------------

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(150)
$timer.Add_Tick({
    # finished background jobs
    foreach ($job in @($script:Async)) {
        if ($job.Handle.IsCompleted) {
            [void]$script:Async.Remove($job)
            $res = $null; $err = $null
            try {
                $out = $job.PS.EndInvoke($job.Handle)
                if ($job.PS.Streams.Error.Count) { $err = [string]$job.PS.Streams.Error[0].Exception.Message }
                $res = $out | Select-Object -Last 1
            } catch { $err = $_.Exception.InnerException.Message; if (-not $err) { $err = $_.Exception.Message } }
            $job.PS.Dispose()
            if ($job.OnDone) { try { & $job.OnDone $res $err } catch { Show-Toast $_.Exception.Message } }
        }
    }
    # running operation
    if ($script:Op) { Receive-OperationOutput }
    elseif ($script:RestartAfterOp) {
        $script:RestartAfterOp = $false
        $r = [System.Windows.MessageBox]::Show($win, 'M365 Toolbelt was updated. Restart now?', 'M365 Toolbelt', 'YesNo', 'Question')
        if ($r -eq 'Yes') {
            Start-Process (Get-TbHostPath 'powershell') "-NoLogo -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File `"$PSCommandPath`""
            $win.Close()
        }
    }
    if ($script:ActHideAt -and (Get-Date) -gt $script:ActHideAt) { $script:ActHideAt = $null; $ui.Activity.Visibility = 'Collapsed' }
    if ($script:ToastHideAt -and (Get-Date) -gt $script:ToastHideAt) { $script:ToastHideAt = $null; $ui.Toast.Visibility = 'Collapsed' }

    # test snapshot
    if ($Snapshot -and -not $script:Refreshing -and -not $script:Async.Count -and $script:Loaded -and -not $script:Op) {
        $script:SnapTicks++
        if ($script:SnapTicks -eq 3) {
            $ui.Toast.Visibility = 'Collapsed'
            if ($ShowAdd) {
                Show-AddDialog
                $script:Proposal = [pscustomobject]@{ x = 1 }; Set-AddMode 'link'
                $ui.AddSource.Text = 'https://github.com/Micke-K/IntuneManagement'
                $ui.DetectStatus.Visibility = 'Visible'; $ui.DetectStatus.Foreground = New-Brush '#10B981'
                $ui.DetectStatus.Text = [string][char]0x2713 + ' Found a GitHub repository. Check the details below and click Add & install.'
                $ui.AddName.Text = 'IntuneManagement'; $ui.AddCategory.Text = 'Intune'; $ui.AddLaunch.Text = 'Start-IntuneManagement.ps1'
                Add-SuggestChip $ui.LaunchSuggest 'Start-IntuneManagement.ps1' {}
                $ui.HostWin.IsChecked = $true; Set-AddIcon 'intune'
            }
            if ($ShowActivity) {
                $ui.Activity.Visibility = 'Visible'; $ui.ActTitle.Text = 'Installing packages (PowerShell 7)'
                $ui.ActStatus.Text = 'Installing packages (PowerShell 7) · 14 of 40 · Microsoft.Graph.DeviceManagement (dependency)'
                $ui.ActBar.Width = 0.35 * 1000
            }
        }
        if ($script:SnapTicks -eq 8) {
            $c = $win.Content
            $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap ([int]$c.ActualWidth), ([int]$c.ActualHeight), 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32)
            $bmp.Render($c)
            $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
            $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
            $fs = [IO.File]::Create($Snapshot); $enc.Save($fs); $fs.Close()
            if ($TestOp) { [Console]::WriteLine("ACT: $($ui.ActTitle.Text) | $($ui.ActStatus.Text)"); [Console]::WriteLine($ui.ActLog.Text) }
            $win.Close()
        }
    }
})

#endregion

#region Start ------------------------------------------------------------------------------------

Set-TbTheme
Build-HelpPage
$ui.PwshWarning.Visibility = $(if (Get-TbHostPath 'pwsh') { 'Collapsed' } else { 'Visible' })
$script:SubTools = ''; $script:SubModules = ''
Update-AllViews
Set-Page $Page

$win.Add_Loaded({
    $timer.Start()
    $script:Loaded = $true
    Start-Refresh -Offline:(-not $Snapshot)
    if (-not $Snapshot) { Check-AppUpdate }
    if ($TestOp) { Start-TbOperation 'Test operation' ($TestOp -split ' ') }
})
$win.Add_Closed({ $timer.Stop() })

if ($Snapshot) {
    $win.WindowStartupLocation = 'Manual'; $win.Left = -6000; $win.Top = 0; $win.ShowActivated = $false; $win.ShowInTaskbar = $false
    if ($Page -ne 'tools') { $script:LastRefreshOffline = $false }
}
[void]$win.ShowDialog()

#endregion
