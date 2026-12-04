# CHAY MOT LAN, bang PowerShell "Run as administrator", tren may Jenkins.
# Viec lam: tao thu muc staging, cai ung dung thanh Windows Service (bang NSSM),
# cho tai khoan Jenkins quyen ghi vao thu muc staging va quyen bat/tat DUNG dich vu nay (khong them quyen nao khac).
#
# Vi du:
#   .\scripts\setup-staging.ps1 -JenkinsAccount ".\jenkins_svc" -NssmPath "C:\tools\nssm\win64\nssm.exe"
param(
    [Parameter(Mandatory = $true)][string]$JenkinsAccount,   # tai khoan Windows ma dich vu Jenkins dang chay
    [string]$NssmPath = 'C:\tools\nssm\win64\nssm.exe',
    [string]$Root = 'C:\staging',
    [string]$ServiceName = 'HangTranStaging',
    [string]$Port = '8501'
)
$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { throw 'Hay mo PowerShell bang Run as administrator' }
if (-not (Test-Path $NssmPath)) { throw "Khong thay nssm.exe tai $NssmPath" }
$jenkinsUserName = $JenkinsAccount
if ($JenkinsAccount -match '\\') { $jenkinsUserName = ($JenkinsAccount -split '\\', 2)[1] }
$jenkinsUser = Get-LocalUser -Name $jenkinsUserName -ErrorAction Stop
$jenkinsSid = $jenkinsUser.SID.Value

# 1) Thu muc
foreach ($d in $Root, "$Root\releases", "$Root\logs") { New-Item -ItemType Directory -Path $d -Force | Out-Null }

# 2) Tai khoan Jenkins duoc ghi (Modify) vao thu muc staging
& icacls $Root /grant "*${jenkinsSid}:(OI)(CI)M" | Out-Null
if ($LASTEXITCODE -ne 0) { throw "icacls that bai - kiem tra lai ten tai khoan $JenkinsAccount" }

# 3) Cai dich vu (neu chua co). Ung dung chay tu thu muc "current", chi lang nghe 127.0.0.1 (khong mo ra mang).
if (-not (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue)) {
    $python = "$Root\current\.venv\Scripts\python.exe"
    $appArgs = "-m streamlit run app.py --server.port $Port --server.address 127.0.0.1 --server.headless true --browser.gatherUsageStats false"
    & $NssmPath install $ServiceName $python $appArgs | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "NSSM command 'install $ServiceName' failed (exit code $LASTEXITCODE)" }
    & $NssmPath set $ServiceName AppDirectory "$Root\current" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "NSSM command 'set $ServiceName AppDirectory' failed (exit code $LASTEXITCODE)" }
    & $NssmPath set $ServiceName Start SERVICE_AUTO_START | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "NSSM command 'set $ServiceName Start SERVICE_AUTO_START' failed (exit code $LASTEXITCODE)" }
    & $NssmPath set $ServiceName AppStdout "$Root\logs\app.log" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "NSSM command 'set $ServiceName AppStdout' failed (exit code $LASTEXITCODE)" }
    & $NssmPath set $ServiceName AppStderr "$Root\logs\app.log" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "NSSM command 'set $ServiceName AppStderr' failed (exit code $LASTEXITCODE)" }
    & $NssmPath set $ServiceName AppRotateFiles 1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "NSSM command 'set $ServiceName AppRotateFiles 1' failed (exit code $LASTEXITCODE)" }
    & $NssmPath set $ServiceName AppRotateBytes 1048576 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "NSSM command 'set $ServiceName AppRotateBytes 1048576' failed (exit code $LASTEXITCODE)" }
}

# 4) Cho tai khoan Jenkins quyen xem/bat/tat rieng dich vu nay (SDDL: RP=start, WP=stop, LO=hoi trang thai, RC=doc quyen...)
$sid = $jenkinsSid
$sd = ((& sc.exe sdshow $ServiceName) | Where-Object { $_ -match '\S' }) -join ''
if ($sd -notlike "*$sid*") {
    $ace = "(A;;CCLCSWRPWPLORC;;;$sid)"
    $i = $sd.IndexOf('S:')
    if ($i -ge 0) { $new = $sd.Substring(0, $i) + $ace + $sd.Substring($i) } else { $new = $sd + $ace }
    & sc.exe sdset $ServiceName $new | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'sc sdset that bai' }
}
Write-Host "XONG. Dich vu $ServiceName da san sang (chua chay duoc cho toi khi co lan Deploy dau tien)."
