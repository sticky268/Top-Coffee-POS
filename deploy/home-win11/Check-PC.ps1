param([switch]$InstallUbuntu)
$ErrorActionPreference = 'Stop'
$os = Get-CimInstance Win32_OperatingSystem
$machine = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$disk = Get-PSDrive -Name $env:SystemDrive.TrimEnd(':')
$virtual = $machine.HypervisorPresent -or $cpu.VirtualizationFirmwareEnabled
$wsl = Get-Command wsl.exe -ErrorAction SilentlyContinue
$distros = @()
if ($wsl) {
    $listing = & wsl.exe --list --quiet 2>$null
    if ($LASTEXITCODE -eq 0) {
        $distros = @($listing | ForEach-Object { ($_ -replace "\x00", '').Trim() } | Where-Object { $_ })
    }
}
$report = [ordered]@{
    Windows = $os.Caption
    Build = $os.BuildNumber
    Processor = $cpu.Name
    MemoryGiB = [math]::Round($machine.TotalPhysicalMemory / 1GB, 1)
    FreeSystemDiskGiB = [math]::Round($disk.Free / 1GB, 1)
    VirtualizationDetected = $virtual
    LinuxDistributions = $distros
}
$report | ConvertTo-Json
if (!$InstallUbuntu) { return }
if ([int]$os.BuildNumber -lt 22000 -or !$virtual) {
    throw 'Check Windows 11 and firmware virtualization before installing WSL.'
}
if (!$wsl) { throw 'Install WSL through Windows first.' }
if ($distros -contains 'Ubuntu-24.04') { throw 'Ubuntu already exists. Check its contents before choosing a test environment.' }
$user = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if (!$user.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run the installation step from an administrator PowerShell window.'
}
& wsl.exe --install -d Ubuntu-24.04
if ($LASTEXITCODE -ne 0) { throw 'Check the WSL installation output and restart if requested.' }
