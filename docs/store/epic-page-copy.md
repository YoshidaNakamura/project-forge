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

## About, bản 2 (285 từ, 1588 ký tự; giới hạn 10,000)
Asus viết 12/12 13:1x từ: 2 câu mở của Grok G-EP3; dữ kiện Copilot CP-EP3 tra trong code (lưu: main.gd `_save_checkpoint` :3613, :3653, :3656; chơi lại từng ca: ui.pot:725 "REPLAY SHIFT %d", progress_service.gd:84 `replay_unlocked`; báo cáo sai vẫn nộp được và hiện lại ở phần kết: ending_resolver.gd:60-70, main.gd:2071-2101, Asus CHƯA mở hai chỗ này). Bỏ chữ "ark ship": Copilot không tìm thấy cụm này trong lời game, Asus grep xác nhận (chỉ có id "ark"). Copilot CP-EP4 (12/12 13:1x) đối chiếu 7 câu: 6 đúng (bảng không chấm đúng sai và không tự nối: case_board_state.gd:84-92; báo cáo sai vẫn nộp được: report_service.gd:21-46; kết luận đã nộp hiện lại ở phần tổng kết: main.gd:3984-4009, 2070-2101; lưu trên Windows: checkpoint_service.gd:60-103), 1 sai đã sửa: chơi lại bắt đầu từ ca đã chọn và chơi tiếp các ca sau (main.gd:3043-3054). Asus chưa tự mở các dòng này. OpenCode OC-EP2 viết lại gượng ("hand it in", "the people above you"), không dùng.

In Cargo Bay C a seal has been cut, and the log already blames a worker. You are the night auditor, the one who checks the record: for three night shifts you walk the ship, pin what you find to a case board, and file only what you can prove.

Each shift gives you seven actions. Only what you commit to your log spends one; walking, looking around and the case board cost nothing. Your last action each shift is filing your report.

The board is where you pin evidence and link one piece to another. It does not solve the case for you. A report that claims more than you proved can still be filed, and the game goes on; what you filed is carried to the end and shown back to you.

Three shifts, three parts of the ship: Cargo Bay C, Growth Ring B, Holding Row. After the third there is one last decision about the log, and four endings.

The game saves as you go, so you can stop and continue. After an ending you can start again from a shift you choose; that shift and the ones after it play again.

You walk with keyboard or gamepad; the mouse works in menus, the board and the report. Sound captions. Text in English, Vietnamese, Japanese, Simplified Chinese, Spanish, French, German, Brazilian Portuguese and Russian.

About 40 minutes (my estimate), four endings.

Made with AI help. The story and code were written with an AI assistant (Claude); room backdrops, portraits and cover are AI images (Gemini) repainted from the game's own renders. Music is four CC0 tracks by human composers from OpenGameArt; sound, type and interface are made by the game's own scripts. Eight of the nine languages are machine translated and not yet checked by a native speaker.

## Features
- Three night shifts: seven actions each, and the seventh is your report.
- Only a COMMIT spends an action; walking and the board cost nothing.
- Pin evidence, link it, file only what you can prove.
- Keyboard or gamepad to walk, mouse for menus. Sound captions.
- Text in nine languages; eight are machine translated and no native speaker has checked them yet.

## Privacy và hỗ trợ (OpenCode OC-EP3, 12/12/2026; Asus kiểm dữ kiện với code trên main)
Kiểm 13:2x: trong `scripts/`, đường ra mạng chỉ có (1) `music_pack.gd` HTTPRequest, chỉ chạy khi `on_web`; (2) `main.gd:1262-1270` mở link form, bị chặn khi `SettingsService.store_build()` (epic, sell, portal: `settings_service.gd:80`); (3) `milestone_ping.gd`, chỉ demo web. Nhánh claude/eos-backend (chưa gộp, đã bỏ) có gọi mạng: nếu sau này gộp thì đoạn dưới SAI. Câu chỉ nói về game; Epic Games Store và launcher có chính sách riêng của Epic. [SUPPORT EMAIL] do Minh điền (không dùng email cá nhân).

Privacy statement (63 từ):
This game is single-player and runs offline. It makes no network requests, and there is no account, no analytics, no ads and no in-game purchases. Saves and settings are files on your own computer and are never sent anywhere. This statement covers the paid Windows version only. The free browser demo on another site is a different build and is not covered here.

Footer (24 từ):
Offline, single-player. No network requests, no account, no analytics, no ads, no purchases. Saves stay on your PC. Paid Windows build; demo is separate.

Support (15 từ):
Support: email [SUPPORT EMAIL]. GSMstudio is one person, so email is the way to reach me.

