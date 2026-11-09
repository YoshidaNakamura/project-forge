# Devlog 2: "Builds 66 to 68" (nháp, soạn lại 09/11/2026, chưa đăng)

**Đăng khi nào:** sáng 09/11, cùng lúc đẩy build 68, sau khi Minh bấm duyệt trong phiên Game Lab.
- Nếu build 68 chưa lên itch thì chưa đăng: phần lớn bài kể thay đổi của build 68.
- Bản nháp cũ ("New words on the cover...") bỏ. Lý do: lúc đó chưa có thay đổi thật trong game. Giờ đã có ba build.

**Luật viết** (Minh, 09/11): kể đúng những gì đã đổi, không tự khen, không hứa. Mọi bản sửa lấy từ teardown chỉ là giả thuyết cho tới khi người lạ xác nhận, nên bài không nói "dễ hơn" hay "tốt hơn".

**Ảnh đính kèm** (chụp trong game, ca 1, build 68; ảnh trước/sau ở thư mục ghi chú chung, `build68-*.png`):
- ảnh nhân vật dưới cần cẩu, trước và sau.

---

**Title**
```
Builds 66 to 69: what changed
```

**Body**
```
Project Forge is a free detective game for desktop browsers, in open beta until 30 November: three night shifts, about forty minutes to an hour.

What builds 66 to 69 change:

- Shift one starts in line with seal C-17, your first task: hold the up key and you walk straight to it. Until you have finished the game once, the camera also rests on the seal for a moment after the shift-one briefing.
- The status line says AMBER ALERT or RED ALERT where it said ACTION and a number.
- The COMMIT question for each task on your list opens with that task, for example "Reconcile container BIO-6: accept its transfer line into your shift log?"
- In Cargo Bay C, the crates, planters and consoles you cannot walk through are drawn a shade lighter, most of all along the top edge; a console at a dead end no longer has a lamp; and the gantry crane fades while you stand under it.
- Coming back to a shift under way, the recorded briefing and the HOW THE SHIFT RUNS page do not play again. From build 68, you start where you stood at the last save, for example your last COMMIT or a press of Esc.
- You can click the ENTER chip on a COMMIT question to confirm it.
- The card at the end of shift one shows a shift-one code (FS1-XXXX-XXXX). If you stop there, you can paste that code into the feedback form.
- The title screen says A DETECTIVE GAME, like the cover.
- Pressing E with nothing in reach plays a sound and shows "NOTHING IN REACH" for 2.5 seconds, instead of nothing.
- At the start of shift one, the key strip names three keys: move, interact, pause.
- If you have not taken an action 40 seconds into your first play of shift one, one line, shown once, names your first step.
- In the browser, the language screen on your first visit says to click inside the game once if the keys do nothing.
- In the browser, if the game finds that your browser is not keeping saves, it shows one notice.

These changes come from an AI reviewer's play-through of the first minutes, from looking at how other detective games open, and from reading how open-source games teach their first minutes. Whether they help, I will only know from your answers.

The request is the same: play to the last card, then paste the completion code (FRG-XXXX-XXXX) into the feedback form linked at the top of the game page - a short form, email optional. The question I care about most: did you file each conclusion because of the evidence, or did you guess?

Made by one developer with an AI assistant (Claude); the backdrops, portraits and cover are AI images (Gemini). The full list is on the game page.
```

## Căn cứ cho từng ý (kiểm 09/11, trên nhánh build-68)
- Mở đầu ("free detective game for desktop browsers", "open beta until 30 November", "three night shifts", "about forty minutes to an hour"): trang itch.
- Chỗ xuất phát thẳng hàng con dấu: `scenes/cargo_room.tscn` Player (88, 288); `tests/test_first_step_path.gd`. Thử bằng bộ điều khiển thật: giữ W thì dừng ở y 102, con dấu C-17 được nhắm tới.
- Camera dừng ở con dấu: build 66, `main.gd` `_glance_at_first_step`: ca 1, chưa tốn lượt nào, chưa từng chơi xong một ván.
- AMBER ALERT / RED ALERT: `content/chapter_*.json` `hud_text`, đủ 9 thứ tiếng.
- Câu hỏi COMMIT mở bằng tên việc: 9 lời nhắc ở 3 ca; ví dụ lấy nguyên văn từ `content/chapter_1.json`.
- Khoang C: `tools/build_backdrops.py` `lift_blockers` và `quiet_cells`; cần cẩu: `scripts/presentation/overhead_fade.gd`; `tests/test_bay_readability.gd`.
- Vào lại ca: build 66 (không phát lại lời dặn), build 68 (`player_at` trong bản lưu; lưu lúc COMMIT và lúc bấm Esc); `tests/test_resume_stand.gd`. Bài không nhắc chuyện lưu khi cửa sổ mất focus, vì chưa thử trên trình duyệt.
- Chip ENTER: build 66, `dialogue_panel.gd` `confirm_chip_rect`.
- Mã FS1: build 67; form câu 1 nhận FS1 từ tối 08/11.
- Tiêu đề A DETECTIVE GAME: build 68, `title_screen.gd`.
- "an AI reviewer's play-through": người soát lớp 2 ngày 08/11 là một phiên Claude ngữ cảnh mới, không phải người thật, nên bài nói rõ.

## Soát
- Vòng 3 (09/11 sáng, phần build 69, critic ngữ cảnh mới): "sửa rồi mới đăng"; 3 dòng nói quá (dòng 40 giây chỉ cho lần chơi đầu và chỉ một lần; dòng bấm vào khung chỉ ở lần vào đầu; hai ý trong một gạch). Đã sửa theo, đổi "used E" thành "taken an action" cho đúng code.
- Vòng 1 (09/11, critic ngữ cảnh mới, chỉ đọc code): "sửa rồi mới đăng". Không có chữ khen hay lời hứa; 5 chỗ nói quá và 4 chỗ khó hiểu với người đọc tiếng Anh thứ hai. Game Lab kiểm lại trong code và sửa cả 9:
  1. ca 3 ghi ACTION 1, không phải 3; "read like a turn counter" là suy đoán của người soát lớp 2, nên bỏ;
  2. chỉ 9 câu COMMIT của việc trong danh sách đổi; các câu COMMIT khác giữ nguyên;
  3. cả thân vật sáng hơn một bậc, viền trên hai bậc, không chỉ viền;
  4. game còn lưu ở nhiều lúc khác; bản lưu trước build 68 không có chỗ đứng;
  5. camera lướt ở mọi lần bắt đầu ca 1 mới cho tới khi chơi xong một ván, không chỉ lần đầu;
  6–9. "hold up" → "hold the up key"; câu chip ENTER và câu mã FS1 viết lại cho rõ; câu dẫn danh sách gọn lại.
- Vòng 2: không chạy (tối đa 2 vòng; bài đã sửa theo đúng câu người soát đề xuất).
