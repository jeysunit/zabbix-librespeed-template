# =============================================
# Task Scheduler registration script (SYSTEM account / 1h interval + 1h random delay)
# Generic version with CHANGE_THIS placeholders
# =============================================

$TaskName = "LibreSpeed Zabbix Sender"
$ScriptPath = "CHANGE_THIS_PATH_TO_librespeed_zabbix.ps1"

# --- Task action ---
$Action = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-ExecutionPolicy Bypass -File `"$ScriptPath`""

# --- Create a simple daily trigger (will be modified later) ---
$Trigger = New-ScheduledTaskTrigger -Daily -At 00:00

# --- Run as SYSTEM account ---
$Principal = New-ScheduledTaskPrincipal `
    -UserId "SYSTEM" `
    -LogonType ServiceAccount `
    -RunLevel Highest

# --- Task settings ---
$Settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -MultipleInstances IgnoreNew

# --- First registration ---
Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $Action `
    -Trigger $Trigger `
    -Principal $Principal `
    -Settings $Settings `
    -Force

# --- Get XML and rewrite trigger block ---
$xml = schtasks /query /tn "$TaskName" /xml

# Fix StartBoundary
$xml = $xml -replace "<StartBoundary>.*?</StartBoundary>", "<StartBoundary>2000-01-01T00:00:00</StartBoundary>"

# Replace trigger section (1h interval + 1h random delay)
$xml = $xml -replace "</Triggers>",
@"
  <CalendarTrigger>
    <StartBoundary>2000-01-01T00:00:00</StartBoundary>
    <Enabled>true</Enabled>
    <ScheduleByDay>
      <DaysInterval>1</DaysInterval>
    </ScheduleByDay>
    <Repetition>
      <Interval>PT1H</Interval>
      <Duration>P1D</Duration>
      <StopAtDurationEnd>false</StopAtDurationEnd>
    </Repetition>
    <RandomDelay>PT1H</RandomDelay>
  </CalendarTrigger>
</Triggers>
"@

# Save temporary XML
$tmp = "$env:TEMP\librespeed_task.xml"
$xml | Out-File -Encoding utf8 $tmp

# Re-create task using XML
schtasks /delete /tn "$TaskName" /f
schtasks /create /tn "$TaskName" /xml $tmp /ru SYSTEM

Remove-Item $tmp

Write-Host "Task '$TaskName' created successfully (SYSTEM account / runs while logged off / 1h random delay)." -ForegroundColor Green

# =============================================
# End of File
# =============================================
