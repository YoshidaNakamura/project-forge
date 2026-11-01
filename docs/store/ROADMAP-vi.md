# Project Forge: lộ trình từ hôm nay tới khi bán (hoặc dừng)

Bản đầu, 01/11/2026. Viết theo yêu cầu của phiên THE SYSTEM, gửi thay Minh. Minh duyệt từng bước; Claude không đẩy build, không đăng bài, không bật Public, không publish form.
Kế hoạch chi tiết cho chặng beta: [open-beta-plan-vi.md](open-beta-plan-vi.md).

## Tóm tắt

| Mốc | Thời gian (dự kiến) | Cổng để đi tiếp | Giờ của Minh | Tiền |
|---|---|---|---|---|
| M0. Chuẩn bị beta | 01–08/11 (mùa thi) | Build có mã hoàn thành, form xong, các bài đăng đã có nháp | ~10 phút (duyệt) | 0 |
| M1. Beta kín (bạn bè, người Việt) | 09–22/11 | Không còn lỗi chặn đường chơi; có ≥ 10 mã hoàn thành | ~2 giờ | 0 |
| M2. Open beta | 16/11 – khoảng 20/12 | Có 50 góp ý thật | ~2–3 giờ | 0 |
| M3. Quyết định | khoảng 20/12 | Theo 10 cổng (xem dưới) → LÀM TIẾP / SỬA MỘT VÒNG / DỪNG | ~30 phút | 0 |
| M4. Ca 4–5 (nếu LÀM TIẾP) | 01–03/2027 | Mỗi ca mới qua cổng công bằng với người chơi mới | ~1 giờ/tuần (duyệt) | 0 |
| M5. Trang Steam và wishlist | khoảng 04/2027 | Trang Steam đã duyệt và đang công khai | ~3 giờ (tài khoản, thuế, ngân hàng) | 100 USD |
| M6. Steam Next Fest | 14–21/06/2027 (đăng ký trước 25/04/2027) | Demo qua duyệt, trang công khai | ~1 giờ | 0 |
| M7. Phát hành | sau Next Fest, khoảng Q3/2027 | Lỗi chặn đường chơi = 0 | ~1 giờ | 0 |
| M8. Sau phát hành | 4 tuần đầu | Đánh giá, hoàn tiền, lỗi | ~30 phút/tuần | 0 |

Từ M4 trở đi chỉ là khung. Sau M3 sẽ vẽ lại theo số liệu thật.

## Chi tiết từng mốc

### M0. Chuẩn bị beta (01–08/11, Minh đang thi; môn cuối EFB201 ngày 06/11)

- **AI làm:**
  - **Mã hoàn thành trong game:** Claude viết test, OpenCode viết code, theo luật Foreman.
  - **Form góp ý:** theo bản đặc tả trong open-beta-plan.
  - **Trang itch:** sửa thành bản open beta.
  - **Bài đăng:** nháp tiếng Việt và tiếng Anh.
  - **Bảng tổng hợp:** dựng sẵn để Claude chấm 10 cổng.
- **Minh:** không cần làm gì trước 07/11. Nếu muốn, chỉ cần trả lời "ok" cho build 62.
- **Cổng:** build mới qua đủ các cổng kỹ thuật (TESTS, RUN_CERT, WALK_AUDIT, MOUSE_CERT, EXPORT_VERIFIED); form đã chạy thử bằng một lần nộp giả; mọi bài đăng có nháp.

### M1. Beta kín (09–22/11)

- Gửi bộ tin cho 5–10 bạn bè (gui-ban-be-vi.md), rồi đăng vào 1–2 nhóm người Việt mà Minh đã ở trong.
- Claude đọc từng góp ý ngay khi tới. Có lỗi chặn đường chơi thì sửa và ra build mới ngay.
- **Cổng sang M2:** không có lỗi chặn đường chơi nào lặp lại ở ≥ 2 người; ≥ 10 mã hoàn thành hợp lệ.
- **Trùng lịch:** Minh còn việc KDP (hạn 15/11) và itch của PIXon, nên M1 chỉ gửi tin, không đăng diễn đàn.

### M2. Open beta (16/11 – khoảng 20/12)

- Đăng theo đợt lên các kênh miễn phí: itch, intfiction.org, Reddit, Discord. Luật đăng và nháp nằm trong open-beta-plan.
- Mục tiêu: **50 góp ý thật**, tức là có mã hoàn thành hợp lệ hoặc trả lời đúng câu hỏi chỉ người đã chơi mới biết.
- Ước đoán (không phải số liệu): khoảng 20/12 sẽ đủ 50, sớm nhất khoảng 13/12, muộn thì giữa tháng 1.

### M3. Quyết định (khoảng 20/12)

Dùng 10 cổng của thiết kế gốc (docs/prototype/requirement-checklist.md). Ngưỡng gốc tính trên 8 người, ở đây quy ra tỉ lệ:

