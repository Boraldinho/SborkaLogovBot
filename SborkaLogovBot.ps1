[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

try {
    Write-Host "Collecting system data..." -ForegroundColor Cyan

    $ComputerName = $env:COMPUTERNAME
    $OS = Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version
    $CPU = Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, MaxClockSpeed
    $RAM = Get-CimInstance Win32_PhysicalMemory | Select-Object @{Name="CapacityGB"; Expression={$_.Capacity / 1GB}}, ConfiguredClockSpeed
    $MB = Get-CimInstance Win32_BaseBoard | Select-Object Manufacturer, Product
    $Disks = Get-CimInstance Win32_DiskDrive | Select-Object Model, @{Name="SizeGB"; Expression={[Math]::Round($_.Size / 1GB, 2)}}

    $totalRam = ($RAM | Measure-Object -Property CapacityGB -Sum).Sum
    $ramSpeed = if ($RAM.Count -gt 0) { $RAM[0].ConfiguredClockSpeed } else { $RAM.ConfiguredClockSpeed }

    $report = @"
SYSTEM REPORT
-----------------------------------
Computer Name: $ComputerName
OS: $($OS.Caption) (v$($OS.Version))
CPU: $($CPU.Name) ($($CPU.NumberOfCores) Cores, $($CPU.MaxClockSpeed) MHz)
RAM: $totalRam GB (Speed: $ramSpeed MHz)
Motherboard: $($MB.Manufacturer) $($MB.Product)

Disks:
$(foreach ($d in $Disks) { "- " + $d.Model + " [" + $d.SizeGB + " GB]" })
-----------------------------------
Report Date: $(Get-Date -Format "yyyy-MM-dd HH:mm")
"@

    $desktopPath = Join-Path ([Environment]::GetFolderPath("Desktop")) "SystemInfo.txt"
    $report | Out-File -FilePath $desktopPath -Encoding ascii -Force
    Write-Host "SUCCESS: File saved to $desktopPath" -ForegroundColor Green

    $token = "XXXX"
    $chatId = "XXXXX"
    $url = "https://api.telegram.org/bot$token/sendMessage"

    $payload = @{
        chat_id = $chatId
        text = $report
    } | ConvertTo-Json -Compress

    Write-Host "Sending to Telegram..." -ForegroundColor Cyan
    $response = Invoke-RestMethod -Uri $url -Method Post -ContentType "application/json" -Body $payload
    
    if ($response.ok) {
        Write-Host "SUCCESS: Message sent to Telegram!" -ForegroundColor Green
    }
}
catch {
    Write-Host "ERROR occurred:" -ForegroundColor Red
    Write-Error $_
}

Write-Host "`nPress Enter to exit..."
Read-Host