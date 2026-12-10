# Gate phát hành: một lệnh trên máy thật

Script: `tools/release_gates.ps1` (Windows PowerShell 5.1, chỉ ký tự ASCII nên không cần BOM).
Viết 10/12/2026 cho build 98 (nhánh `claude/b98-candidate`), dùng lại được cho build sau.

**Script KHÔNG BAO GIỜ chạy butler và không đẩy gì lên itch.** Nó dừng sau khi
xuất bản build và kiểm gói, rồi in sẵn dòng lệnh butler để chạy tay sau khi Minh nói "đẩy".

**Trang này là nơi DUY NHẤT ghi cách phát hành** (gộp vào main 10/12/2026, Minh duyệt "Làm đi").
Bài học: công cụ nằm ngoài repo thì mất khi reset máy (`craft_prepush.ps1` và app Craft Anything
mất ở lần reset Asus 05/12; lệnh đẩy chỉ ghi trong bộ nhớ project trên cloud). Thứ gì cần để phát hành
thì đặt trong repo này, không đặt ở OneDrive hay bộ nhớ phiên.

## Chạy thế nào (HP hoặc Asus, trong thư mục repo `C:\Users\minhn\dev\project-forge`)

```powershell
git fetch origin; git show origin/main:tools/release_gates.ps1 | Out-File -Encoding ascii $env:TEMP\release_gates.ps1
powershell -ExecutionPolicy Bypass -File $env:TEMP\release_gates.ps1 -Ref <nhánh ứng viên> -ExpectCommit <mã commit>
```

