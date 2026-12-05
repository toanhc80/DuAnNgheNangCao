# Stage Smoke test: hoi thu ung dung co dang song khong (Streamlit co san trang suc khoe /_stcore/health).
# Cho toi da ~60 giay vi ung dung can vai giay de khoi dong. Khong tra loi "ok" -> exit 1 -> pipeline do.
. "$PSScriptRoot\common.ps1"
$url = "http://127.0.0.1:$Port/_stcore/health"
for ($i = 1; $i -le 30; $i++) {
    try {
        $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 3
        if ($r.StatusCode -eq 200 -and $r.Content.Trim() -eq 'intentional-failure') {
            Write-Host "SMOKE OK (lan thu $i): $url tra ve ok"
            exit 0
        }
    }
    catch { }
    Start-Sleep -Seconds 2
}
Write-Host "SMOKE FAILED: $url khong tra loi ok sau 60 giay"
exit 1
