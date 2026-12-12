# Gate chập chờn trên HP: nguyên nhân theo Copilot CP-FL1 (12/12/2026)

Hiện tượng (builds.md, dòng build 103): HP chạy đủ bộ lần 22:47 trượt RunCertPad (32/1312 khung sai glyph) và RunCertOpening ("board did not open"); chạy riêng từng gate thì qua; lần đủ bộ 23:00 qua.
Trạng thái: GIẢ THUYẾT của Copilot (đọc code, không chạy). Asus chưa tái hiện, chưa sửa.

1. **95%: RunCertOpening.** `--opening` chờ số khung cố định (SETTLE = 24, tools/playtest_run.gd:35; nhánh stage 1 ở :180-190) rồi mới bấm, trong khi cảnh mở đầu tự chạy tiếp theo delta thật không giới hạn (Copilot dẫn opening_screen.gd:101-110, 164-170; Asus chưa mở đúng file, đường dẫn Copilot ghi không khớp `git ls-files`, cần tìm lại). Máy chậm hay bận thì cảnh đã tự qua trước lúc bấm. Hướng sửa: ở chế độ chứng nhận, đóng băng tự chạy, chỉ phím mới đẩy cảnh.
2. **85%: hết giờ tiến trình.** Mỗi gate có hạn 25 phút (tools/release_gates.ps1:72, 123-130); chạy đủ bộ trên máy đang bận dễ chạm hạn.

Việc cần trước khi sửa: (a) tái hiện trên HP bằng cách chạy RunCertOpening 10 lần liền khi máy đang tải nặng, đếm số lần trượt; (b) Claude viết test đỏ; (c) công cụ viết code.
