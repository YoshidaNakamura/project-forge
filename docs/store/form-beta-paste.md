# Form open beta: bản dán sẵn (soạn 07/11/2026)

**ĐÃ DỰNG XONG (07/11/2026, Claude qua Chrome, Minh chọn "Claude điền form"):**
- Form: `Project Forge — open beta feedback`, id `1tu3E9HzsyDiazrAYoxLy1SVtr39EnUagfjddOfNO3Bw`. Đây là form cũ, đã sửa: 6 câu cũ bị xóa, thay bằng 17 mục dưới đây.
- Đã kiểm khi dựng:
  - cả 17 mục khớp đúng tiêu đề, kiểu câu và số lựa chọn;
  - phần xem trước hiện đúng ô chữ, ô tick, nút tròn, bảng lưới, thang 1–5;
  - câu 1 từ chối "hello" kèm lời báo, và nhận `frg-dw8x-de0f`;
  - không thu email, không giới hạn 1 lượt;
  - **chưa publish**.
- Bảng trả lời: `Project Forge — open beta feedback (Responses)`, id `18iOO2qAYH1niNqT5bXr9XBFgXVCxMTJg4kdSuJllO0c`. Chỉ Minh là chủ, không chia sẻ cho ai. Cột A là Timestamp, cột B là mã. Claude đọc được bảng này qua Drive, nên đếm hằng ngày không cần Minh xuất file.
- **Minh còn làm:** mở form và bấm **Publish**. Rồi lấy link: Copy responder link, hoặc Send, biểu tượng link, Shorten URL. Đó là `[FORM LINK]`. Nộp thử thì dùng `FRG-DW8X-DE0F`; Claude bỏ mã này khi đếm, nên không phải xóa bản nộp thử.

Phần dưới là đặc tả đã dùng để dựng, giữ lại để đối chiếu. Lý do làm lại: form cũ là bản nháp 6 câu từ 17/10, thiếu câu dán **mã hoàn thành** và câu 13 (D1). Đặc tả gốc nằm ở `open-beta-plan-vi.md` mục 2.

## Cài đặt (Settings)

- Tiêu đề form: `Project Forge — open beta feedback`
- Responses: **Collect email addresses = Do not collect**; tắt "Limit to 1 response" (vì nó bắt đăng nhập Google).
- Bảng trả lời (Responses → Link to Sheets) để riêng tư, chỉ Minh xem.
- **Câu 1 phải là câu hỏi đầu tiên.** CSV xuất ra sẽ có cột 0 là Timestamp, cột 1 là mã, nên lệnh đếm là:
  `python tools/check_completion_code.py --csv responses.csv --column 1`
  Dòng tiêu đề của CSV sẽ bị đếm thành 1 mã `invalid`; trừ đi 1.

## Mô tả form (Form description)

```
Please fill this in after your first ending, before replaying. There are no wrong answers - I'm testing the game, not you. Privacy: this form does not collect your email or name; answers are read only by the developer (with Claude, the AI assistant the game was made with) and are never sold or shared. Email at the end is optional, only if you want a reply or a credit.

Hãy điền sau khi bạn tới đoạn kết đầu tiên, trước khi chơi lại. Không có câu trả lời sai - mình thử game, không thử bạn. Form không thu email hay tên; chỉ người làm game (cùng Claude, trợ lý AI đã cùng làm game) đọc câu trả lời, không bán hay chia sẻ cho ai. Email ở cuối là tùy chọn, chỉ khi bạn muốn được trả lời hoặc được ghi tên cảm ơn.
```

## Câu hỏi

Không câu nào bắt buộc. Google Forms không tự đánh số, nên số ở đây chỉ để đối chiếu với ROADMAP.

**1. Short answer**
```
Completion code from the last card (FRG-XXXX-XXXX). Not finished? Leave this blank and answer the next question. / Mã hoàn thành ở thẻ cuối (FRG-XXXX-XXXX). Chưa chơi xong thì để trống và trả lời câu tiếp theo.
```
Tùy chọn: Response validation → Regular expression → Matches → `^\s*[Ff][Rr][Gg]-?[0-9A-Za-z]{4}-?[0-9A-Za-z]{4}\s*$`, lời báo `Looks like FRG-XXXX-XXXX / Dạng FRG-XXXX-XXXX`.

**Từ build 67 (Minh duyệt "Sửa form, đẩy 67", 08/11 tối):** câu 1 nhận cả mã ca một.
```
Completion code from the last card (FRG-XXXX-XXXX), or the shift-one code (FS1-XXXX-XXXX) if you stopped after shift one. No code? Leave this blank and answer the next question. / Mã hoàn thành ở thẻ cuối (FRG-XXXX-XXXX), hoặc mã ca một (FS1-XXXX-XXXX) nếu bạn dừng sau ca một. Không có mã thì để trống và trả lời câu tiếp theo.
```
Regex `^\s*([Ff][Rr][Gg]|[Ff][Ss5][1IiLl])-?[0-9A-Za-z]{4}-?[0-9A-Za-z]{4}\s*$`, lời báo `Looks like FRG-XXXX-XXXX or FS1-XXXX-XXXX / Dạng FRG-XXXX-XXXX hoặc FS1-XXXX-XXXX`.

