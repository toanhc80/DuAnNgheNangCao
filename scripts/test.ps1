# Stage Test: chay pytest, xuat bao cao JUnit XML de Jenkins hien thi. Test hong -> exit 1 -> pipeline dung.
. "$PSScriptRoot\common.ps1"
try {
    New-Item -ItemType Directory -Path 'test-results' -Force | Out-Null
    Invoke-Native { & .\.venv\Scripts\python.exe -m pytest -v --junitxml=test-results\results.xml }
    Write-Host 'TEST OK'
}
catch {
    Write-Host "LOI TEST: $($_.Exception.Message)"
    exit 1
}