| # | Cổng (thiết kế gốc) | Ngưỡng gốc | Ngưỡng beta | Đo bằng |
|---|---|---|---|---|
| 1 | Hiểu việc nào làm trôi thời gian | ≥ 5/8 | ≥ 63% | câu hỏi form |
| 2 | Kết luận có dẫn chứng (ca 1) | ≥ 5/8 | ≥ 63% | câu hỏi form, Claude chấm, đối chiếu mã |
| 3 | Đoán bừa trên bảng | ≤ 2/8 | ≤ 25% | mã (số lần ghim bị từ chối) + tự khai |
| 4 | Giờ viết nội dung | ≤ 12 giờ / 10 phút chơi | giữ | Claude đo khi viết ca 4 |
| 5 | Nhận ra 4 vật thể chính | ≥ 6/8 mỗi vật | ≥ 75% | câu hỏi form |
| 6 | Nhận ra 2 lần báo động leo thang | ≥ 5/8 | ≥ 63% | câu hỏi form |
| 7 | Phân biệt âm thanh | ≥ 6/8 | ≥ 75% | câu hỏi form (trừ người chơi tắt tiếng) |
| 8 | Áp lực cam kết 4–5 điểm | ≥ 5/8 | ≥ 63% | thang 1–5 |
| 9 | Đi lại có cảm giác bị tính giờ | ≤ 2/8 | ≤ 25% | câu hỏi form |
| 10 | Hiểu Command đã biết trước vụ vỡ | ≥ 5/8 | ≥ 63% | câu hỏi form, Claude chấm |

Thêm 3 tín hiệu thị trường. Đây là ngưỡng Claude đề xuất, Minh có thể đổi:
- ≥ 50% chấm 4–5 cho câu "muốn chơi thêm ca";
- ≥ 25% sẵn sàng trả từ 5 USD cho bản đủ;
- số mã hoàn thành / số lượt chơi trên trình duyệt (itch analytics) ≥ 15%.

**Quyết định:**
- **LÀM TIẾP** (sang M4): cổng 2 và 3 đều đạt, ≥ 8/9 cổng người chơi đạt, và ≥ 2/3 tín hiệu thị trường đạt.
- **SỬA MỘT VÒNG:** trượt cổng 2 hoặc 3, hoặc trượt ≥ 2 cổng. Sửa đúng một gói theo một giả thuyết, rồi lấy 25 góp ý mới. Thiết kế gốc cho tối đa 2 vòng.
- **DỪNG hoặc ĐỔI HƯỚNG:** sau 2 vòng vẫn trượt; hoặc sau 6 tuần đăng bài chỉ có dưới 20 góp ý thật (tức là không tìm được người chơi miễn phí); hoặc tín hiệu thị trường dưới một nửa ngưỡng.

### M4. Ca 4–5 (01–03/2027, chỉ khi LÀM TIẾP)

- AI viết theo kiểu Foreman. Minh đọc duyệt cốt truyện, khoảng 1 giờ mỗi tuần.
- Cổng: mỗi ca mới qua cổng 2, 3 và 10 với 8 người chưa từng chơi; giờ viết ≤ 12 giờ cho mỗi 10 phút chơi (cổng 4).

### M5. Trang Steam và wishlist (khoảng 04/2027)

- **Steam Direct:** 100 USD mỗi game. Phí không hoàn lại nhưng được trả lại khi game đạt 1.000 USD doanh thu gộp đã điều chỉnh. Nguồn: https://partner.steamgames.com/doc/gettingstarted/appfee, kiểm 01/11/2026.
- **Hai mốc chờ bắt buộc:** từ lúc trả phí phải chờ **30 ngày** mới được phát hành, và trang "coming soon" phải công khai **ít nhất 2 tuần** trước ngày phát hành. Nguồn: https://partner.steamgames.com/steamdirect, kiểm 01/11/2026. Vì vậy phải trả phí trước ngày phát hành dự kiến ít nhất 30 ngày.
- Theo lab OpenMausBot (Claude chưa tự kiểm): phí không trả được bằng Steam Wallet, và Valve thu VAT/GST trên khoản phí.
- **Khai báo AI trên Steam:** Content Survey có một mục riêng về AI tạo sinh, hỏi về nội dung tạo sẵn và nội dung tạo khi game chạy. Forge chỉ có loại tạo sẵn: tranh, truyện, bản dịch. Nguồn: https://partner.steamgames.com/doc/gettingstarted/contentsurvey, kiểm 01/11/2026. Việc phần khai báo có hiện trên trang bán hay không: UNVERIFIED (trang thông báo 01/2024 không tải được).
- **Phần Steam giữ lại:** UNVERIFIED. FAQ của Steamworks chỉ ghi "revenue share %" và trỏ sang Steam Distribution Agreement, văn bản chỉ đối tác đăng nhập mới đọc được. Không ghi con số nào cho tới khi Minh có tài khoản Steamworks và đọc thỏa thuận.
- **Cổng:** trang Steam đã duyệt và đang công khai trước Next Fest. Mục tiêu wishlist trước Next Fest là kinh nghiệm cộng đồng, UNVERIFIED; sẽ đặt sau M3.

