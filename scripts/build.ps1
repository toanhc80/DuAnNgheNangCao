# Stage Build: tao moi truong Python sach cho lan build nay va cai thu vien.
. "$PSScriptRoot\common.ps1"
try {
    Invoke-Native { & $Py --version }
    if (Test-Path '.venv') { Remove-Item '.venv' -Recurse -Force }   # luon dung moi truong moi -> khong bi "dinh" thu vien cu
    Invoke-Native { & $Py -m venv .venv }
    Invoke-Native { & .\.venv\Scripts\python.exe -m pip install --upgrade pip }
    Invoke-Native { & .\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt }
    Write-Host 'BUILD OK'
}
catch {
    Write-Host "LOI BUILD: $($_.Exception.Message)"
    exit 1
}
