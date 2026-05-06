param (
    [Parameter(Mandatory=$true)]
    [string]$SourcePath,

    [ValidateSet("Copy", "Move")]
    [string]$Mode = "Copy",

    # เพิ่ม Switch Parameter สำหรับ Dry Run
    [switch]$WhatIf
)

# 1. Check Path
if (-not (Test-Path -Path $SourcePath)) {
    Write-Host "Error: SourcePath not found!" -ForegroundColor Red
    exit
}

# 2. Setup Categories
$categories = @{
    "Images"    = ".jpg", ".jpeg", ".png", ".gif", ".bmp", ".webp"
    "Documents" = ".pdf", ".docx", ".doc", ".xlsx", ".xls", ".pptx", ".txt"
    "Videos"    = ".mp4", ".mkv", ".avi", ".mov"
    "Audio"     = ".mp3", ".wav", ".flac", ".m4a"
    "Archives"  = ".zip", ".rar", ".7z", ".tar"
    "Code"      = ".py", ".js", ".ps1", ".sh", ".html", ".css", ".cpp", ".c"
}

$logFile = Join-Path -Path $SourcePath -ChildPath "organize_log.txt"
$summary = @{}
foreach ($key in ($categories.Keys + "Others")) { $summary[$key] = 0 }
$totalProcessed = 0

# 3. Rename Function
function Get-UniquePath {
    param ([string]$targetPath)
    if (-not (Test-Path -Path $targetPath)) { return $targetPath }
    $dir = Split-Path -Parent $targetPath
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($targetPath)
    $ext = [System.IO.Path]::GetExtension($targetPath)
    $counter = 1
    while (Test-Path -Path (Join-Path -Path $dir -ChildPath "$baseName`_$counter$ext")) { $counter++ }
    return Join-Path -Path $dir -ChildPath "$baseName`_$counter$ext"
}

# 4. Process Files
$files = Get-ChildItem -Path $SourcePath -File | Where-Object { $_.Name -ne "organize_log.txt" }

foreach ($file in $files) {
    if ($null -eq $file) { continue }

    $targetCategory = "Others"
    foreach ($cat in $categories.Keys) {
        if ($file.Extension -and ($categories[$cat] -contains $file.Extension.ToLower())) {
            $targetCategory = $cat
            break
        }
    }

    $destFolder = Join-Path -Path $SourcePath -ChildPath $targetCategory
    $targetPath = Join-Path -Path $destFolder -ChildPath $file.Name
    $finalDest = Get-UniquePath -targetPath $targetPath
    
    # ดึงชื่อไฟล์ปลายทางแบบย่อ (Relative Path) มาแสดง
    $displayDest = Join-Path -Path $targetCategory -ChildPath (Split-Path $finalDest -Leaf)

    if ($WhatIf) {
        # --- กรณี Dry Run ---
        $action = if ($Mode -eq "Move") { "move" } else { "copy" }
       Write-Host "[DRY RUN] Would ${action}: $($file.Name) → $displayDest" -ForegroundColor Yellow
    } else {
        # --- กรณีทำงานจริง ---
        if (-not (Test-Path -Path $destFolder)) { 
            New-Item -ItemType Directory -Path $destFolder -Force | Out-Null 
        }

        if ($Mode -eq "Move") {
            Move-Item -Path $file.FullName -Destination $finalDest -Force
        } else {
            Copy-Item -Path $file.FullName -Destination $finalDest -Force
        }

        # บันทึก Log เฉพาะเมื่อมีการทำงานจริง
        $timeNow = Get-Date -Format "HH:mm:ss"
        "[$timeNow] [$Mode] $($file.Name) -> $targetCategory" | Out-File -FilePath $logFile -Append -Encoding UTF8
    }

    $summary[$targetCategory]++
    $totalProcessed++
}

# 5. Summary Display
$title = if ($WhatIf) { "DRY RUN SUMMARY (No changes made)" } else { "Organization Summary" }
Write-Host "`n========== $title ==========" -ForegroundColor Cyan
Write-Host "Source    : $SourcePath"
Write-Host "Mode      : $Mode"
Write-Host "------------------------------------------"
foreach ($cat in $summary.Keys | Sort-Object) {
    Write-Host ("{0,-10} : {1,3} files" -f $cat, $summary[$cat])
}
Write-Host "------------------------------------------"
Write-Host "Total     : $totalProcessed files found" -ForegroundColor Green
Write-Host "=========================================="