# monitor.ps1

param (
    [int]$IntervalSec = 5,
    [int]$MaxRAM_MB = 500,
    [int]$MaxCPU_Pct = 70,
    [string]$LogFile = "alert.log"
)

function Write-Log {
    param (
        [string]$Level,
        [string]$Message,
        [ConsoleColor]$Color
    )
    $timestamp = Get-Date -Format "HH:mm:ss"
    $logEntry = "[$timestamp] [$Level] $Message"
    
    # แสดงผลบนหน้าจอตามสีที่กำหนด
    Write-Host $logEntry -ForegroundColor $Color
    
    # บันทึกลงไฟล์
    $logEntry | Out-File -FilePath $LogFile -Append -Encoding UTF8
}

Write-Host "--- Monitoring Started (Press Ctrl+C to stop) ---" -ForegroundColor Cyan
Write-Host "Settings: Interval: $($IntervalSec)s | MaxRAM: $($MaxRAM_MB)MB | MaxCPU: $($MaxCPU_Pct)%" -ForegroundColor Gray

try {
    while ($true) {
        $hasAlert = $false
        
        # 1. ตรวจสอบ CPU รวมของระบบ
        $cpuUsage = (Get-Counter '\Processor(_Total)\% Processor Time').CounterSamples.CookedValue
        if ($cpuUsage -gt $MaxCPU_Pct) {
            $msg = "CPU usage: $([Math]::Round($cpuUsage, 1))% (threshold: $MaxCPU_Pct%)"
            Write-Log -Level "WARN" -Message $msg -Color Red
            $hasAlert = $true
        }

        # 2. ตรวจสอบ Process ที่ใช้ RAM เกินกำหนด
        $highRamProcesses = Get-Process | Where-Object { ($_.WorkingSet64 / 1MB) -gt $MaxRAM_MB }
        foreach ($proc in $highRamProcesses) {
            $procRam = [Math]::Round($($proc.WorkingSet64 / 1MB), 1)
            $msg = "Process '$($proc.Name)' RAM: $procRam MB (threshold: $MaxRAM_MB MB)"
            Write-Log -Level "WARN" -Message $msg -Color Yellow
            $hasAlert = $true
        }

        # 3. ตรวจสอบ Service สำคัญ (wuauserv, Spooler)
        $services = Get-Service -Name "wuauserv", "Spooler" -ErrorAction SilentlyContinue
        foreach ($svc in $services) {
            if ($svc.Status -eq 'Stopped') {
                $msg = "Service '$($svc.Name)' is currently STOPPED"
                Write-Log -Level "CRIT" -Message $msg -Color Magenta
                $hasAlert = $true
            }
        }

        # 4. ถ้าไม่มีอะไรผิดปกติ
        if (-not $hasAlert) {
            Write-Log -Level "INFO" -Message "System OK" -Color Green
        }

        Start-Sleep -Seconds $IntervalSec
    }
}
catch {
    Write-Host "`nMonitoring stopped by user." -ForegroundColor White
}