# Băng mở đầu: 3 phương án sửa (Minh chọn 1)

Nguồn: OpenCode OC-IN3 (DeepSeek V4.1 Flash Free), 12/12/2026 11:2x; Asus chép từ màn hình. Lý do sửa: docs/reviews/intro-tape-vs-shift1.md (băng hứa 3 điều ca 1 làm ngược). Chưa sửa truyện; sửa xong phải dịch lại 8 ngôn ngữ.

**Nhận xét của Asus (đọc trước khi chọn):** cả A, B, C đều nói thẳng "ảnh 23:14:02 có Mara ở lối đi, giá trống, đúng phút log ghi transfer verified". Đó là manh mối người chơi phải tự tìm trong ca 1 (content/chapter_1.json:96), nên đưa vào băng là lộ đáp án. Nếu chọn, giữ dòng 3 mơ hồ, ví dụ: "Lane 2's camera keeps a still every few minutes. Sometimes it and the log don't tell the same story." Câu "Ilyan is only a recording now" cũng lạ tai: Ilyan chỉ vắng trên sàn, chưa chết.

## A — tối thiểu (giữ dòng 1, 2, 5)
1. They gave you my nights, then. Every bunk on this ship is shared; someone's asleep in yours already.
2. Bay C sits at four degrees and the seals fog up if you breathe on them. Check the seal, not its tag. I caught two wrong tags last week.
3. Lane 2's camera keeps stills of the aisle all night. One at 23:14:02 shows Mara standing there and the cradle empty; the log calls that same minute a verified transfer.
4. Walk and read all you like, that's free. A shift is seven actions; up to six are COMMITs, and filing the report takes the last. The log signs it SHIFT LOG, not you.
5. After Bay C they rotate you: Growth Ring B, then G. My jacket still smells of Ring B's reclaim water. Nobody ever told me what they keep on G.
6. At the end you file a report to Command; nothing comes back. Ilyan is only a recording now. Log only what you can prove.
163 chữ (~60 s). Rủi ro (OpenCode): dòng 6 làm lộ chuyện Ilyan, dòng 3 nói thẳng mâu thuẫn, mất cái nghi ngờ của người kiểm toán.

## B — 4 dòng
1. Bay C sits at four degrees; check the seal, not its tag.
2. Walk and read all you like, that's free. A shift is seven actions; six at most are COMMITs, and the report takes the last. The log signs it SHIFT LOG.
3. Lane 2's 23:14:02 still shows Mara in the aisle, cradle empty — the minute the log calls a verified transfer.
4. At the end you file a report to Command; nothing comes back. Log only what you can prove.
77 chữ (~30 s). Rủi ro: bỏ giường chung, Ilyan và Ring B, tàu thấy nhỏ và băng nghe như hướng dẫn chơi.

## C — giữ lời hứa làm móc câu
1. They gave you my nights. Every bunk's shared; someone's asleep in yours.
2. Bay C sits at four degrees; check the seal, not its tag. I caught two wrong tags last week.
3. Lane 2 stills Mara in the aisle at 23:14:02, cradle empty, the minute the log calls a verified transfer. I never learned which was wrong.
4. Walk and read all you like, that's free. A shift is seven actions; six at most are COMMITs, and the report takes the last. The log signs it SHIFT LOG.
5. After Bay C you rotate to Growth Ring B, then G. Nobody told me what they keep on G.
6. At the end you file a report to Command. I never learned who reads it; no answer ever came back. Ilyan's only a recording now. Log only what you can prove.
136 chữ (~52 s). Rủi ro: lộ tên Mara và 23:14:02 ngay đầu, mất phần tự khám phá; người đọc có thể thấy truyện bỏ dở.

OpenCode chọn C ("mọi dòng đúng với game, móc câu không tốn gì; A đúng nhưng nhạt, B mất cái rợn").
Asus đề xuất: C, nhưng sửa dòng 3 cho mơ hồ (không tên, không giờ) và bỏ "Ilyan's only a recording now". Còn là giả thuyết: chưa có người thật nghe băng.

**Minh chọn C (13/12 22:24, phiên Asus, trả lời câu "A, B hay C; Asus nghiêng C, dòng 3 viết mơ hồ").** Làm: bản C, dòng 3 viết mơ hồ (không tên Mara, không giờ 23:14:02) để không lộ manh mối ca 1; các dòng khác giữ nguyên chữ C. Chưa sửa trong game; sửa xong dịch lại 8 ngôn ngữ.

**Đã vào game trên nhánh claude/intro-tape-c (13/12 23:09–23:20).** Chữ cuối, khác bản C ở 3 chỗ, đều do Asus chọn và hoàn tác được: (1) dòng 3 mơ hồ: "Lane 2's camera keeps a still every few minutes. Sometimes it and the log don't tell the same story. I never learned which was wrong."; (2) dòng 6 bỏ "to Command" vì `tests/test_intro_cutscene.gd` có sẵn danh sách chữ lộ truyện gồm "command": "At the end you file a report. I never learned who reads it; …"; (3) dòng 2 thêm "just" ("just check the seal") vì bản gốc để chữ "week." rơi một mình cuối dòng (test có sẵn). Test của Claude: `tests/test_intro_tape_c.gd` (đỏ 127 kiểm trước khi sửa). Dịch 8 ngôn ngữ: Copilot CLI (IN3, IN4; 1,13 credit), Asus chọn phương án theo số đo ngắt dòng và thay 5 chữ Hán không có trong font đã cắt (况楚称诉剩) bằng chữ đồng nghĩa thay vì tải font về cắt lại. CHƯA có người bản ngữ nào đọc 8 bản dịch.
