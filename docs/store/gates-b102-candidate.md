# Gate ứng viên build 102 (10/12/2026, T27)

Nhánh `claude/b102-candidate`, commit được gate: `1df3fdc`. Các commit sau nó chỉ là docs.

Thành phần:
- `aad4679`: đầu `claude/b101-stranger` (đã đóng băng, không sửa).
- `claude/play-minutes` `77eedb0` (T25), rồi `522af63` (T25b). Gộp `522af63` vướng 1 xung đột ở khối biến
  của `tools/playtest_run.gd`: giữ cả hai phía (`_full` và các biến sell của T22, cùng `_started_msec` của T25b).
- `claude/full-sell` `4512d68` (T26 + T26b).
- `febe8ff` (T27): số phút chơi ca một nằm cạnh mã FS1, nên cũng đi qua `ProgressService._codes_kept()` ở cả 3 chỗ:
  nạp, ghi và đếm. Bản store (Windows Full, Epic, portal) bỏ `shift_one_minutes`/`shift_one_play_ms` mà bản beta
  để lại, không ghi lại và không đếm thêm. Bản beta giữ nguyên.
  Viết test trước trong `tests/test_t22_windows_full.gd` `_beta_profile` (đỏ 4, sau đó xanh). Thử mutant: bỏ chặn
  đếm thì 1 test đỏ, bỏ chặn nạp thì 3 test đỏ.
- main `56164aa` (chỉ thêm `CLAUDE.md` ở gốc repo).
- `FORM_MINUTES_ENTRY` vẫn rỗng (main.gd), chờ Minh thêm câu hỏi vào form.

## Cloud (Linux, Godot 4.7.1, Xvfb + opengl3) trên `1df3fdc`: 31 gate PASS

| Gate | Kết quả |
|---|---|
| Import, Import2 | PASS (không crash lần này) |
| Suite | TESTS PASSED |
| Dịch x8 | 0 hard miss mỗi tiếng |
| CodeChecker | CHECKER TESTS PASSED |
| RunCert, Pad, Vi, Opening | RUN_CERT PASSED, 26 ảnh mỗi lượt |
| RunCertReload | RUN_CERT PASSED, 29 ảnh, 3 lần nạp lại |
| RunCertDemo | RUN_CERT DEMO PASSED, 9 ảnh; "the real play clock timed shift one (1 min, run 1 min)" |
| RunCertFull (`-- --full`) | RUN_CERT PASSED, 28 ảnh, "Windows Full: no code or form on 1456 frames" |
| Walk, WalkOpening | WALK_AUDIT PASSED, 19 điểm |
| Mouse, MouseOpening | MOUSE_CERT PASSED |
| ExitGate (bản Linux) | EXIT_GATE PASS: rc 0, leaked 0, rs_null 0, script_errors 0, booted 1 |
| ExportWinProto, ExportWinFull | PASS: "Windows Prototype" và "Windows Full", mỗi file 120.053.232 byte, VS_FIXEDFILEINFO 0.100.0.0 |
| VerifyExport (2 exe) | EXPORT_VERIFIED, đủ 17 file mỗi exe |
| Feature trong pack | Prototype: opening_trial, không sell_build. Full: sell_build + opening_trial, store_build() đúng. Cả hai đều không có demo_shift1 |
| ExeProtoRunCert (`--main-pack` exe Prototype, `--opening`) | RUN_CERT PASSED, 26 ảnh |
| ExeFullRunCert (`--main-pack` exe Full, `--full`) | RUN_CERT PASSED, 28 ảnh, không có mã hay form trên 1416 khung |
| Visual, VisualOpening | KHÔNG TÍNH: renderer phần mềm, main cũng trượt. Chỉ chạy trên máy thật |

Tổng 31 = Import x2, Suite, dịch x8, CodeChecker, RunCert x7, Walk x2, Mouse x2, ExitGate, Export x2, VerifyExport,
kiểm feature, ExeRunCert x2.

sha256 của bản xuất trên cloud (không phát hành): Prototype `f4e48a7c…5bed045`, Full `9c5a1461…2fd8ace`.

Preset "Web Demo" (`demo_shift1,opening_trial`, `build/web_demo/index.html`) không đổi. Test `test_t22_windows_full.gd`
`_presets` kiểm 7 preset cũ giữ nguyên tên, feature và đường dẫn. Cloud không xuất được bản web vì template tự build
chỉ có trên máy Minh.

## Còn phải chạy trên máy thật (Asus/HP)

- VISUAL_CHECK và `--opening`.
- ExitGate bản Windows.
- Xuất web (Web Demo, Web Demo Music), sau đó verify_export.
- Chạy chính file .exe trên Windows.
- butler: KHÔNG chạy.

Lệnh: `powershell -ExecutionPolicy Bypass -File tools\release_gates.ps1 -Ref claude/b102-candidate -ExpectCommit <sha đầu nhánh>`.
Script này chưa xuất "Windows Full". Nếu cần bản Full thì chạy riêng:
`& $Godot --headless --path . --export-release "Windows Full" build/windows-full/ProjectForge.exe`, sau đó verify_export.

## T25c (11/12/2026): lỗi focus còn sót, gate lại trên `ae1b6ab`

- Copilot CP-T25b: một khung hình chạy lúc không focus đã xóa cờ focus-out, nên khi focus quay lại, khung kế tiếp
  tính luôn khoảng bị che. Sửa trên `claude/play-minutes` `4f4d8f6`: mọi lần đổi focus (ra hoặc vào) đều đánh dấu
  khoảng đó, khung kế tiếp không tính (`_focus_changed_since_frame`). Test viết trước: `_focus_blink` (đỏ 4, sau đó
  xanh). `_review_fixes` nay chờ khung đầu sau khi focus lại bị bỏ (4900/5900 thay vì 5000/6000).
- `ae1b6ab` = `a11c7fa` + gộp `4f4d8f6`, không xung đột. So với `a11c7fa` chỉ đổi `scripts/app/main.gd` và
  `tests/test_play_minutes.gd`.
- Cloud (Linux, Xvfb + opengl3), trên cây của `ae1b6ab`: Import x2, Suite TESTS PASSED, dịch x8 0 hard miss,
  CodeChecker, RunCert/Pad/Vi/Opening/Reload/Demo/Full PASSED (Demo: "1 min, run 1 min"), Walk x2, Mouse x2,
  ExitGate bản Linux PASS (worktree sạch: rc 0, booted 1, leaked 0, rs_null 0, script_errors 0; giống hệt `a11c7fa`).
- Không chạy lại trên cloud: xuất exe và verify_export (cloud không có template; diff không đụng preset hay xuất bản),
  VISUAL (chỉ máy thật).
