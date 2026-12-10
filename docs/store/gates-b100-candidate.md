# Gate ứng viên build 100 (10/12/2026)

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
