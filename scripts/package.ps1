# Stage Package: dong goi cac file can de CHAY ung dung thanh app-<so build>.zip
# (khong dua docs, bao cao, tests, file .db vao goi).
param([Parameter(Mandatory = $true)][string]$BuildNumber)
. "$PSScriptRoot\common.ps1"
try {
    Get-ChildItem -Path . -Filter 'app-*.zip' -ErrorAction SilentlyContinue | Remove-Item -Force   # xoa goi cu trong workspace

    $stage = Join-Path (Get-Location) 'build-pkg'
    if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
    New-Item -ItemType Directory -Path $stage | Out-Null

    foreach ($f in 'app.py', 'auth.py', 'db.py', 'kho.py', 'quy_dinh.py', 'ui.py', 'init_db.py', 'requirements.txt') {
        Copy-Item -Path $f -Destination $stage
    }
    Copy-Item -Path 'views' -Destination (Join-Path $stage 'views') -Recurse
    New-Item -ItemType Directory -Path (Join-Path $stage 'database') | Out-Null
    Copy-Item -Path 'database\schema.sql', 'database\seed.sql' -Destination (Join-Path $stage 'database')
    Get-ChildItem -Path $stage -Recurse -Directory -Filter '__pycache__' | Remove-Item -Recurse -Force
    Set-Content -Path (Join-Path $stage 'VERSION.txt') -Value "build=$BuildNumber" -Encoding ASCII

    $zip = "app-$BuildNumber.zip"
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip
    Remove-Item $stage -Recurse -Force
    Write-Host "PACKAGE OK: $zip"
}
catch {
    Write-Host "LOI PACKAGE: $($_.Exception.Message)"
    exit 1
}
