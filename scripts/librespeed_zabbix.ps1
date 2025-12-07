# =============================================
# LibreSpeed → Zabbix sender script (generic version)
# All environment-specific values replaced with CHANGE_THIS
# All comments written in English to avoid encoding issues
# =============================================

# --- Settings ---
$libre = "CHANGE_THIS_PATH_TO_librespeed-cli.exe"
$serverJson = "CHANGE_THIS_PATH_TO_server.json"
$zbxSender = "CHANGE_THIS_PATH_TO_zabbix_sender.exe"
$zbxSrv = "CHANGE_THIS_ZABBIX_SERVER_IP"

# --- Detect hostname (must exist in Zabbix host configuration) ---
$ZbxHost = $env:COMPUTERNAME

# --- Temporary file path ---
$temp = Join-Path $env:TEMP "speedtest-zbx.txt"

# --- Run LibreSpeed test ---
$resultJson = & $libre --local-json $serverJson --json
$result = $resultJson | ConvertFrom-Json

$ping   = [math]::Round($result.ping, 2)
$jitter = [math]::Round($result.jitter, 2)
$dl     = [math]::Round($result.download, 2)
$ul     = [math]::Round($result.upload, 2)

# --- Create Zabbix sender data file ---
@"
$ZbxHost librespeed.ping $ping
$ZbxHost librespeed.jitter $jitter
$ZbxHost librespeed.download $dl
$ZbxHost librespeed.upload $ul
"@ | Set-Content $temp -Encoding ASCII

# --- Send to Zabbix ---
& $zbxSender -z $zbxSrv -i $temp

# --- Cleanup ---
Remove-Item $temp

# =============================================
# End of File
# =============================================
