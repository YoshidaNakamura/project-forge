# Epic store page: English copy (việc 7)

Nháp: OpenCode OC-EP1 (DeepSeek V4.1 Flash Free), 12/12/2026. Asus bỏ 4 câu không có trong dữ kiện ("The cases start small", "everything else spends one, so you cannot do all of it", "The board does not tell you the answer...", "what you leave out stays out") và thêm câu dịch máy vào đoạn khai AI. Số ký tự đếm bằng máy. Giới hạn: docs/store/epic-page-requirements-vi.md.
Đối chiếu với code (Copilot CP-EP2, 12/12; Asus kiểm lại): 8 câu đúng; sửa 3 câu: lượt hành động (luật game: "only COMMIT spends", content/chapter_2.json:10; có COMMIT mang chữ "Read", :325), chuột không đi lại được (tests/test_mouse_answers.gd:12), 40 phút chưa đo (chỉ ca 1 có đếm phút). Số từ/ký tự ở tiêu đề About là của bản trước khi sửa. Lớp 2 (người đọc như người mua) và lớp 3: CHƯA KIỂM. Nhạc: đúng khi bản nhạc mới (claude/music-oga) đã phát hành.

## Short description (chọn một; Epic: bản Anh ~200 ký tự)
A (178): Project Forge: a pixel-art detective game on an ark ship. You are the night auditor. Three shifts, seven logged actions each. Pin evidence, link it, file only what you can prove.
B (163): The log blames a worker. You are the night auditor on an ark ship, three shifts to check it. Pin evidence to the case board, link it, file only what you can prove.
C (173): Pixel-art detective game on an ark ship. Night auditor for three shifts: Cargo Bay C, Growth Ring B, Holding Row. Seven logged actions a shift. File only what you can prove.
D (187; Grok G-EP3 viết lại sau khi đọc như người mua, Asus đề xuất dùng bản này): A cut cargo seal, and the log blames a worker. As night auditor on a ship, walk it for three shifts, link the evidence, and report only what you can prove. About 40 minutes, four endings.

## Người mua đọc (Grok Bot G-EP3, 12/12; lớp 2 lần 1, do AI đọc, KHÔNG tính là người thật)
- Bản B: vấp ở "three shifts to check it" (không rõ "it" là gì); đọc xong vẫn không biết vì sao nên quan tâm.
- Từ người lạ không hiểu: ark ship, night auditor, COMMIT, case board, link it, Growth Ring B, Holding Row, chain of command, file.
- Còn hỏi trước khi trả 4,99: có lưu giữa chừng không; xem kết khác có phải chơi lại từ đầu; kiểu đoán thủ phạm hay đối chiếu giấy tờ; báo cáo sai thì sao. (Copilot CP-EP3 đang tra câu trả lời trong code.)
- Đoạn AI: không làm bỏ đi vì nói cụ thể; để cuối About (đang đúng chỗ).
- 3 trang game trinh thám trả phí (Duck Detective, The Case of the Golden Idol, Murder by Numbers; Grok ghi SEEN từ snippet tìm kiếm, Asus chưa mở): câu 1 nói thể loại hoặc người chơi là ai, câu 2 nói hành động; không trang nào mở bằng thuật ngữ riêng.
- Grok đề xuất 2 câu mở About: "In Cargo Bay C a seal has been cut, and the log already blames a worker. You are the night auditor: for three night shifts you walk the ship, pin what you find to a case board, and file only what you can prove."

## About (194 từ, 1120 ký tự; giới hạn 10,000)
You are the night auditor on an ark ship. For three night shifts you walk the ship, read what is there, and decide what the record says.

Each shift gives you seven actions. Only what you COMMIT to your log spends one; walking, looking around and the case board cost nothing. Your last action each shift is filing your report.

In Cargo Bay C a seal is cut and the log blames a worker. Then Growth Ring B, then Holding Row. Pin what you find to the case board and link it.

You file only what you can prove. The report goes up the chain of command. After the third shift there is one last decision about the log.

You walk with keyboard or gamepad; the mouse works in menus, the board and the report. Sound captions. Text in English, Vietnamese, Japanese, Simplified Chinese, Spanish, French, German, Brazilian Portuguese and Russian.

About 40 minutes (my estimate), four endings.

Made with AI help. The story and code were written with an AI assistant (Claude); room backdrops, portraits and cover are AI images (Gemini) repainted from the game's own renders. Music is four CC0 tracks by human composers from OpenGameArt; sound, type and interface are made by the game's own scripts. Eight of the nine languages are machine translated.

## Features
- Three night shifts, seven logged actions each, one report a shift.
- Only a COMMIT spends an action; walking and the board cost nothing.
- Pin evidence, link it, file only what you can prove.
- Keyboard or gamepad to walk, mouse for menus. Sound captions.
- Text in nine languages, eight of them machine translated.
