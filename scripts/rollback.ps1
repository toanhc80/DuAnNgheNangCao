# Quay ve phien ban cu: dung app -> tro "current" ve ban cu -> bat app.
# Dung:  .\scripts\rollback.ps1            (quay ve ban ngay truoc ban hien hanh)
#        .\scripts\rollback.ps1 -To 12     (quay ve dung ban 12)
param([string]$To = '')
. "$PSScriptRoot\common.ps1"
try {
    $cur = Get-CurrentNumber
    if ($To -ne '') {
        if ($To -notmatch '^\d+$') { throw "Gia tri -To khong hop le: '$To'. Chi chap nhan chu so." }
        $target = [int]$To
    }
    else {
        $prev = Get-ReleaseNumbers | Where-Object { $_ -lt $cur } | Sort-Object -Descending | Select-Object -First 1
        if ($null -eq $prev) { throw 'Khong co phien ban cu hon de quay ve' }
        $target = [int]$prev
    }
    if ($target -eq $cur) { throw "Ban $target da la ban hien hanh" }
    $relTarget = Join-Path $Root "releases\$target"
    if (-not (Test-Path $relTarget)) { throw "Khong co phien ban $target trong $Root\releases" }

    Write-Host "ROLLBACK: $cur -> $target"
    Stop-App
    Set-Current -Number $target
    Start-App
    Write-Host "ROLLBACK OK: dang chay ban $target"
}
catch {
    Write-Host "LOI ROLLBACK: $($_.Exception.Message)"
    exit 1
}
