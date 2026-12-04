# Cac ham dung chung, duoc "dot-source" boi cac script khac:  . "$PSScriptRoot\common.ps1"
# Chu y: file nay chi dung ASCII de PowerShell 5.1 doc dung.
$ErrorActionPreference = 'Stop'

$Root = if ($env:STAGING_ROOT) { $env:STAGING_ROOT } else { 'C:\staging' }
$Svc  = if ($env:SERVICE_NAME) { $env:SERVICE_NAME } else { 'HangTranStaging' }
$Port = if ($env:APP_PORT)     { $env:APP_PORT }     else { '8501' }
$Py   = if ($env:PYTHON)       { $env:PYTHON }       else { 'python' }

# Chay mot lenh ngoai (python, pip...) va bao loi neu ma thoat khac 0.
function Invoke-Native {
    param([Parameter(Mandatory = $true)][scriptblock]$Cmd)
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'   # PowerShell 5.1 coi canh bao ghi ra stderr cua pip la loi; ta chi dua vao ma thoat
    try { & $Cmd } finally { $ErrorActionPreference = $old }
    if ($LASTEXITCODE -ne 0) { throw "Lenh that bai (ma $LASTEXITCODE): $Cmd" }
}

function Stop-App {
    $s = Get-Service -Name $Svc
    if ($s.Status -ne 'Stopped') {
        Stop-Service -Name $Svc
        $s.WaitForStatus('Stopped', '00:00:30')
    }
}

function Start-App {
    Start-Service -Name $Svc
    (Get-Service -Name $Svc).WaitForStatus('Running', '00:00:30')
}

# So build dang la ban hien hanh (doc tu current.txt, 0 neu chua deploy lan nao).
function Get-CurrentNumber {
    $f = Join-Path $Root 'current.txt'
    if (Test-Path $f) { return [int]((Get-Content $f -Raw).Trim()) }
    return 0
}

# Tro "current" sang releases\<so>. Chi doi duong dan, khong xoa file nao.
function Set-Current {
    param([Parameter(Mandatory = $true)][string]$Number)
    $target = Join-Path $Root "releases\$Number"
    if (-not (Test-Path $target)) { throw "Khong co phien ban $Number trong $Root\releases" }
    $link = Join-Path $Root 'current'
    if (Test-Path $link) { cmd /c rmdir "`"$link`"" | Out-Null }   # rmdir tren junction chi go lien ket, khong xoa noi dung
    New-Item -ItemType Junction -Path $link -Target $target | Out-Null
    Set-Content -Path (Join-Path $Root 'current.txt') -Value $Number -Encoding ASCII
}

# Danh sach cac phien ban dang co (so), tu nho den lon.
function Get-ReleaseNumbers {
    $dir = Join-Path $Root 'releases'
    if (-not (Test-Path $dir)) { return @() }
    return @(Get-ChildItem $dir -Directory | Where-Object { $_.Name -match '^\d+$' } | ForEach-Object { [int]$_.Name } | Sort-Object)
}