## Lớp 3, giá so với game cùng loại: Grok G-PR1 13/12 03:26 (lời Grok; Asus mới kiểm 1 giá)
- Grok đưa bảng game trinh thám 2D đội nhỏ trên Steam; 4 dòng có độ dài: USD 4,99 / 1,5 giờ; 4,99 / 1,7 giờ; 4,99 / 2 giờ; 6,99 / 2,33 giờ. Trung vị khoảng USD 2,97 mỗi giờ.
- Project Forge khoảng 40 phút (ước lượng, chưa đo): giá 4,99 là 7,49 USD/giờ, giá launch 3,99 là 5,99 USD/giờ, tức gấp 2–2,5 lần trung vị. Giá tuyệt đối thì ngang game gần nhất (MIGO: Streaming Death, 1,5 giờ, 4,99) nhưng game ngắn hơn một nửa.
- Grok nghiêng về hạ giá (tin khoảng 70%): cân nhắc 2,99, hoặc giữ 4,99 và nói rõ 4 kết thúc là giá trị chơi lại. Hai game trinh thám dài khoảng 1 giờ (Stillwater, Nut City Blues) Grok đoán là miễn phí (INFERRED).
- Asus kiểm bằng API tìm kiếm của Steam 03:27: The Bird of the North giá 6,99 (app 4655600), khớp. MIGO: Streaming Death không ra trong tìm kiếm: CHƯA kiểm. Các dòng còn lại CHƯA kiểm. Không có dòng nào từ Epic Games Store.
- Giá là việc của Minh: chưa đổi gì. Bằng chứng nhu cầu (nửa còn lại của lớp 3) vẫn là 1 lượt người lạ tới bảng, 0 nộp xong ca 1.

### Kiểm lại 13/12 11:28 (Grok G-PR2 + Asus tự kiểm giá bằng API tìm kiếm Steam, cc=us)
- Giá Asus đã đọc trên Steam, khớp lời Grok ở 7/8 dòng: The Bird of the North 6,99 (app 4655600); Murder Is Game Over 4,99 (1940090); MIGO: Streaming Death 4,99 (2291880); MIGO: Deal Killer 4,99 (2478850); MIGO: Murder Otaku 5,99 (3485220); Pixel P.I. 5,99 (2448910); Murder At The House 2,99 (2416630). MIGO: The Blackinton Curse (Grok ghi 5,99): CHƯA kiểm.
- Stillwater (2133930) và Nut City Blues (2670920): API không trả giá; Grok nói API ghi `is_free: true`. Asus chưa mở trang.
- Độ dài: chỉ 1 dòng có trên trang cửa hàng (The Bird of the North, "playtime of 120–160 minutes", lời Grok). Các số còn lại Grok lấy từ trang bên thứ ba (INFERRED) và tự sửa: 1,7 giờ của Murder Is Game Over là "Main + extras", không phải cốt truyện chính. Grok không mở được howlongtobeat.com.
- Trung vị Grok tính lại: khoảng 3,00–3,15 USD/giờ từ 3 dòng có độ dài; Forge 4,99 cho 40 phút là 7,49 USD/giờ, gấp khoảng 2,4 lần. Mẫu chỉ 3 dòng và độ dài của Forge chưa đo, nên đây là giả thuyết.
- Epic: Grok ghi hai game Murder Is Game Over có bán trên Epic giá 4,99 (SEEN theo lời Grok; Asus chưa kiểm).
- Grok tự khai đã chạy nhầm 1 lệnh shell (`echo`, không sửa gì) dù prompt cấm.

## Người mua đọc, lượt 2 (OpenCode CLI OC-EP4, model hy4-flash-free, 14/12 01:29; AI đọc, KHÔNG tính là người thật; chưa sửa gì vào chữ)
Công cụ so chữ trang với một danh sách dữ kiện do Asus viết. 7 điểm; Asus xếp lại:
- Đáng sửa (đúng với game, làm trang thật hơn): (a) "Eight of the nine languages are machine translated." nên thêm ý chưa có người bản ngữ đọc; (b) "seven logged actions each, one report a shift" dễ hiểu thành 7 hành động rồi thêm báo cáo, trong khi báo cáo chiếm hành động thứ bảy (`report_only` ở hành động 6).
- Nhỏ: nói rõ không lồng tiếng; lưu trên máy, không đồng bộ cloud; chỉ Windows.
- Bỏ: "ark ship" và "mouse works in menus, the board and the report" bị báo sai chỉ vì danh sách dữ kiện của Asus viết thiếu, không phải lỗi của trang.
- 14/12 01:40: ba câu đã sửa theo hai điểm "đáng sửa" ở trên; 1 người soát ngữ cảnh mới (Sonnet, chỉ đọc) đối chiếu code: `action_budget` 7 ở cả 3 ca, `report_only` sau hành động 6. Lưu ý của người soát: người nộp báo cáo sớm thì báo cáo không phải hành động thứ bảy (chấp nhận được cho chữ cửa hàng); `docs/i18n/glossary-vi.md` ghi founder là người bản ngữ tiếng Việt, nên nếu Minh đã đọc bản tiếng Việt thì câu "no native speaker has checked them" sai với tiếng Việt: CHỜ MINH xác nhận.
