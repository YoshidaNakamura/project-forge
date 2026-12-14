# ST1: ca 1, chỗ người mới có thể kẹt giữa board-opened và shift1-filed (14/12/2026 02:25)
Câu hỏi người thật: người lạ đi xa nhất tới board-opened (12/12), 0 người tới shift1-filed. Công cụ: Copilot CLI (0,36 credit) đọc `content/chapter_1.json`; Asus đối chiếu lại bằng script đọc file đó. Đây là đọc dữ liệu, KHÔNG phải người chơi thật.

## Đã kiểm trong dữ liệu (Asus)
- Chuỗi bắt buộc là một đường thẳng 5 COMMIT: `log_seal` → `reconcile_manifest` (cần `seal_logged`) → `question_mara` (cần `manifest_checked`) → `inspect_camera` (cần `mara_questioned`) → `recover_audit` (cần `camera_checked`); `submit_report` cần `audit_recovered`.
- Hai COMMIT phụ (`linger_mara`, `pull_berth_receipt`) đều cần `audit_recovered`, nên không thể tiêu ngân sách trước khi xong chuỗi. `report_only` bật sau hành động 6; chuỗi chỉ tốn 5. Kết luận: ca 1 KHÔNG có ngõ cụt do hết hành động.
- Vậy người dừng ở giữa không phải vì bị khóa; họ dừng vì không biết bước kế hoặc vì chán. Dữ liệu không nói được là cái nào.

## Giả thuyết của Copilot (chưa có người thật đỡ)
1. Thứ tự ẩn: camera chỉ mở sau khi hỏi Mara, kho audit chỉ mở sau camera; người mới thử sai thứ tự sẽ thấy "chưa được" mà không rõ vì sao.
2. Báo cáo cần đủ 3 ô `actor`, `sequence`, `motive` trên bảng, không chỉ có manh mối.
3. Hai COMMIT phụ không dùng được cho báo cáo (`valid_for_report: false`) nhưng trông như việc điều tra cần làm.

## Dùng thế nào
Không sửa game theo các giả thuyết này. Mốc đo hiện có (`scripts/app/milestone_ping.gd`): `first-commit`, `board-opened`, `first-pin`, `report-opened`, `shift1-filed`; chưa có mốc cho COMMIT thứ 2 tới thứ 5. Việc rẻ nhất trước: đọc số `first-pin` và `report-opened` trên GoatCounter (HP giữ số) để biết người chơi dừng trước hay sau khi ghim. Muốn biết người chơi dừng ở bước nào của 5 COMMIT thì cần thêm mốc giữa chừng (việc code, chờ Minh quyết vì là thay đổi vào bản công khai).

## Số GoatCounter 11/12–14/12 (subagent đọc bảng gsmstudio.goatcounter.com lúc 02:45 ngày 14/12; số trên trang, không ước)
| Mốc | Lượt |
|---|---|
| began | 5 |
| first-move | 5 |
| intro-skipped | 3 |
| first-commit | 4 |
| board-opened | 3 |
| first-pin | 1 |
| report-opened | 1 |
| shift1-filed | 1 |
| shift2-filed, shift3-filed, ending, form-opened | không có |

Tổng 23 sự kiện: Úc 15, Nhật 4, Mỹ 4; Windows 19, macOS 4; nguồn dẫn không rõ.
- Chỗ rơi lớn nhất: 3 lượt mở bảng, chỉ 1 lượt ghim. Khớp hướng "không biết làm gì với bảng", nhưng mẫu chỉ 5 lượt.
- KHÔNG tách được người lạ với lượt của Minh hay của máy mình: bảng không cho biết mốc nào thuộc nước nào. Úc 15 sự kiện có thể gồm lượt của chính Minh (SUY ĐOÁN). Lượt Mỹ 4 sự kiện khớp lượt 13/12 đã ghi ở beta-post-pack.md (dừng ở first-commit). Vì vậy 1 lượt `shift1-filed` CHƯA được tính là người lạ nộp xong ca 1; cần Minh nói anh có tự chơi tới nộp báo cáo trong 11–14/12 không.

