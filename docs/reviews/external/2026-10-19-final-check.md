# Final check before the friends' playtest (2026-10-19, build 59)

Non-Anthropic readers on the exported scripts, through OpenCode's free models
(`run --standalone --agent plan`, briefs in 2026-10-19-final-check/). Every
flag was read against the English and the overlay before anything changed;
the counts below are what each model actually contributed, the rule in
~/.claude/CLAUDE.md (NVIDIA, "Mo' Models, Mo' Problems").

| Reader | Model | Flags | Accepted | Real meaning faults among them |
|---|---|---|---|---|
| Vietnamese reader who knows no English, replica 1 | deepseek-v4.1-flash | 11 | 7 | 1 (return_tap: "mà vòng này không có rút ra" read as "does not pull out") |
| Vietnamese reader, replica 2 (same model, same brief) | deepseek-v4.1-flash | 12 | 5 new + 5 overlapping replica 1 | 1 (time_rule shifts 2-3: "chỉ XÁC NHẬN mới tốn 7 lượt" read as each commit costing all seven) |
| Vietnamese reader | glm-5.3-flash | 0 | - | ran one grep, found nothing, stopped |
| Mainland Chinese copy editor | deepseek-v4.1-flash | 12 | 6 | 1 (question_holm: "有的是一个计数" is the idiom "has plenty of") |
| Japanese copy editor | deepseek-v4.1-flash | 12 | 2 | 0 |

Rejected, with the reason: lines that mirror the English's own telegraphic
style (trace_return_line in vi and zh; the receipt's "cryo numbers" then
"berths"); a claim that linger_mara's simile was inverted in Chinese (it is
not); the script exporter's own headings; Japanese "、と。" (a legitimate
quotative ending); suggestions that changed nouns the fairness table pins.

Applied (all gated by check_translations 0 hard misses, the suite, the
re-cut CJK faces and a fresh export of each script):

- vi: briefing "Từ hai mươi ba giờ đêm nay"; rule card "Đi lại, đọc và mở
  bảng chứng cứ" (and the catalogue's matching span); the Mara label "đưa
  BIO-6 ra bằng con dấu"; return_tap rewritten; the true shift-two label
  "việc nó thất bại về năng suất chính là thiết kế đang đạt đủ…"; "Trên thẻ
  các hạng phê duyệt" (manifest card and log line); shifts 2-3 rule "trừ
  vào {actions} lượt"; index_fail "Tỉ lệ sống của hạt giống cây cạnh
  tranh"; log_transfer_rack and clearance_pair lightly; crosscheck "0,4
  phần triệu … 0,2 phần triệu"; holm_trail "đã được nộp".
- zh_CN: recover_audit "你货单上留空的操作员一栏"; command_access "缓存补上了";
  read_cell_names reordered; question_holm "得到的是一个计数"; ask_holm_trail
  active voice; accept_command "供指挥部阅读".
- ja: expendable_subjects "二つの計画があり"; trace_return_line "二次林の下流".

Also this session: the live itch build 58 run in Chrome as the owner -
language picker, pause-menu LANGUAGE switch to Tiếng Việt (the menu
re-rendered at once), and the choice survived a page reload (IndexedDB);
the Windows exe launched and stayed up 14 s with an empty --log-file.
