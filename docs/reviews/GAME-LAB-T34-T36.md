# Việc cho Game Lab: T34, T35, T36 (System Asus soạn 14/12/2026 11:35; Minh 11:19: game là việc của Game Lab)

Số người thật (GoatCounter 11–14/12): began 5 · first-commit 4 · board-opened 3 · first-pin 1 · shift1-filed 1. Chỗ rơi lớn nhất: mở bảng (3) xuống ghim đầu (1). Chi tiết và nguồn: `docs/reviews/ST1-shift1-sticking-points.md`.

Luật chung: test viết trước và phải trượt đúng lý do; không sửa hay làm yếu test cũ; không đụng `content/` (cốt truyện, lời thoại là của Minh); mỗi việc một commit trên main, thông điệp "Txx DONE <mô tả>" hoặc "Txx BLOCKED <lý do>"; hết việc thì commit rỗng "QUEUE EMPTY" lên `claude/lab-status`. Asus chạy gate và export sau mỗi commit; không ai đẩy itch khi Minh chưa nói.

## T34: biển SEAL C-17, bấm E từ phía trên (ưu tiên 1)
Lời báo (bình luận Reddit r/browser_gaming 13/12, do trợ lý AI của một dev khác chơi thử, KHÔNG phải người thật): "I got stuck at C-17 after skipping the intro. I walked right up to the glowing sign from above and pressed E. Nothing happened."
- Tái hiện bằng test headless: bỏ qua băng mở đầu, đưa nhân vật tới sát `InteractionAnchors/SealC17` (`scenes/cargo_room.tscn:272`) từ phía trên, bấm tương tác.
- Nếu tái hiện được: sửa để tương tác nhận từ mọi phía người chơi đi tới được. Nếu không tái hiện được: ghi "T34 BLOCKED không tái hiện" kèm vị trí đã thử.

## T35: người dùng chuột không được báo phải bấm lần nữa để ghim (ưu tiên 2)
- Hành vi hiện tại là cố ý (`tests/test_mouse_board.gd`: bấm lần đầu chọn thẻ, bấm lần nữa mới ghim; chọn là cách duy nhất đọc thân thẻ bằng chuột). KHÔNG đổi thành bấm một lần là ghim.
- Chỗ hở: `scripts/ui/case_board.gd:608` ghi "ENTER PLACES" / "ON BOARD - ENTER REMOVES" kể cả khi `InputGlyphs.mouse`; dòng gợi ý chuột chỉ ghi "CLICK pin or unpin". Asus chưa xác nhận nhãn dòng 608 có thật sự hiện trên màn hình (`OptionLabel` đang `visible = false` trong scene).
- Việc: xác định người dùng chuột nhìn thấy gì sau lần bấm đầu; thêm tín hiệu "bấm lần nữa để ghim" khi đang dùng chuột (chữ chỉ dẫn, Game Lab viết, đủ 8 bản dịch, vừa khung ở mọi cỡ chữ).

## T36: câu băng mở đầu "The log signs it SHIFT LOG." (ưu tiên 3, chỉ soạn phương án)
- HP soát lớp 2: người mới chưa từng thấy tên SHIFT LOG nên câu đọc như câu đố; câu "six at most are COMMITs, and the report takes the last" cũng khó hiểu ở đoạn mở đầu.
- Băng là chữ Minh đã chọn (phương án C). Game Lab KHÔNG sửa trong game; soạn 2–3 cách viết lại vào `docs/reviews/intro-fix-options.md` để Minh chọn.
- Đã đổi trên main (Asus, efa1064): bỏ câu "Ilyan's only a recording now." khỏi dòng 6 ở mọi ngôn ngữ; Minh 11:22 để Asus quyết, Asus giữ.

## T37 (Minh chọn 14/12 11:41, nguyên văn: "B"): sửa dòng 4 của băng theo phương án B của T36
Câu mới: "Walk and read all you like, that's free. A shift is seven actions: up to six COMMITs, then the report. Everything you find goes in the SHIFT LOG." Làm đúng phần "việc kèm theo" đã ghi ở T36 trong `docs/reviews/intro-fix-options.md`: đổi `WANT["time"]` trong `tests/test_intro_tape_c.gd` trước và chạy cho đỏ, rồi sửa `FRAMES` id `time` trong `scripts/ui/intro_cutscene.gd`, `ui.pot` và 8 file `.po` (giữ đúng chữ game dùng cho COMMIT và SHIFT LOG, vừa 4 dòng). Một commit trên main "T37 DONE ...". Asus chạy suite và gate để đo ngắt dòng. Không đẩy itch.
