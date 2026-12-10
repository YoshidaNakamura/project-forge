# Gate ứng viên build 100 (10/12/2026)

## Bản cuối (T10b + T14): `ecd8d10` + commit ghi chép này

Nhánh `claude/b100-candidate` = main `979ab98` (build 99) + `claude/fs1-end-card` `0fd41b6` (fast-forward)
+ merge `claude/intro-fixes` `1299d4f` (71f6f14) + merge `claude/cjk-key-glyph` `bdbf3d0` (f478505), không xung đột,
+ `ecd8d10`: cắt lại 2 font CJK cho chữ ja/zh sau khi gộp (`tools/subset_cjk_font.py`, Fusion Pixel 2026.10.16,
fontTools 4.60.1; zh_CN 1387 ký tự, ja 1285). Commit sau `ecd8d10` chỉ là docs.

Cloud (Linux, Godot 4.7.1, Xvfb + opengl3) trên `ecd8d10`: **26 gate PASS + Import qua khi chạy lại** (lần đầu Godot crash, xem dưới), 0 gate trượt vì lỗi game.

| Gate | Kết quả |
|---|---|
| Import | Lần đầu FAIL rc 139: Godot crash (segfault, `Index type_b ... out of bounds` khi nạp lại `fusion_pixel_ja.otf` trong .godot cũ). Thử lại 6 lần (worktree mới x2, nâng từ 2765701 x3, từ f478505 x1): đều qua. Asus cũng có thể gặp khi worktree cũ nạp lại font này: chạy lại. |
| Import2 | PASS |
| Suite | TESTS PASSED |
| Dịch x8 | 0 hard miss mỗi tiếng |
| CodeChecker | CHECKER TESTS PASSED |
| RunCert, Pad, Vi, Opening | RUN_CERT PASSED, 26 ảnh mỗi lượt |
| RunCertReload | RUN_CERT PASSED, 29 ảnh, 3 lần nạp lại |
| RunCertDemo (`-- --demo`) | RUN_CERT DEMO PASSED, 9 ảnh |
| Walk, WalkOpening | WALK_AUDIT PASSED, 19 điểm |
| Mouse, MouseOpening | MOUSE_CERT PASSED |
| ExitGate (bản Linux) | PASS: rc 0, leaked 0, rs_null 0, script_errors 0, booted 1 |
| Visual, VisualOpening | KHÔNG TÍNH (renderer phần mềm, main cũng trượt). Chỉ máy thật. |

### T14: bản Windows (preset "Windows Prototype")

- Preset Windows Prototype và Windows Epic đã là `0.100.0.0` (file + product) từ sổ build 99 (979ab98): không cần sửa.
- Xuất trên cloud bằng template chính thức 4.7.1 (`windows_release_x86_64.exe`): `ExportWindows` PASS, exe 120.045.376 byte,
  sha256 `741f0249c622fbd4d510a83eef0fb0fffe343e06138d9eeb9a3e4ba5350947da` (bản cloud, không phát hành; bản phát hành do máy Minh xuất).
  VS_FIXEDFILEINFO đọc ra FileVersion 0.100.0.0, ProductVersion 0.100.0.0.
- `verify_export.py` trên exe: EXPORT_VERIFIED (17 file cần có đều có).
- Chạy thử pack nằm trong exe bằng Godot Linux cùng bản (`--main-pack ProjectForge.exe`; cloud không chạy được .exe):
  khởi động headless 600 khung: rc 0, 0 lỗi script, có `saves/chapter_start.json` (đã vào ca một);
  `playtest_run.gd -- --opening` trên pack đó: RUN_CERT PASSED, 26 ảnh (chơi hết ca một tới kết).
  Lượt RUN_CERT không `--opening` trên pack exe trượt ở "board opens on B" là đúng: preset có `opening_trial`,
  nên cảnh mở đầu luôn chạy, lượt thường không chờ nó.
