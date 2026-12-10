# Gate phát hành: một lệnh trên máy thật

Script: `tools/release_gates.ps1` (Windows PowerShell 5.1, chỉ ký tự ASCII nên không cần BOM).
Viết 10/12/2026 cho build 98 (nhánh `claude/b98-candidate`), dùng lại được cho build sau.

**Script KHÔNG BAO GIỜ chạy butler và không đẩy gì lên itch.** Nó dừng sau khi
xuất bản build và kiểm gói, rồi in sẵn dòng lệnh butler để chạy tay sau khi Minh nói "đẩy".

## Chạy thế nào (máy HP, trong thư mục repo `C:\Users\minhn\dev\project-forge`)

```powershell
git fetch origin claude/release-gates-script; git show origin/claude/release-gates-script:tools/release_gates.ps1 | Out-File -Encoding ascii $env:TEMP\release_gates.ps1
powershell -ExecutionPolicy Bypass -File $env:TEMP\release_gates.ps1 -Ref claude/b98-candidate -WebTemplateSource "<đường dẫn bản OneDrive của forge-web-4.7.1-2d-nothreads-release.zip>"
```

Dòng đầu lấy script từ nhánh mà không đổi gì ở bản checkout chính (script nằm trên
nhánh `claude/release-gates-script` cho tới khi được gộp; khi đó thay tên nhánh ở dòng đầu).
`-Ref` là nhánh cần kiểm (build 98: `claude/b98-candidate`), khác nhánh chứa script.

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

1. Craft pre-push như build 96 (script đó nằm ngoài repo, không có trong lệnh này).
2. `butler push "<worktree>\build\web_demo" gsmstudio/project-forge:html --userversion <N>`. Kênh Windows: không đẩy.
3. Ghi sổ: dòng mới trong `docs/store/builds.md` (SHA-256 lấy từ summary.txt), `tests/fixtures/checkpoints/build<N>.json`,
   RELEASED += N, preset Windows lên 0.<N+1>.0.0. Quay lui = build 96 (itch 2582580).

## Đã kiểm

- 10/12 trên cloud (Linux, Godot 4.7.1, Xvfb + opengl3), commit 62bf006: Suite TESTS PASSED; 8 ngôn ngữ 0 hard miss;
  CHECKER TESTS PASSED; RUN_CERT `--pad`, `--lang=vi`, `--opening` PASSED (26 ảnh mỗi lượt); MOUSE_CERT và
  MOUSE_CERT `--opening` PASSED. Cloud không chạy được ExitGate (cần Windows: tasklist, cygpath, APPDATA),
  VISUAL_CHECK (renderer phần mềm lệch ảnh), xuất bản web (template tự build chỉ có trên máy Minh).
- Script thử trên cloud bằng PowerShell 7.4 với Godot/Python giả: chạy đủ, gate trượt thì không xuất,
  sai commit dừng mã 2, worktree bẩn dừng, thiếu template báo rõ, `-Only` tách dấu phẩy đúng.
- Soát bằng một phiên Claude ngữ cảnh mới: 2 lỗi thật đã sửa (gói nhạc phải dùng `--export-pack`; `-WorktreeDir` trỏ vào trong repo chính có thể detach bản checkout chính, nay bị chặn) + 2 lỗi nhỏ đã sửa (timeout giết cả cây tiến trình; kiểm Python thật bằng `--version`).
- CHƯA KIỂM: chạy thật trên Windows PowerShell 5.1 ở HP (lần chạy đầu là lần thử thật).