Dòng đầu lấy script từ main mà không đổi gì ở bản checkout chính.
`-Ref` là nhánh cần kiểm (ví dụ `claude/b99-candidate`). Thiếu template web ở
`C:\Users\minhn\dev\godot-templates\` thì thêm `-WebTemplateSource` trỏ tới bản OneDrive
`AI-Automation\tools-dev\forge\godot-templates\forge-web-4.7.1-2d-nothreads-release.zip`.

Không dùng máy trong lúc chạy (khoảng 30–45 phút): các gate có cửa sổ tự gửi phím và chuột.
Tắt Godot và ProjectForge trước, script sẽ từ chối chạy nếu thấy chúng đang mở.

## Nó làm gì

1. `git fetch`, tìm đúng commit của `-Ref` (tên nhánh hoặc mã commit; không gắn cứng 62bf006
   vì hai luồng khác đang thêm commit vào nhánh). `-ExpectCommit abc1234` để bắt buộc đúng commit.
2. Tạo hoặc dùng lại worktree riêng `C:\Users\minhn\dev\forge-wt-release` (không đụng bản checkout chính).
   Worktree có thay đổi chưa commit thì dừng, không ghi đè.
3. Chạy các gate, mỗi gate một file log trong `build\gates\<nhãn>\` của worktree.
   Gate chỉ qua khi mã thoát 0 VÀ có dòng "PASSED" của nó.
4. Chỉ khi mọi gate chặn đều qua: kiểm template web (thiếu thì chép từ `-WebTemplateSource`),
   xuất "Web Demo" và "Windows Prototype" (`--export-release`), "Web Demo Music" (`--export-pack`, vì đây là gói nhạc chứ không phải trang web), kiểm từng file ra là file mới
   (tên preset sai thì Godot im lặng không xuất), chạy `tools\verify_export.py` (EXPORT_VERIFIED), in SHA-256.
5. Ghi `summary.txt`; dòng cuối `RELEASE_GATES PASSED` hoặc `RELEASE_GATES FAILED: <tên gate>`.
   Mã thoát 0 = qua, 1 = có gate trượt, 2 = không khởi động được.

## Bộ gate

| Tên | Lệnh | `-Set Full` | `-Set Remaining` |
|---|---|---|---|
| Import, Import2 | `--editor --quit` hai lần (bài học 10/12: cache font CJK cũ) | có | có |
| Suite | `tests/run_tests.gd` | có | |
| Tr-vi … Tr-ru | `check_translations.py` x8 ngôn ngữ, 0 hard miss | có | |
| CodeChecker | `test_check_completion_code.py` | có | |
| Visual | `visual_check.gd` | có | |
| VisualOpening | `visual_check.gd -- --opening` (chặn như các gate khác từ 1367714, khi ảnh mẫu opening_lines đã là câu A) | có | |
| RunCert, RunCertReload | `playtest_run.gd`, `-- --reload` | có | |
| RunCertPad, RunCertVi, RunCertOpening | `-- --pad`, `-- --lang=vi`, `-- --opening` | có | có |
| Walk, WalkOpening | `playtest_walk.gd` (+ `--opening`) | có | |
| Mouse, MouseOpening | `playtest_mouse.gd` (+ `--opening`) | có | có |
| ExitGate | `tests/exit_errors_gate.sh` qua Git Bash | có | có |

- Mặc định là `Full`. Lý do: kết quả HP ngày 10/12 chỉ đúng cho commit 62bf006; nhánh đã/sẽ có commit
  mới (cảnh mở đầu, nút tay cầm ở menu pause), nên phải chạy lại hết.
- `-Set Remaining` chỉ đủ trên 62bf006; trên commit khác script ghi CẢNH BÁO vào summary.
- `-Only Mouse,ExitGate` chạy riêng vài gate (không xuất build). `-NoExport` bỏ phần xuất. `-DryRun` chỉ in kế hoạch.
- Đường dẫn mặc định (Godot winget, Git Bash, worktree, template) đổi được bằng tham số cùng tên; xem đầu file script.

## Sau khi PASSED (chỉ khi Minh nói "đẩy")

1. **Chơi thật bản xuất** (thay Craft pre-push, công cụ đó đã mất khi reset máy). Phục vụ
   `<worktree>\build\web_demo` ở localhost (`python -m http.server 8098 --bind 127.0.0.1`), mở bằng trình duyệt,
   rồi đi: chọn ngôn ngữ → BEGIN SHIFT ONE → cảnh mở đầu chạy hết hoặc ENTER → vào Bay C có dòng FIRST STEP
   → ESC → menu pause có dòng mở form → phím O gọi tới link Google Form giống main. Chụp ảnh từng bước.
   Build 98 qua bước này ngày 10/12.
2. **butler:** chỉ chạy ở máy đã `butler login`. Ngày 10/12 chỉ HP còn đăng nhập. Trên Asus, butler nằm ở
   `C:\Users\minhn\tools\butler\butler.exe` (không để trong AppData\Local, vì terminal thật không thấy
   thư mục app tạo ra ở đó). `butler status gsmstudio/project-forge` trước, rồi
   `butler push "<worktree>\build\web_demo" gsmstudio/project-forge:html --userversion <N>`. Kênh Windows: không đẩy.
3. **Sau khi đẩy** (luật từ build 73, 11/11): chỉ hỏi `<trang>/html_url/<upload>?sig=...` cho tới khi nó trỏ build mới;
   kiểm file game bằng HEAD, không bao giờ GET trước khi itch xử lý xong (GET sớm bị Cloudflare cache 404);
   rồi mở frame trong trình duyệt.
4. Ghi sổ: dòng mới trong `docs/store/builds.md` (SHA-256 lấy từ summary.txt), `tests/fixtures/checkpoints/build<N>.json`,
   RELEASED += N, preset Windows lên 0.<N+1>.0.0. Test không được ghim cứng số phiên bản (test_lo86 từng chặn sổ 98).
   Quay lui = build trước đó trong builds.md.

## Bẫy đã gặp

- `visual_check.gd -- --opening --update --only=opening_lines` chỉ chụp cảnh mở đầu với 1 dòng chữ, không khớp lượt
  chạy đủ (lệch 15.675 điểm ảnh, 10/12). Muốn dựng ảnh mẫu thì lấy `build/visual/<pose>.actual.png` của lượt chạy đủ
  `--opening`, rồi chạy lại hai lần cho chắc.
- `index.pck` không tất định: HP và Asus xuất cùng commit ra pck khác hash. So hash wasm và music.pck, không so pck.
- Trên itch, `music.pck` đến với `content-encoding: gzip`, `content-length` 6761035 nhưng body đã giải nén 8656292 byte
  (HP đo 10/12). Game không được từ chối gói vì lệch Content-Length: chỉ in `MUSIC_PACK note: ...`, cấu trúc pck quyết định.

## Nợ kỹ thuật

- Nhạc web (music_pack.gd, 10/12): gói `music.pck` đúng cấu trúc (header, danh mục, mọi file nằm trong body) nhưng byte
  âm thanh bên trong hỏng vẫn được nhận và cache; khi đó bài nhạc có thể im hoặc rè tới khi nhạc đổi khóa cache.
  Chưa sửa (soát khác hãng lần 2, không chặn). Cách sửa nếu cần: so md5 từng file trong danh mục pck với md5 ghi lúc xuất.

## Đã kiểm

- 10/12 trên cloud (Linux, Godot 4.7.1, Xvfb + opengl3), commit 62bf006: Suite TESTS PASSED; 8 ngôn ngữ 0 hard miss;
  CHECKER TESTS PASSED; RUN_CERT `--pad`, `--lang=vi`, `--opening` PASSED (26 ảnh mỗi lượt); MOUSE_CERT và
  MOUSE_CERT `--opening` PASSED. Cloud không chạy được ExitGate (cần Windows: tasklist, cygpath, APPDATA),
  VISUAL_CHECK (renderer phần mềm lệch ảnh), xuất bản web (template tự build chỉ có trên máy Minh).
- Script thử trên cloud bằng PowerShell 7.4 với Godot/Python giả: chạy đủ, gate trượt thì không xuất,
  sai commit dừng mã 2, worktree bẩn dừng, thiếu template báo rõ, `-Only` tách dấu phẩy đúng.
- Soát bằng một phiên Claude ngữ cảnh mới: 2 lỗi thật đã sửa (gói nhạc phải dùng `--export-pack`; `-WorktreeDir` trỏ vào trong repo chính có thể detach bản checkout chính, nay bị chặn) + 2 lỗi nhỏ đã sửa (timeout giết cả cây tiến trình; kiểm Python thật bằng `--version`).
- 10/12 chạy thật trên Windows PowerShell 5.1: Asus (11:58–12:04) và HP, cả hai trên `claude/b98-candidate` @ 1367714:
  RELEASE_GATES PASSED, 0 cảnh báo. HP đẩy build 98 (itch html 2657240) từ bản xuất của HP.
