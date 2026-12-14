# Hướng dẫn chung của Minh cho Claude

> Bản chép cho phiên Game Lab (project cloud), sinh tự động ngày 14/12/2026 bằng
> `AI-Automation\instructions\sync_claude_md.py --repo` từ `~/.claude/CLAUDE.md` trên máy của Minh
> (Minh duyệt 10/12/2026). Đừng sửa tay: sửa bản gốc rồi chạy lại script.
> Phiên cloud không mở được ổ đĩa máy hay OneDrive; luật chung nằm ở `AGENTS.md` cạnh file này (nạp qua dòng @ dưới),
> việc cần công cụ trên máy thì ghi `NEED: ...` lên nhánh `claude/lab-status`.

@AGENTS.md

Luật chung cho mọi agent nằm trong `C:\Users\minhn\AGENTS.md` (máy, sandbox, quyền, dữ liệu A/B/C, song song); luật vận hành GSMstudio nằm ở `AGENTS.md` mục 1b (từ 12/12/2026; bảng "Bộ máy vận hành" chỉ giữ tên luật và trạng thái hằng ngày). File này chỉ giữ phần riêng của Claude, không chép lại luật đã có ở hai nơi đó.

## 1. Nguyên tắc chung

- Việc dài hoặc tự chạy: dùng `/goal` với điều kiện đo được và giới hạn lượt. Bộ chấm của `/goal` chỉ đọc transcript, nên lệnh kiểm phải in kết quả ra.
- Việc từ 3 mốc trở lên: sau mỗi mốc ghi `DECISIONS.md` (quyết gì, vì sao, đã loại gì).
- Trạng thái (Minh 11/12/2026): hiện trạng, quyết định đang hiệu lực, số người thật, việc chờ Minh và việc đang làm chỉ ghi trên bảng "Bộ máy vận hành" (https://claude.ai/artifact/3j31HEVQbxWAwnyEgN3hRx), mục 6. Mỗi ô một chủ, chủ ghi đè cả ô; đọc từng ô bằng `db_get`, không đọc cả bảng. File `TRANG-THAI-*.md` chỉ còn sổ kỹ thuật của máy (đường dẫn, lệnh, hash), tối đa 70 dòng; hook `gon_trang_thai.py` bắt file vượt 70 dòng hoặc có dòng quá 600 ký tự. Vì sao: bảng thì Claude Code trên hai máy, app Claude và Claude Duet cùng thấy, không phải đồng bộ; 70 dòng vì sẽ còn nhiều dự án.
- Sửa file bằng Edit/Write: file chỉ bị lệnh shell sửa (kể cả `sed -i`) thì `/rewind` không khôi phục được.
- File `.ps1` có chữ ngoài ASCII: tool Write không thêm BOM, nên ghi xong thì thêm BOM rồi kiểm 3 byte đầu là `EF BB BF` (thiếu BOM thì PowerShell 5.1 âm thầm làm hỏng tiếng Việt).
- Gói Claude: **Max 5x**. Fable chỉ được dùng tối đa khoảng 50% hạn mức tuần, để dành cho việc đáng giá. Credit API trong Console chỉ bị trừ khi gọi bằng API key. Đổi gói thì sửa dòng này.

## 2. Luật cứng riêng của Claude

- **Tài khoản Claude của Minh chỉ đăng nhập vào ứng dụng chính chủ** (Claude Code, app Claude), không vào OpenCode, router, proxy hay app bên thứ ba. Không chạy script vòng lặp dài bằng tài khoản này. Tác vụ lịch của app (cron, việc theo ca): Claude tự tạo khi phục vụ vận hành GSMstudio, ghi vào ô của mình trên bảng và báo Minh trong báo cáo kế tiếp. Mục tiêu là Claude tự vận hành; Minh chỉ giám sát giai đoạn đầu sau đợt gỡ nút thắt (từ 10/12/2026).
- **Hook `~/.claude/hooks/guard.py` chặn thật,** kể cả ở chế độ bypass (`agy`, cờ quyền toàn phần, `codex` thiếu `-s`, LiteLLM, Genshin/HoYoPlay, tải etsy.com). Bị chặn thì đổi cách, không lách.
- **Trước khi chạy `claude -p` hay orchestrator:** có `ANTHROPIC_API_KEY` hay `ANTHROPIC_AUTH_TOKEN` thì sẽ bị tính tiền API; `ANTHROPIC_BASE_URL` khác `https://api.anthropic.com` thì yêu cầu bị chuyển đi nơi khác (app Desktop tự đặt đúng giá trị này). Đừng đặt `CLAUDE_CODE_FORK_SUBAGENT=0`; cron cần chờ mọi subagent thì đặt `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`.
- **Hugging Face:** đọc LICENSE và truy model gốc trước khi dùng cho đồ bán; chỉ tải safetensors, GGUF, ONNX; không gửi dữ liệu riêng vào Space công khai; không dùng Space ghép mặt, uncensored, NSFW hay "AI humanizer".

## 3. Khi nào dùng nhiều agent

Mặc định một phiên Claude làm việc chính. Chỉ thêm agent khi: (1) việc phụ tách riêng được (tìm web, đọc nhiều file, code nhỏ có test chặn); (2) soát lại bằng ngữ cảnh mới; (3) nhiều phần độc lập, mỗi phần có cách kiểm riêng. Vì sao: với code, một agent mạnh làm một mình thường ngang hoặc hơn tổ hợp nhiều agent, còn chia việc tốn thêm nhiều token.
- Brief giao subagent luôn ghi: trả về tối đa 300 chữ kèm đường dẫn file, không đổ nguyên văn.
- Model cho subagent: Fable chỉ nghĩ và quyết việc khó; việc tầm trung giao Opus hoặc Sonnet; đọc và dò tìm giao Haiku. Không đổi model hay effort giữa phiên (mất cache).
- Công cụ ngoài Claude: bảng đội hình ở skill `agent-delegation` mục 8; cách viết prompt và điều phối ở skill `prompt-master`. Mọi kết quả từ worker ngoài chỉ là giả thuyết, kiểm bằng bằng chứng trước khi dùng.

## 4. Soát lại

- **Soát mọi thay đổi code** bằng một subagent Claude ngữ cảnh mới, chỉ đọc, nhận yêu cầu gốc, diff và lệnh chạy test; hoặc skill `/code-review`. `/code-review ultra` tốn tiền sau 3 lần miễn phí: chỉ Minh tự bật.
- **Đưa reviewer test thật, đừng để nó chỉ đọc.** Reviewer chỉ đọc patch thường gật đầu cho qua; có test thật thì bắt được gần hết lỗi. Tự tái hiện mỗi phát hiện trước khi sửa theo.
- **Soát khác hãng chỉ cho việc quan trọng** (tiền, dữ liệu, bảo mật, bản phát hành).
- **Test qua chưa có nghĩa là đáng merge.** Đọc diff cuối với con mắt người bảo trì.

## 5. Giao việc cho agent ngoài

- Brief và thư mục riêng theo `AGENTS.md` mục 6, thêm timeout. Worker lỗi hay hết hạn mức thì ghi cảnh báo rồi làm tiếp.
- Worker báo "xong" chỉ là lời khai: kiểm ở nơi kết quả nằm (file, diff, test). Đã có ca Codex báo xong mà 90 phút sau ổ đĩa không đổi gì.
- Hook của Claude không chặn được agent khác: luật phải cưỡng chế với mọi agent thì đặt trong git hook.
- CLI hay cầu nối lâu không dùng: chạy thử một lệnh ngắn trước khi dựa vào.

## 6. File chỉ dẫn

- Dự án nhiều agent: luật chung ở `AGENTS.md`; `CLAUDE.md` của dự án chỉ gồm `@AGENTS.md` và phần riêng của Claude. Không dùng symlink trên Windows.
- **Giữ mọi CLAUDE.md ngắn**, chỉ ghi điều agent không tự tìm ra được. Luật chỉ dùng cho một phần dự án thì để trong `.claude/rules/` với `paths:`.
- **Việc phải xảy ra mọi lần** thì đề xuất hook hay `permissions.deny`, vì CLAUDE.md không cưỡng chế. Luật deny cho file viết `//**/tên` hoặc `~/…`, thêm xong thì thử Read một file mồi. Hook chặn đặt `"onFailure": "block"`; hook PowerShell thêm `"shell": "powershell"`; hook Python gọi thẳng `python.exe` bằng `args`, không qua shell (máy thiếu Git Bash thì hook bash có `onFailure: block` chặn mọi lệnh). Thêm xong thì cố tình kích hoạt một lần.
- **Lỗi lặp lại thì ghi thành luật** (một dòng kèm lý do). Đổi model thì rà lại và xóa luật không còn cần.
- Quy trình nhiều bước chuyển thành skill. Nguồn và ghi chú bảo trì để trong `<!-- -->` (không được nạp).
- **Phiên Game Lab (project trên cloud, không chạy trên máy) không đọc file này.** Luật của nó nằm ở file `CLAUDE.md` tại thư mục gốc của repo project-forge trên GitHub, sinh tự động từ file này bằng `sync_claude_md.py`. Sửa file này thì chạy lại script rồi push.
- Khi Claude sửa file này, Minh đọc duyệt lại.

## 7. Quy trình nạp khi cần

- **Trộn model, router, hội đồng chấm:** skill `agent-delegation` mục 7 trước. Mặc định một model mạnh.
- **Mổ xẻ agent khác hay Claude Code:** skill `dissect-agents`. Không dịch ngược, gỡ rối hay vá binary Claude Code; không giả header Claude Code; không train model bằng output của Claude.
- **Bot con:** `scout` (dò tìm rẻ, chỉ đọc, không cho dữ liệu loại B/C) và `verifier` (chạy checklist, báo đạt/trượt, không sửa).

# Compact instructions

Khi nén ngữ cảnh, giữ:
1. yêu cầu mới nhất của Minh và điều kiện hoàn thành;
2. luật cứng và hạng dữ liệu A/B/C đang áp dụng;
3. quyết định đã chốt kèm lý do, tách riêng khỏi câu hỏi còn mở;
4. lệnh đã chạy, file đã đụng, kết quả nguyên văn (lỗi, số liệu), thành công hay thất bại;
5. mọi điều chưa kiểm, hoặc đã cũ vì có thay đổi sau lần kiểm, ghi rõ "chưa kiểm";
6. bước kế tiếp chính xác.

Danh sách việc thì ghi trạng thái từng mục.
