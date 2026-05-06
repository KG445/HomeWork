# system_report.ps1
# Script สำหรับรายงานสถานะระบบ (System Health Report)

# 1. ตั้งค่าพื้นฐานและชื่อไฟล์
$date = Get-Date -Format "yyyy-MM-dd"
$filename = "system_report_$date.txt"
$reportContent = @()

# 2. รวบรวมข้อมูลระบบ
$os = Get-CimInstance Win32_OperatingSystem
$computerName = $env:COMPUTERNAME
$user = $env:USERNAME
$osVersion = "$($os.Caption) Build $($os.BuildNumber)"
$uptime = (Get-Date) - $os.LastBootUpTime
$uptimeString = "$($uptime.Days) days, $($uptime.Hours) hours"

# 3. รวบรวมข้อมูล CPU
$cpu = Get-CimInstance Win32_Processor
$cpuUsage = (Get-Counter '\Processor(_Total)\% Processor Time').CounterSamples.CookedValue

# 4. รวบรวมข้อมูล RAM
$totalRam = [Math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
$freeRam = [Math]::Round($os.FreePhysicalMemory / 1MB, 2)
$usedRam = [Math]::Round($totalRam - $freeRam, 2)

# 5. รวบรวมข้อมูล Disk
$disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3"

# 6. สร้างเนื้อหา Report
$reportContent += "=========================================="
$reportContent += "  SYSTEM HEALTH REPORT - $date"
$reportContent += "=========================================="
$reportContent += ""
$reportContent += "[SYSTEM]"
$reportContent += "  Computer : $computerName"
$reportContent += "  User     : $user"
$reportContent += "  OS       : $osVersion"
$reportContent += "  Uptime   : $uptimeString"
$reportContent += ""
$reportContent += "[CPU]"
$reportContent += "  Name     : $($cpu.Name)"
$reportContent += "  Cores    : $($cpu.NumberOfCores)"
$reportContent += "  Usage    : $([Math]::Round($cpuUsage, 1))%"
$reportContent += ""
$reportContent += "[RAM]"
$reportContent += "  Total    : $totalRam GB"
$reportContent += "  Used     : $usedRam GB"
$reportContent += "  Free     : $freeRam GB"
$reportContent += ""
$reportContent += "[DISK]"
foreach ($disk in $disks) {
    $sizeGB = [Math]::Round($disk.Size / 1GB, 2)
    $freeGB = [Math]::Round($disk.FreeSpace / 1GB, 2)
    $usedPercent = [Math]::Round((($disk.Size - $disk.FreeSpace) / $disk.Size) * 100, 1)
    $reportContent += "  $($disk.DeviceID) | Size: $sizeGB GB | Free: $freeGB GB | Used: $usedPercent%"
}
$reportContent += ""
$reportContent += "[TOP 5 PROCESS BY RAM]"
$topProcesses = Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 5
$i = 1
foreach ($proc in $topProcesses) {
    $procRam = [Math]::Round($proc.WorkingSet64 / 1MB, 2)
    $reportContent += "  $i. $($proc.Name.PadRight(13)) | RAM: $($procRam.ToString().PadLeft(7)) MB | PID: $($proc.Id)"
    $i++
}
$reportContent += "=========================================="

# 7. แสดงผลบนหน้าจอและบันทึกลงไฟล์
$reportContent | Out-String | Write-Host -ForegroundColor Cyan
$reportContent | Out-File -FilePath $filename -Encoding UTF8

Write-Host "Report saved: $filename" -ForegroundColor Yellow
Write-Host "=========================================="