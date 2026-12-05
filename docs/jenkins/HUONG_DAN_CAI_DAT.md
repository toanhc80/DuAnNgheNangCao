# Hướng dẫn cài đặt Jenkins trên Windows 10 (không dùng Docker)

Tài liệu này dành cho người cài máy Jenkins (máy mới của Toàn, máy chính làm mọi việc). Làm theo thứ tự, xong bước nào kiểm tra bước đó rồi mới sang bước tiếp.

> Cách hiểu nhanh: **Jenkins** là người quản đốc tự làm theo file `Jenkinsfile`. **Windows Service** là cách để ứng dụng chạy ngầm, không bị tắt khi Jenkins làm xong việc. **Staging** là thư mục `C:\staging` + cổng 8501, nơi chạy thử bản mới.

## 0. Bảng phiên bản (điền khi cài, dùng cho báo cáo)

| Thành phần | Phiên bản | Ghi chú |
|---|---|---|
| Windows | 10, bản: ______ | Win + R, gõ `winver` |
| Java (JDK) | ______ | Jenkins LTS cần Java 17 hoặc 21 |
| Jenkins LTS | ______ | Manage Jenkins → About Jenkins |
| Python | 3.13.13 (cài cho tất cả người dùng tại `C:\Program Files\Python313\`) | |
| Git for Windows | 2.54.0.windows.1 | |
| NSSM | ______ | |
| pylint (trong `.venv`) | 4.1.5 | xem dòng đầu của `lint-report.txt` |
| Plugin đã cài | ______ | Manage Jenkins → Plugins → Installed |

## 1. Cài các công cụ nền

1. **Java 17 hoặc 21** (ví dụ Eclipse Temurin). Kiểm tra: `java -version`.
2. **Git for Windows**. Jenkins cần Git để lấy code từ GitHub. Kiểm tra: `git --version`.
3. **Python – cài cho TẤT CẢ người dùng.** Đây là chỗ hay lỗi: nếu Python chỉ cài cho riêng tài khoản của bạn (nằm trong `C:\Users\<tên>\AppData\...`), tài khoản chạy Jenkins sẽ không dùng được. Khi cài, chọn *Install for all users* và tick *Add python.exe to PATH*; thường nằm ở `C:\Program Files\Python313\`. Nếu cài sẵn kiểu cá nhân thì cài lại kiểu "all users". Kiểm tra: mở PowerShell mới, gõ `python --version`.
4. **NSSM** (công cụ biến chương trình thường thành Windows Service): tải bản zip từ trang chủ nssm.cc, giải nén, ví dụ vào `C:\tools\nssm\` (file `win64\nssm.exe`).

## 2. Tạo tài khoản Windows ít quyền để chạy Jenkins

Mục đích: nếu Jenkins bị chiếm quyền, kẻ xấu chỉ có quyền của tài khoản này, không phải quyền quản trị cả máy.

Mở **Command Prompt bằng Run as administrator**:

```
net user jenkins_svc MatKhauManh_DoiNgay /add
```

- Thay `MatKhauManh_DoiNgay` bằng mật khẩu riêng của nhóm, **không ghi vào repo**.
- **Không** thêm tài khoản này vào nhóm Administrators.

## 3. Cài Jenkins LTS

1. Tải bản **Jenkins LTS cho Windows** (file `.msi`) từ trang chủ jenkins.io và chạy.
2. Ở bước *Service Logon Credentials* chọn **Run service as local or domain user**, nhập `.\jenkins_svc` và mật khẩu ở bước 2. Cổng giữ **8080**.
3. Cho phép Jenkins dùng Java đã cài (chọn thư mục JDK ở bước 1).
4. Xong, mở `http://localhost:8080`, lấy mật khẩu mở khóa (đường dẫn hiện ngay trên trang), chọn **Install suggested plugins**.
5. Tạo **tài khoản admin riêng** (không dùng tài khoản `admin` mặc định nếu không đổi mật khẩu).
6. Nếu dịch vụ Jenkins không khởi động: mở `services.msc`, kiểm tra tài khoản đăng nhập và quyền *Log on as a service* của `jenkins_svc`.

Kiểm tra: mở `http://localhost:8080`, đăng nhập được bằng admin. **Không** mở cổng 8080 ra Internet (không port-forward trên router).

## 4. Tài khoản chỉ có quyền xem (chứng minh phân quyền tối thiểu)

1. Manage Jenkins → Security → *Authorization* chọn **Matrix-based security** (hoặc cài plugin *Role-based Authorization Strategy*).
2. Admin: tick tất cả. Thêm user `viewer` (tạo ở Manage Jenkins → Users): chỉ tick **Overall/Read** và **Job/Read** (và Job/Workspace nếu muốn).
3. Đăng nhập thử bằng `viewer`: xem được job nhưng không thấy nút Build, không vào được Manage Jenkins. **Chụp màn hình làm bằng chứng.**

> Cẩn thận: khi bật Matrix-based security, phải tick đủ quyền cho admin **trước khi Save**, kẻo tự khóa mình.

## 5. Chuẩn bị staging và Windows Service

1. Đưa các file của bộ này vào repo (xem mục 7) để có thư mục `scripts\`. Có thể chạy thử trên bản clone của repo.
2. Mở **PowerShell bằng Run as administrator**, vào thư mục repo và chạy (chỉ một lần):

```
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\setup-staging.ps1 -JenkinsAccount ".\jenkins_svc" -NssmPath "C:\tools\nssm\win64\nssm.exe"
```

Script sẽ: tạo `C:\staging`, cài dịch vụ `HangTranStaging`, cho `jenkins_svc` quyền ghi vào `C:\staging` và quyền bật/tắt **đúng dịch vụ này** (không thêm quyền nào khác).

3. Cấu trúc sau khi chạy pipeline:

```
C:\staging\
  releases\12\   releases\13\   ...   mỗi lần deploy một thư mục, giữ 5 bản gần nhất
  current\       lối tắt (junction) trỏ tới bản đang chạy
  current.txt    ghi số build đang chạy
  logs\app.log   nhật ký của ứng dụng
```

## 6. Kết nối GitHub bằng Credentials

Repo đang public nên Jenkins kéo code được không cần mật khẩu. Tuy nhiên đề yêu cầu dùng Credentials, nên vẫn nên thêm:

1. Trên GitHub (tài khoản của Toàn): Settings → Developer settings → Personal access tokens → tạo token **chỉ quyền đọc** repo `DuAnNgheNangCao`, đặt hạn ngắn.
2. Jenkins: Manage Jenkins → Credentials → Global → Add Credentials → *Username with password*: Username là tên GitHub, Password là token. Đặt ID là `github-token`.
3. **Không** dán token vào Jenkinsfile, README, chat hoặc video.

## 7. Đưa file vào repo

Chép toàn bộ nội dung bộ file này vào **thư mục gốc repo** (chỗ có `app.py`), gồm: `Jenkinsfile`, `Jenkinsfile.rollback`, `requirements-dev.txt`, thư mục `scripts\`, `docs\jenkins\`.

Thêm các dòng sau vào cuối `.gitignore`:

```
test-results/
app-*.zip
build-pkg/
lint-report.txt
```

Rồi commit và push lên nhánh `main` (đừng tạo repo mới, đề yêu cầu giữ lịch sử gốc).

## 8. Tạo job pipeline

1. Jenkins → New Item → đặt tên `hangtran-pipeline` → chọn **Pipeline** → OK.
2. Mục *Pipeline*: Definition = **Pipeline script from SCM**; SCM = **Git**; Repository URL = `https://github.com/toanhc80/DuAnNgheNangCao.git`; Credentials = `github-token`; Branch = `*/main`; Script Path = `Jenkinsfile`. Save.
3. Bấm **Build Now**. Xem **Console Output** của từng stage.
4. Lần chạy đầu thành công thì `Jenkinsfile` tự đăng ký lịch hỏi GitHub mỗi ~2 phút (Poll SCM). Thử bằng cách sửa một dòng nhỏ, push, chờ vài phút xem build tự chạy.
5. Mở `http://localhost:8501`: thấy ứng dụng cửa hàng là deploy thành công.

**Job rollback:** tạo thêm một Pipeline thứ hai, `hangtran-rollback`, Script Path = `Jenkinsfile.rollback`. Bấm *Build with Parameters*, để trống `TO_BUILD` để quay về bản liền trước, hoặc nhập số build cụ thể.

## 9. Sao lưu và khôi phục JENKINS_HOME

`JENKINS_HOME` là thư mục chứa toàn bộ job, cấu hình, lịch sử build. Với bản cài `.msi` thường là `C:\ProgramData\Jenkins\.jenkins` (kiểm tra ở Manage Jenkins → System Information, dòng `JENKINS_HOME`).

**Sao lưu** (PowerShell admin):

```
Stop-Service Jenkins
Compress-Archive -Path "C:\ProgramData\Jenkins\.jenkins\*" -DestinationPath "D:\backup\jenkins_home_$(Get-Date -Format yyyyMMdd).zip"
Start-Service Jenkins
```

**Khôi phục (để chứng minh):** dừng dịch vụ, đổi tên thư mục `.jenkins` thành `.jenkins_old`, tạo lại thư mục `.jenkins`, giải nén bản backup vào, cấp quyền cho `jenkins_svc` nếu cần, bật dịch vụ, rồi kiểm tra job và lịch sử build còn nguyên. Quay video hoặc chụp màn hình trước và sau.

## 10. Lấy số liệu đo cho báo cáo

- Thời gian từng stage: trang job hiện bảng **Stage View** (hoặc Build → *Pipeline Overview*). Ghi lại sau mỗi lần chạy vào bảng tính của nhóm; cần **≥ 10 lần**.
- **Thất bại có chủ đích (làm ≥ 2 lần):**
  - Test hỏng: sửa tạm một kết quả mong đợi trong `tests/test_app.py`, push, chụp màn hình pipeline dừng ở stage Test, rồi sửa lại.
  - Smoke test hỏng: đổi tạm tên dịch vụ hoặc cổng ở biến môi trường trong Jenkinsfile, push, chụp pipeline đỏ ở stage Smoke, rồi sửa lại.
- Thời gian deploy thủ công: tự bấm đồng hồ khi làm tay các bước (giải nén, tạo môi trường, khởi động) rồi so sánh.

## 11. Lỗi thường gặp

| Hiện tượng | Nguyên nhân thường gặp | Cách xử lý |
|---|---|---|
| `python` không được nhận ra trong Build | Python cài riêng cho một người dùng, hoặc chưa vào PATH | Cài lại cho all users; hoặc ghi đường dẫn đầy đủ vào `PYTHON` trong `Jenkinsfile` |
| `Access is denied` khi Deploy (Stop-Service) | Chưa chạy `setup-staging.ps1`, hoặc sai tên tài khoản | Chạy lại script, kiểm tra tài khoản đang chạy dịch vụ Jenkins |
| Smoke test báo FAILED nhưng deploy xong | Ứng dụng lỗi khi khởi động | Xem `C:\staging\logs\app.log` |
| `git` không được nhận ra trong Checkout | Chưa cài Git hoặc Jenkins chưa thấy | Cài Git for Windows, khởi động lại dịch vụ Jenkins |
| Cổng 8501 đang bị chiếm | Chương trình khác dùng cổng này | Đổi `APP_PORT` trong Jenkinsfile và chạy lại `setup-staging.ps1` với `-Port` mới |
| `running scripts is disabled on this system` khi chạy `.ps1` bằng tay | PowerShell đang ở ExecutionPolicy `Restricted` | Chạy `Set-ExecutionPolicy -Scope Process Bypass` trong cửa sổ PowerShell đó trước khi chạy script |

## 12. Hạn chế đã biết (đưa vào báo cáo)

- Jenkins và staging dùng chung một máy, không cô lập như container: một build lỗi có thể ảnh hưởng máy.
- `requirements.txt` chưa ghim số phiên bản, nên hai lần build ở hai thời điểm có thể cài thư viện khác nhau. Cải tiến: ghim phiên bản bằng `pip freeze`.
- Deploy hiện **không tự rollback** nếu bản mới lỗi: Smoke test báo đỏ, người vận hành chạy job rollback.
- Ứng dụng dùng SQLite tạo lại từ `seed.sql` mỗi lần deploy, nên dữ liệu thử ở staging không được giữ giữa các bản.
- Poll SCM có độ trễ vài phút (đổi lại không phải mở máy ra Internet).

## 13. Thử push từ máy khác (máy của Thắm)
Ghi lại số build Jenkins tự khởi chạy và chụp màn hình làm bằng chứng Poll SCM.

Mục đích: chứng minh pipeline tự chạy khi **một người ở máy khác** push code, không cần ai chạm vào máy Jenkins. Máy của Thắm **không cài Jenkins, Python hay chạy script**, chỉ cần Git.

1. **Cho Thắm quyền ghi vào repo.** Repo thuộc tài khoản của Toàn. Trên GitHub: repo → Settings → Collaborators → Add people → nhập tài khoản GitHub của Thắm. Thắm nhận lời mời qua email. **Không** dùng chung mật khẩu hay token của Toàn.
2. **Trên máy Thắm:** cài Git for Windows, rồi `git clone https://github.com/toanhc80/DuAnNgheNangCao.git`. Lần push đầu GitHub sẽ mở cửa sổ đăng nhập; Thắm đăng nhập bằng tài khoản của mình.
3. **Làm một thay đổi nhỏ:** ví dụ thêm một dòng vào file ghi chú trong `docs`. Rồi chạy: `git pull`, `git add .`, `git commit -m "Thu push tu may Tham"`, `git push`.
4. **Trên máy Toàn:** chờ khoảng 2 phút (Poll SCM). Trang job tự hiện một lần build mới, và trong phần *Changes* của build thấy commit của Thắm. **Chụp màn hình** làm bằng chứng.
5. Quy ước trong lúc chạy đo: Thắm chỉ push khi đã báo Toàn, để không chen vào các lần đo.

## 14. Điểm cộng: phân tích chất lượng code tự động (pylint)

**Ý tưởng:** pylint là công cụ "chấm điểm" code Python từ 0 đến 10 (cảnh báo code khó đọc, biến không dùng, lỗi tiềm ẩn...). Pipeline có thêm stage **Quality** nằm giữa Build và Test: nếu điểm thấp hơn ngưỡng nhóm đặt thì pipeline **dừng**.

**Cách đặt ngưỡng (làm một lần):**
1. Để nguyên `LINT_MIN_SCORE = '0'` trong `Jenkinsfile` (lúc này stage chỉ đo, chưa chặn gì). Push và chạy một lần.
2. Mở `lint-report.txt` (trong Artifacts của build) hoặc Console Output, xem dòng `DIEM PYLINT: x / 10`.
3. Đặt ngưỡng thấp hơn điểm hiện tại khoảng 0.5. Ví dụ điểm 7.4 thì đặt `'6.9'`. Đặt quá cao thì pipeline đỏ liên tục, đặt quá thấp thì không có ý nghĩa. Ghi lý do chọn ngưỡng vào báo cáo.
4. Push lại, chạy tiếp ≥10 lần để đo.

**Bằng chứng cho báo cáo:**
- Ảnh chụp stage Quality xanh kèm dòng điểm.
- **Một lần dừng có chủ đích:** tạm đặt ngưỡng cao hơn điểm hiện tại (ví dụ `'9.9'`), push, chụp pipeline dừng ở stage Quality, rồi đặt lại ngưỡng.
- Có thể cải thiện điểm bằng cách sửa vài cảnh báo thật (không sửa tính năng) và ghi điểm trước và sau. Chỉ sửa khi đã hiểu cảnh báo.

**Lưu ý:** `pylint` chưa ghim phiên bản, nên điểm có thể đổi khi pylint ra bản mới. Ghi phiên bản đang dùng vào bảng ở mục 0. Điểm cũng sẽ làm tăng thời gian chạy, nên **chốt pipeline có stage này trước rồi mới đo 10 lần**.