## Vì sao mở bảng mà không ghim: Copilot CLI BD1 đọc `scripts/ui/case_board.gd` (14/12 02:47, 0,24 credit; giả thuyết, chưa có người thật đỡ)
- Cách ghim theo code: chọn ô bằng TRÁI/PHẢI (hoặc bấm tab ô), chọn thẻ bằng LÊN/XUỐNG, ENTER để ghim; bằng chuột thì bấm thẻ một lần để chọn, bấm lần nữa mới ghim.
- Giả thuyết xếp theo khả năng: (1) mở bảng khi chưa có bằng chứng nào, chỉ thấy "NOTHING GATHERED YET"; (2) dòng gợi ý phím nói ENTER/CLICK để ghim nhưng không nói phải chọn ô trước; (3) ô đang mở không nhận loại bằng chứng đang có; (4) bấm ghim khi không có thẻ thì không có gì xảy ra, trông như phím hỏng; (5) ghim được nhưng hiện "Pinned, not counted".
- Chưa biết 3 lượt mở bảng thuộc build nào (b109 mới thêm lời nhắc "bằng chứng đến từ COMMIT" khi bảng trống), nên chưa sửa gì. Bước kế có cổng đo: sau khi b110 lên, đọc lại tỷ lệ first-pin trên board-opened.

## Đọc chữ ca 1 như người chơi mới: Copilot CLI NP1 (14/12 02:58, 0,26 credit; OpenCode hết giờ 8 phút nên chuyển công cụ; AI đọc, KHÔNG phải người thật)
- Câu trả lời chính: sau phần briefing và duties, người đọc KHÔNG biết bằng chứng cho bảng chỉ đến từ COMMIT. Câu "Walking, reading and the case board cost nothing. Anything marked COMMIT spends one of tonight's {actions} actions." chỉ nói về chi phí. Lời nhắc khi bảng trống (thêm ở b109) là chỗ duy nhất nói điều này.
- Điểm khác: briefing không nói cách mở bảng hay cách ghim; "there is room for one thing nobody asked you to do" không nói đó là gì; "C0 key" không được giải thích.
- Bỏ: `{actions}` là chỗ điền số lúc chạy, không phải lỗi.
- Chưa sửa gì: chữ trong `content/` là lời thoại và cốt truyện (của Minh). Nếu sau b110 tỷ lệ ghim vẫn thấp thì đề xuất Minh thêm một câu vào briefing.

## 14/12 11:15: soát lại 5 giả thuyết bảng với code hiện có (Asus đọc `scripts/ui/case_board.gd`; giả thuyết, chưa có người thật đỡ)
- (1) đã sửa từ b109: bảng trống hiện "Evidence comes from a COMMIT. A free read goes to the shift log." (`board_canvas.gd:91`, commit c5c59c1, test `tests/test_board_empty_says_how.gd`). Không làm lại.
- (2) yếu: dòng gợi ý đã có "LEFT/RIGHT tab" đứng trước "ENTER/CLICK pin or unpin" (`case_board.gd:52,54`).
- Chỗ hở tìm thấy khi đọc `_take_click` (`case_board.gd:465-496`): bằng chuột, bấm thẻ ĐANG được chọn (mặc định là thẻ đầu) thì ghim ngay; bấm thẻ KHÁC thì chỉ chọn (tiếng tick), phải bấm lần nữa mới ghim. Dòng gợi ý chuột chỉ nói "CLICK pin or unpin". Màn chọn ngôn ngữ có cùng kiểu bấm hai lần và đã có câu nhắc riêng (`language_picker.gd:25` "Click a language, then click it again to confirm."); bảng thì chưa có. 19/23 sự kiện GoatCounter là Windows nên nhiều khả năng dùng chuột.
- Chưa sửa: hai cách sửa đều là quyết định thiết kế (bấm một lần là ghim thì mất cách đọc thẻ bằng chuột mà không ghim; thêm câu nhắc thì cần 8 bản dịch). Chờ Minh chọn. Vẫn chưa biết 3 lượt mở bảng thuộc build nào.

## 14/12 11:13: Reddit, đọc qua Grok Bot (lời khai của công cụ, Asus không mở được reddit.com để kiểm)
- r/browser_gaming (13/12): 1 upvote, 2 bình luận, 1 của GSMstudio. r/itchio (13/12): 1 upvote, 0 bình luận. r/playtesters (11/12): 1 upvote, 0 bình luận. r/aigamedev và r/playmygame: Grok Bot KHÔNG TÌM THẤY bài (tìm hết giờ 2 lần), cần URL bài.
- Bình luận duy nhất của người khác, u/No-Replacement6533 ở r/browser_gaming: "I got stuck at C-17 after skipping the intro. I walked right up to the glowing sign from above and pressed E. Nothing happened." Cuối bình luận ghi "Tested by the Splitpush dev's AI assistant." nên KHÔNG tính là người thật. Số người thật trả lời trên Reddit: 0.
- Việc kiểm được từ lời này (chưa làm): đứng phía trên biển C-17 bấm E có tương tác không, sau khi bỏ qua băng mở đầu.
