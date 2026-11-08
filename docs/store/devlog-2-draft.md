# Devlog 2 (nháp, soạn 08/11/2026, chưa đăng)

**Dùng khi nào:** khoảng 15–18/11, kênh #2 trong `82-KENH-DU-PHONG.md`.

**Điều kiện đăng:** bìa C2 và câu giới thiệu mới đã lên trang itch. Nếu chưa lên thì đoạn về bìa sai, không được đăng.

**Nhận định** (Game Lab và critic cùng ý): thứ mới thật chỉ có chữ trên bìa, nên tin còn mỏng. `82` ghi: đăng khi không có gì mới thì giống spam.
- Nên đăng kèm một thay đổi thật trong game nếu có trước 18/11, hoặc kèm số tuần 1 nếu số đó đáng kể (lấy từ `81`, không ước đoán).
- Không có cả hai thì đừng đăng.
- Thêm ý nào thì soát lại vòng 2 bằng một critic ngữ cảnh mới.

**Ảnh đính kèm:**
- bìa C2: `build/store/project-forge-cover-630x500.png`;
- một ảnh mũi tên: `itch-build65-ch1-arrow.jpg` trong thư mục ghi chú chung. Ảnh chụp ca 1 trên itch ngày 08/11, mũi tên chỉ con dấu C-17.

---

**Title**
```
New words on the cover, and a closer look at the arrow
```

**Body**
```
Project Forge is a free detective game for desktop browsers, in open beta until 30 November: three night shifts, about forty minutes to an hour.

New words on the cover. The cover now says what the game is, a detective game, and asks: were you right? You find out at dawn.

A closer look at the arrow from the last post. If your next task is off screen, or hidden under the task list or another part of the on-screen display, a small double arrow at the edge of the screen points to it. When the task is in plain view, the arrow goes away. If you played on 7 November and got stuck looking for something, it is worth another try.

The request is the same: play to the last card, then paste the completion code (FRG-XXXX-XXXX) into the feedback form linked at the top of the game page - a short form, email optional. The question I care about most: did you file each conclusion because of the evidence, or did you guess?

The cover art, like the backdrops and portraits, is an AI image (Gemini); the story and most of the code were written with Claude. The full list is on the game page.
```

## Soát
**Vòng 1** (critic ngữ cảnh mới, 08/11 khoảng 16:40). Kết luận "sửa rồi mới đăng", có 8 điểm. Game Lab đã kiểm lại từng điểm trong code và sửa cả 8:
1. Mũi tên bị trình bày như tin mới, trong khi devlog 1 đã báo nó là "New in this build". Đã đổi thành "a closer look at the arrow from the last post".
2. Câu "A new cover" nói quá, vì hình vẫn là ảnh Gemini cũ, chỉ đổi chữ. Đã đổi thành "New words on the cover".
3. Câu chê "A duty route mystery" tự hại mình, vì màn hình tiêu đề (`scripts/ui/title_screen.gd:187`) và banner trang (`tools/build_store_banner.py:63`) vẫn in cụm này. Đã bỏ.
4. "Behind one of the on-screen panels" dễ hiểu ngược: mở case board hay shift log là ẩn cả HUD, kéo theo mũi tên (`scripts/app/main.gd` `_sync_hud_visibility`). Đã đổi thành "the task list or another part of the on-screen display".
5. "First days of the beta" sai, vì build 64 chỉ chạy một ngày. Đã đổi thành "on 7 November".
6. Câu "stops bobbing" đúng theo code nhưng chưa có test, và với người đọc lại thừa. Đã cắt.
7. Người lạ không biết game là gì. Đã mở bài bằng free, chơi trên trình duyệt máy tính, 3 ca, 40–60 phút.
8. Bài có tin chính là ảnh AI, nên đã ghi rõ ngay trong bài: bìa là ảnh Gemini, phần chữ và đa số code viết cùng Claude.

**Vòng 2:** chưa chạy. Chạy khi chốt bài, vì lúc đó bài sẽ có thêm thay đổi game hoặc số tuần 1.

## Căn cứ cho từng ý (kiểm 08/11)
- "free detective game for desktop browsers", "open beta until 30 November", "three night shifts", "about forty minutes to an hour": trang itch và devlog 1.
- "a detective game", "were you right? You find out at dawn": chữ trên bìa C2.
- Mũi tên, theo `scripts/ui/objective_pointer.gd` `place()`:
  - hiện khi mục tiêu ở ngoài màn hình hoặc bị một khung HUD che;
  - ẩn khi mục tiêu nằm ở chỗ trống trên màn hình;
  - `tests/test_objective_pointer.gd` kiểm cả hai trường hợp (bộ test HUD và `_test_faded_caption_is_not_hud`).
- "played on 7 November": beta mở 07/11 với build 64. Build 65, có mũi tên, lên itch 08/11.
- Câu xin chơi và câu hỏi: lấy nguyên từ devlog 1.
- Dòng AI: lấy từ đoạn "How it was made" trên trang itch.