- Lưu ý nội dung: bản Windows là game đủ 3 ca, không phải demo. Cuối ca một nó hiện mã FS1 kiểu cũ (dòng mã + phím O
  mở form) rồi sang ca hai; thẻ kết lớn 24 px mới chỉ có ở bản demo (`demo_shift1`, Web Demo).
- Chưa kiểm (máy thật): chạy chính file .exe trên Windows, VISUAL_CHECK, ExitGate Windows, xuất web (template tự build).

Lệnh trên Asus (PowerShell 5.1), `<sha>` = đầu nhánh `claude/b100-candidate`:

    powershell -ExecutionPolicy Bypass -File tools\release_gates.ps1 -Ref claude/b100-candidate -ExpectCommit <sha>

## Lần trước (T10, `0fd41b6`, đã thay bằng bản trên)

Nhánh `claude/b100-candidate` = main `979ab98` (build 99) + `claude/fs1-end-card` `0fd41b6`
(T7 thẻ kết FS1 + T13 sửa 3 lỗi Copilot và lỗi chồng bước `--reload`/`--demo`). Gộp kiểu fast-forward, không xung đột.
Commit sau `0fd41b6` trên nhánh này chỉ là file ghi chép này (docs, không xuất vào game).

## Cloud (Linux, Godot 4.7.1, Xvfb + opengl3), trên `0fd41b6`

Chạy bản Linux của danh sách gate trong `tools/release_gates.ps1` (cùng script, cùng dòng PASSED). Không có pwsh,
và script .ps1 chỉ chạy trên Windows (đường dẫn, taskkill, cygpath).

| Gate | Kết quả |
|---|---|
| Import x2 | PASS |
| Suite | TESTS PASSED |
| Dịch x8 (vi ja zh_CN es fr de pt_BR ru) | 0 hard miss mỗi tiếng |
| CodeChecker | CHECKER TESTS PASSED |
| RunCert, RunCertPad, RunCertVi, RunCertOpening | RUN_CERT PASSED, 26 ảnh mỗi lượt |
| RunCertReload | RUN_CERT PASSED, 29 ảnh, 3 lần nạp lại |
| `playtest_run.gd -- --demo` (không có trong .ps1) | RUN_CERT DEMO PASSED, 9 ảnh |
| Walk, WalkOpening | WALK_AUDIT PASSED, 19 điểm |
| Mouse, MouseOpening | MOUSE_CERT PASSED |
| ExitGate (bản Linux: XDG_DATA_HOME thay APPDATA) | PASS: rc 0, leaked 0, rs_null 0, script_errors 0, booted 1 (đếm, không chặn: 4 ObjectDB leaked, 2 resources in use) |
| Visual, VisualOpening | KHÔNG TÍNH: Visual trượt 11 tư thế ở cloud; main `979ab98` trượt đúng 11 tư thế đó (số điểm ảnh lệch hơi khác) = renderer phần mềm. VisualOpening không chạy trên main để so. Chỉ máy thật. |

Lượt chạy thử trên `c8987f0` (trước T13) bắt được lỗi chặn: RunCertReload trượt ("the demo end card comes up after
the filing") vì nhánh `--demo` dùng lại bước 20/21 của `--reload`. Main qua. `0fd41b6` sửa (bước demo thành 30/31).

## Cloud không làm được: phải chạy trên Asus/HP

- VISUAL_CHECK và `--opening` (cần GPU thật).
- ExitGate bản Windows.
- Xuất Web Demo, Web Demo Music (`--export-pack`), Windows Prototype: template web tự build chỉ có trên máy Minh.
- `verify_export.py`, SHA-256, chơi thật trong trình duyệt (thẻ kết: phím O, chặn tab, tay cầm Y).
- butler: KHÔNG chạy. Chỉ HP đẩy, khi Minh nói thẳng với HP.

Lệnh trên Asus (PowerShell 5.1), `<sha>` = đầu nhánh `claude/b100-candidate` lúc chạy:

    powershell -ExecutionPolicy Bypass -File tools\release_gates.ps1 -Ref claude/b100-candidate -ExpectCommit <sha>