**2. Short answer**
```
Only if you have no code: the first duty of shift one asks you to reconcile which container against the manifest? And which shift did you stop in? / Chỉ khi không có mã: lệnh đầu ca một bảo bạn đối chiếu mã hàng nào với bản kê khai? Bạn dừng ở ca mấy?
```
(Đáp án BIO-6. Không có mã mà trả lời đúng thì góp ý vẫn được đọc, nhưng không tính vào 50.)

**3. Checkboxes**
```
What made the shift's time move on? (tick all that apply) / Việc nào làm thời gian của ca trôi đi? (chọn nhiều)
```
Lựa chọn:
- `Walking around / Đi lại`
- `Reading evidence I already had / Đọc chứng cứ đã có`
- `Arranging the case board / Xếp bảng chứng cứ`
- `Actions marked COMMIT / Việc ghi XÁC NHẬN`
- `Talking to people / Nói chuyện`
- `Not sure / Không chắc`

**4. Paragraph**
```
Shift one: what conclusion did you file? Say it in your own words. Which two pieces of evidence made you choose it? (Or write "I guessed".) / Ca một, bạn nộp kết luận gì? Viết bằng lời của bạn. Hai chứng cứ nào khiến bạn chọn nó? (Hoặc ghi "tôi đoán".)
```

**5. Multiple choice**
```
Did you ever pin things on the board at random until the game let you file? / Có lúc nào bạn thử ghép bừa trên bảng cho tới khi game cho nộp không?
```
Lựa chọn: `No / Không` · `Once / Một lần` · `Several times / Nhiều lần`

**6. Multiple choice grid**
```
The first time you saw each of these, did you recognise what it was? / Lần đầu nhìn thấy, bạn có nhận ra từng thứ này không?
```
Hàng: `The cargo terminal / Máy trạm hàng hóa` · `Mara` · `Seal C-17 / Con dấu C-17` · `The CCTV monitor / Trạm giám sát`
Cột: `Yes / Có` · `No / Không` · `Don't remember / Không nhớ`

**7. Paragraph**
```
Did you notice the ship's alert level change during a shift? When? / Bạn có để ý mức báo động trên tàu thay đổi trong ca không? Lúc nào?
```

**8. Paragraph**
```
Which sound told you time had passed, and which told you you had found new evidence? (Played with the sound off? Just write "muted".) / Âm nào báo thời gian trôi, âm nào báo có chứng cứ mới? (Chơi tắt tiếng thì ghi "tắt tiếng".)
```

**9. Linear scale, 1 to 5** (nhãn 1 = `None / Không có`, 5 = `Very strong / Rất mạnh`)
```
How much pressure did you feel when you had to commit to an action? / Áp lực khi phải xác nhận một việc?
```

**10. Paragraph**
```
Did ordinary walking ever feel timed or punished? Yes or no, and why. / Đi lại bình thường có tạo cảm giác bị tính giờ hay bị phạt không? Có hay không, và vì sao.
```

**11. Paragraph**
```
Before the breach, what did Command seem to already know, or to be protecting? / Trước vụ vỡ, Command có vẻ đã biết hay đang che chắn điều gì?
```

**12. Paragraph**
```
Where were you confused or stuck? / Bạn bị rối hay kẹt ở đâu?
```

**13a. Linear scale, 1 to 5** (1 = `Not at all / Không`, 5 = `Very much / Rất muốn`)
```
Would you want to play more shifts? / Bạn muốn chơi thêm ca không?
```

**13b. Multiple choice**
```
For a full version with five shifts, how much would you be willing to pay? / Với bản đủ 5 ca, bạn sẵn sàng trả bao nhiêu?
```
Lựa chọn: `0` · `Under 5 USD / Dưới 5 USD` · `5-10 USD` · `Over 10 USD / Trên 10 USD`

> NHÁP thay 13b (Asus 14/12 00:55; CHƯA sửa trên form thật, chờ Minh; chưa qua người soát). Lý do: câu đang dùng hỏi về "bản 5 ca" trong khi bản bán có 3 ca, và lựa chọn "Under 5 USD" gộp cả 1 USD lẫn 4,99 USD, nên cổng 26/12 "ít nhất 1 người chọn giá từ 3,99 USD" không đo được bằng câu này.
> ```
> The full game has three shifts (about 40 minutes, my estimate). What is the most you would pay for it? / Bản đủ có 3 ca (khoảng 40 phút, ước lượng). Bạn sẵn sàng trả nhiều nhất bao nhiêu?
> ```
> Lựa chọn: `0` · `About 2 USD / Khoảng 2 USD` · `About 4 USD / Khoảng 4 USD` · `About 6 USD / Khoảng 6 USD` · `More / Hơn nữa`

