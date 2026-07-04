$logFile = "$env:TEMP\shopizer_startup.log"
$process = Start-Process -NoNewWindow -FilePath "F:\pro0628\shopizer\mvnw.cmd" -ArgumentList "-pl sm-shop spring-boot:run -DskipTests" -RedirectStandardOutput $logFile -RedirectStandardError $logFile -PassThru
Write-Host "PID: $($process.Id)"
Start-Sleep -Seconds 180
Get-Content -Path $logFile -Tail 20 -ErrorAction SilentlyContinue