# Gameplay Atlas: có nên dùng cho game của GSMstudio? (01/11/2026)

Yêu cầu từ phiên THE SYSTEM, gửi thay Minh. Quyết định là của Minh.

## Kết luận: THỬ NHỎ, tin cậy khoảng 65%

Dùng trang này làm sổ tra **miễn phí** khi bắt đầu nghĩ game kế tiếp. Không dựng gì từ nó **bây giờ**: nút thắt của Project Forge không nằm ở thiết kế mà ở chỗ chưa có người chơi thử thật.

## 1. Trang này là gì (kiểm 01/11/2026)

- `gameplayatlas.loopyhop.com`: 280 cơ chế chia 28 nhóm. Không cần tài khoản, không thấy giá hay paywall.
- **Không ghi tác giả.** Trang "Content & sources" (`/about/`) nói:
  - mỗi cơ chế dẫn nguồn gameplay (tài liệu nhà phát triển, cửa hàng chính thức, wiki cộng đồng có ghi rõ);
  - ảnh là ảnh chụp game thật;
  - phần phân tích, thông số, gợi ý kết hợp là ý kiến riêng của trang.
- **Không thấy giấy phép hay điều khoản dùng lại.** Câu duy nhất về quyền nói rằng ảnh và thương hiệu thuộc về chủ của chúng, và việc trang đưa ảnh vào không cấp quyền dùng lại ảnh. Câu này nằm trong `app.js` của trang, được dựng bằng JS nên không có trong HTML thô; Claude đã kiểm ngày 01/11. Vì vậy coi cả chữ lẫn ảnh là giữ mọi quyền.
- **Trang rất mới, chủ ẩn danh.** Theo RDAP, tên miền `loopyhop.com` đăng ký ngày 18/10/2026 qua Cloudflare. Bản lưu đầu tiên trên Wayback là ngày 26/10/2026. Phát hiện này đến từ lab OpenMausBot (Nova), và Claude đã kiểm lại cả hai mốc. Hệ quả: phần phân tích chưa ai kiểm chứng, còn trang có thể đổi hay biến mất bất cứ lúc nào. Ý nào dùng được thì ghi lại bằng lời của mình vào file của dự án, đừng dựa vào đường link.
- Nhóm gần thể loại của Forge nhất: `narrative` (10 cơ chế) và `puzzles` (10 cơ chế).

## 2. Nó có giúp Project Forge không?

**Gần như không, ở thời điểm này.** Forge đã làm sẵn 3 trong 5 cơ chế trinh thám mà trang mô tả:

| Cơ chế trong trang (nguyên lý) | Forge đã có |
|---|---|
| Thời gian có hạn, theo manh mối này thì phải bỏ manh mối khác | Có: việc XÁC NHẬN tốn lượt, mỗi ca có ngân sách lượt |
| Lựa chọn bây giờ, đến cảnh sau mới tính hậu quả | Có: kết luận ba ca chỉ được phán ở kết thúc |
| Ghép dữ kiện thành lời giải kiểm tra được | Có: bảng chứng cứ (ACTOR/SEQUENCE/MOTIVE) rồi nộp báo cáo |
| Đưa bằng chứng ra phản bác đúng một câu khai | **Chưa có.** Cuộc hỏi Mara hiện chỉ là nghe |
| Vòng thời gian lặp lại, mỗi lần lặp biết thêm | Chưa có; trang tự xếp vào cỡ "medium", hơn 1 ngày |

Nói thẳng: nút thắt hiện giờ là phát hành và người chơi thử.
- Build 62 đang chờ Minh duyệt đẩy lên itch Draft.
- Bộ tin nhắn gửi bạn bè (`docs/store/gui-ban-be-vi.md`) chưa gửi.
- Chưa có một phản hồi người chơi thật nào.

Thiết kế thêm cơ chế lúc này là đoán mò. Có 5 phản hồi đầu tiên rồi mới biết Forge thiếu gì.

## 3. Một prototype đáng dựng trong ≤ 1 ngày, nhưng làm SAU khi có phản hồi

**"Phản bác lời khai"**: lấy một cơ chế từ trang (đưa bằng chứng vào đúng câu sai), ghép với hai hệ thống riêng của Forge (ngân sách lượt và bảng chứng cứ).
- Một nhân chứng, 5 câu khai. Người chơi chọn một thẻ đã ghim trên bảng để chĩa vào một câu.
- Chĩa đúng câu mâu thuẫn thì nhân chứng sửa lời khai và mở ra một dữ kiện mới.
- Chĩa sai thì tốn 1 lượt, đúng kinh tế lượt sẵn có của Forge, nên không đoán bừa được.
- Dựng trên hệ thống sẵn có của Forge: khung thoại, dữ liệu bảng chứng cứ, dữ liệu JSON nội dung. Chủ đề, nhân vật và câu chữ đều mới, là của GSMstudio.
- Cách làm theo kiểu Foreman như cont. 120–121. Claude viết test cho bộ phân xử (câu × thẻ → mâu thuẫn hay không, tốn lượt, mở dữ kiện); OpenCode DeepSeek hoặc Cursor Composer viết code; chấm bằng bộ test, RUN_CERT và MOUSE_CERT.

**Cổng đo** (5 người đã chơi xong Forge, chơi thêm bản thử 10 phút):
- Làm tiếp nếu ≥ 4/5 tự tìm ra câu mâu thuẫn mà không cần ai gợi ý, và ≥ 3/5 chấm "muốn có cái này trong ca sau" từ 7/10 trở lên.
- Bỏ nếu ≥ 3/5 không hiểu phải làm gì khi chưa được giải thích, hoặc trung bình đoán bừa trên 3 lần.

Cơ chế thứ hai đáng nhớ: **vòng thời gian lặp lại**. Chính trang xếp nó cỡ "medium", nên quá 1 ngày; để sau prototype trên.

## 4. Rủi ro và cách dùng an toàn (theo skill `safe-teardown`)

- **Chỉ học nguyên lý.** Không chép chữ phân tích, các bước "loop", ảnh chụp hay bố cục của trang.
- **Không dùng tên các game được trang dẫn** trong game, trang itch, tag hay bài quảng cáo của GSMstudio.
- **Mỗi nguồn tối đa 1 cơ chế cốt lõi.** Prototype trên lấy đúng 1 cơ chế; phần còn lại là hệ thống riêng của Forge.
- **Trước khi ship:** lập bảng "học gì, đổi gì", đặt bản nháp cạnh nguồn để kiểm độ gốc (không câu nào trùng quá 5 chữ liền), và ghi khai báo AI trung thực như Forge đang làm.
- Trang không ghi tác giả hay giấy phép, nên không tải hay lưu lại dữ liệu của trang vào repo. File index tôi tải về để đếm số cơ chế đã xóa sau khi đọc.

## 5. Ai làm gì

Claude (phiên Game Lab) tự đọc trang chủ, trang "Content & sources" và danh mục cơ chế qua web, rồi đối chiếu với code và tài liệu của Forge. Không dùng worker ngoài: việc đọc chỉ mất vài lượt gọi, giao đi còn tốn hơn.