**14. Paragraph**
```
If you could change one thing about the game, what would it be? Bug reports go here too. / Nếu được đổi một điều, bạn đổi gì? Báo lỗi (nếu có) ghi ở đây.
```

**15a. Short answer**
```
Optional: your email, only if you want a reply or to be thanked by name. / Không bắt buộc: email, chỉ khi bạn muốn được trả lời hay được ghi tên cảm ơn.
```

**15b. Multiple choice**
```
May I quote you, anonymously? / Mình có được trích lời bạn (ẩn danh) không?
```
Lựa chọn: `Yes / Có` · `No / Không`

## Trước khi publish

1. Bấm **Publish**, rồi copy link: Copy responder link, hoặc Send, biểu tượng link, Shorten URL. Đó là `[FORM LINK]`.
2. Tùy chọn: mở link ở cửa sổ ẩn danh và nộp thử một lượt bằng mã `FRG-DW8X-DE0F` (mã của lần chạy kiểm ngày 01/11). Bản nộp này cho thấy form đã nhận câu trả lời. Không cần xóa nó, vì Claude bỏ mã này khi đếm.

## Cập nhật 08/11 khoảng 12:55: thêm câu 1b và 1c (Minh duyệt "Đồng ý cả 3")
- **Câu 1b**, nằm ngay sau câu mã: "Do you know the person who made this game?" (No / friend or family / know online).
- **Câu 1c**: "Where did you find the game?" (Reddit, itch.io, X, Discord, Facebook, bạn gửi, Other).
- Form công khai giờ có 19 mục.
- **Cột trong bảng trả lời:** Sheets nối câu mới vào cuối bảng, nên mã vẫn ở **cột B**, câu 1b ở **cột V**, câu 1c ở **cột W**.
- **Lượt nộp thử** 08/11 12:55:41: `FRG-DW8X-DE0F`, 1b "Yes - friend or family", 1c "A friend sent it". Không xóa; lúc đếm thì bỏ mã này.
- **Đếm người lạ** (cổng 30/11, cần ít nhất 15): đọc bảng qua Drive (id `18iOO2qAYH1niNqT5bXr9XBFgXVCxMTJg4kdSuJllO0c`), lấy mã ở cột B. Một mã được tính khi:
  - qua `check_completion_code.py` với `kind: full_run` (mã FRG). Từ build 67, mã ca một `FS1-XXXX-XXXX` cũng qua công cụ nhưng là `kind: shift_one`, và dòng SUMMARY đếm riêng (`shift_one=`); **không tính vào cổng**;
  - không trùng;
  - khác `FRG-DW8X-DE0F`;
  - cột V bắt đầu bằng "No".

## Cập nhật 11/11 21:05–21:12: câu nhận tin game mới (Minh duyệt qua HP)
- Phần 3 đổi tên thành "Last questions / Câu cuối". Câu rẽ nhánh "No" giờ ghi "No, go to the last questions / Không, sang các câu cuối"; vẫn trỏ về phần 3.
- Câu email (cột **T**) giờ ghi: "Optional: your email, only if you want a reply, a thank-you by name, or news of the next game. / …".
- Câu mới ngay sau câu email (cột **Z**), loại checkbox, không bắt buộc: "Email me when GSMstudio's next game is out / Gửi email cho tôi khi GSMstudio ra game mới", với lựa chọn "Yes, email me / Có, gửi cho tôi". Mô tả của câu nói rõ: một email ngắn mỗi khi có game mới; trả lời "stop" để thôi nhận; không chia sẻ hay bán.
- Lời mở form nói: form không tự thu email hay tên; ô email ở cuối là tùy chọn; chỉ người làm game xem email, AI không xem.
- Cột A–Y giữ nguyên thứ tự. Bộ kiểm mã chạy trên A–B cho cùng SUMMARY như trước khi sửa (valid=1, chính là mã thử `FRG-DW8X-DE0F`).

**Email là dữ liệu loại C (AGENTS.md mục 4).**
- Cột T (email) chỉ nằm trong Google Sheet của Minh: không chép vào repo, OneDrive, file ghi chép hay log, và không đưa cho model nào.
- Không phiên AI nào được mở tab Responses của form hay đọc bản xuất đầy đủ của Sheet.
- Khi đếm cổng, chỉ đọc cột A–B (mã), V (quen người làm game) và Y, Z khi cần; ghi kết quả bằng SỐ LƯỢNG.
- Gửi tin game mới: Minh tự gửi từ hộp thư của mình. Theo Spam Act 2003 (Úc), mỗi email phải ghi rõ người gửi và có cách thôi nhận.