### M6. Steam Next Fest

- **Đợt 02/2027:** từ 22/02 (10:00 PST) tới 01/03/2027; hạn đăng ký 10/01/2027, 23:59 PST. Nguồn: https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest/feb_2027, kiểm 01/11/2026.
- **Đợt 06/2027:** từ 14/06 (10:00 PDT) tới 21/06/2027; hạn đăng ký 25/04/2027, 23:59 PDT. Muốn demo có mặt từ Press Preview thì nộp demo và trang bán để duyệt trước 10/05/2027. Nguồn: https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest/june_2027, kiểm 01/11/2026.
- Đợt 10/2027 chưa có ngày.
- **Mỗi game chỉ được dự Next Fest một lần**, nên đừng dự sớm khi demo chưa tốt.
- Điều kiện:
  - trang bán đã công khai;
  - có demo công khai;
  - demo qua duyệt build: nộp trước 5 tuần nếu ra trước Press Preview, hoặc trước 3 tuần nếu ra trước khi lễ hội bắt đầu;
  - game chưa phát hành và chưa từng tham gia Next Fest;
  - không phải bản prologue hay bản rút gọn của một game đã có.
  - Nguồn: https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest, kiểm 01/11/2026.
- **Đề xuất:** nhắm đợt tháng 6/2027. Đợt tháng 2 đòi trang bán công khai và demo trước hạn đăng ký 10/01/2027, trong khi M4 chạy tới tháng 3/2027, nên không kịp. Mốc lùi lại từ đợt tháng 6:
  - trả phí Steam Direct và dựng trang trước khoảng 10/04/2027;
  - đăng ký trước 25/04;
  - nộp demo trước 10/05.

### M7. Phát hành (Steam và itch)

- **itch:**
  - mặc định itch giữ 10% doanh thu, người bán tự chỉnh từ 0% tới 100%;
  - cổng thanh toán (PayPal, Stripe) thường lấy 0,30 USD + 2,9% mỗi giao dịch, nên itch khuyên giá từ 2 USD trở lên;
  - ví dụ một bản 10 USD, giữ phần itch mặc định 10%: còn 8,41 USD, tức 10 − 1 − 0,30 − 0,29.
  - Nguồn: https://itch.io/docs/creators/payments, kiểm 01/11/2026.
- **Khai báo AI trên itch:** bắt buộc gắn thẻ ở mục "AI Disclosure" trên trang sửa dự án. Trang có gắn thẻ sẽ hiện ở mục AI Assisted, còn không gắn thì có thể bị gỡ. Nguồn: https://itch.io/docs/creators/quality-guidelines, kiểm 01/11/2026. docs/store/itch-page.md đã có đoạn khai báo đầy đủ.
- Giá dự kiến 5–8 USD: chỉ là ước đoán, sẽ chốt sau tín hiệu ở M3.

### M8. Sau phát hành

Bốn tuần đầu: sửa lỗi, trả lời đánh giá, viết một devlog. Claude đọc đánh giá; Minh chỉ trả lời những đánh giá cần tiếng của tác giả.

## Việc doanh nghiệp: Minh tự kiểm với nguồn chính thức

Đây không phải lời khuyên pháp lý hay thuế. Chỉ là danh sách việc cần hỏi đúng nơi:
- **Visa 500, điều kiện 8105** (giờ làm, kể cả việc kinh doanh của mình, tính vào trần trong kỳ học; Minh đã chốt 40 giờ mỗi 2 tuần): https://immi.homeaffairs.gov.au/visas/getting-a-visa/visa-listing/student-500
- **ABN** (cần khi kinh doanh, kể cả bán trên itch/Steam): https://www.abr.gov.au/business-super-funds-charities/applying-abn
- **Thu nhập từ bán game và thuế:** https://www.ato.gov.au/businesses-and-organisations/starting-registering-or-closing-a-business
- **Phỏng vấn thuế của Steam và itch** (mẫu W-8BEN cho người không ở Mỹ): làm trong trang tài khoản của từng nơi, khi tới M5 và M7.

## Ai làm gì, tính theo giờ (ước đoán)

| Chặng | Giờ Minh | Giờ AI (phiên Claude và worker) |
|---|---|---|
| M0–M3 (beta tới quyết định) | khoảng 4–5 giờ trong 7 tuần | khoảng 8–12 giờ |
| M4 (ca 4–5) | khoảng 12 giờ trong 12 tuần | khoảng 30–50 giờ |
| M5–M8 | khoảng 8–10 giờ | khoảng 15–20 giờ |

Giờ của Minh cho việc kinh doanh tính vào trần 40 giờ mỗi 2 tuần trong kỳ học. Mỗi tuần sẽ ghi lại để Minh tự đối chiếu.
