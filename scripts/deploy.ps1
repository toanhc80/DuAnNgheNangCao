# Stage Deploy: giai nen goi vao releases\<so build>, tao moi truong Python rieng cho ban do,
# tao CSDL tu seed.sql, roi dung app -> doi "current" sang ban moi -> bat app.
# Ban cu van con trong releases\ de rollback.
param([Parameter(Mandatory = $true)][string]$BuildNumber)
. "$PSScriptRoot\common.ps1"
try {
    $zip = "app-$BuildNumber.zip"
    if (-not (Test-Path $zip)) { throw "Khong thay goi $zip trong workspace" }
    $rel = Join-Path $Root "releases\$BuildNumber"

    # 1) Chuan bi ban moi (app cu van dang chay, nen gian doan ngan)
    if (Test-Path $rel) { Remove-Item $rel -Recurse -Force }
    Expand-Archive -Path $zip -DestinationPath $rel
    Invoke-Native { & $Py -m venv "$rel\.venv" }
    Invoke-Native { & "$rel\.venv\Scripts\python.exe" -m pip install -r "$rel\requirements.txt" }
    Push-Location $rel
    $oldPythonIoEncoding = $env:PYTHONIOENCODING
    try {
        $env:PYTHONIOENCODING = 'ascii:backslashreplace'
        Invoke-Native { & "$rel\.venv\Scripts\python.exe" init_db.py }
    } finally {
        $env:PYTHONIOENCODING = $oldPythonIoEncoding
        Pop-Location
    }

    # 2) Chuyen sang ban moi
    Stop-App
    Set-Current -Number $BuildNumber
    Start-App

    # 3) Don dep: chi giu 5 ban gan nhat (khong bao gio xoa ban hien hanh)
    $cur = Get-CurrentNumber
    $old = Get-ReleaseNumbers | Sort-Object -Descending | Select-Object -Skip 5 | Where-Object { $_ -ne $cur }
    foreach ($n in $old) { Remove-Item (Join-Path $Root "releases\$n") -Recurse -Force }

    Write-Host "DEPLOY OK: ban $BuildNumber da duoc bat o staging"
}
catch {
    Write-Host "LOI DEPLOY: $($_.Exception.Message)"
    exit 1
}
