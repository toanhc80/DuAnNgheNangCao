# Stage Quality: cham diem ma nguon bang pylint. Diem thap hon nguong LINT_MIN_SCORE -> exit 1 -> pipeline dung.
# Bao cao day du duoc luu o lint-report.txt (Jenkins luu kem build).
# Chu y: pylint o day chay voi --exit-zero, nen script TU doc diem va TU so sanh voi nguong
# (ma thoat cua pylint ma hoa theo loai loi, khong dua vao do de quyet dinh dung/qua).
. "$PSScriptRoot\common.ps1"
try {
    $minText = if ($env:LINT_MIN_SCORE) { $env:LINT_MIN_SCORE } else { '0' }
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $min = [double]::Parse($minText, $inv)

    $targets = 'app.py', 'auth.py', 'db.py', 'kho.py', 'quy_dinh.py', 'ui.py', 'init_db.py', 'views'

    $env:PYTHONIOENCODING = 'utf-8'
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = (& .\.venv\Scripts\python.exe -m pylint --exit-zero --score=y @targets 2>&1 | Out-String)
    } finally { $ErrorActionPreference = $old }

    Set-Content -Path 'lint-report.txt' -Value $out -Encoding UTF8
    Write-Host $out

    if ($out -match 'rated at (-?[\d\.]+)/10') {
        $score = [double]::Parse($Matches[1], $inv)
    } else {
        throw 'Khong doc duoc diem pylint (xem lint-report.txt)'
    }

    Write-Host "DIEM PYLINT: $score / 10  (nguong toi thieu: $min)"
    if ($score -lt $min) { throw "Diem $score thap hon nguong $min" }
    Write-Host 'QUALITY OK'
}
catch {
    Write-Host "LOI QUALITY: $($_.Exception.Message)"
    exit 1
}
