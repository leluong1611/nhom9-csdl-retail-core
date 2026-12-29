# Hồ sơ kỹ thuật & ôn tập vấn đáp · Hương (`@maihuong2056`)

Phạm vi theo `PHAN-CONG.md`: **Procedure, Trigger, giao dịch và phục hồi** · Câu vấn đáp: **Q11, Q12, Q13, Q14** · Bảng tự chứng minh 3NF: **`TON_KHO`** · Người review: **Mạnh (`@manhmin12`)**.

## Cấu trúc thư mục

| Tệp | Nội dung |
|---|---|
| `01-procedure-trigger-acid-backup-review.md` | Rà soát thực tế Stored Procedure (`003`–`006`), Trigger (`007`), giao dịch/ACID/rollback, tranh chấp đồng thời và `backup.ps1` / `restore.ps1`. |
| `02-q11-q14-and-defense-qa.md` | Giải thích Q11, Q12, Q13, Q14 (mục tiêu, bảng, điều kiện, kết quả, ca biên) và câu hỏi vấn đáp gợi ý. |
| `03-ton-kho-3nf-worksheet.md` | Hướng dẫn tự chứng minh 3NF bảng `TON_KHO` (FD, bao đóng, khóa ứng viên, 1NF/2NF/3NF/BCNF, phần tự điền). |
| `evidence/test_run_log.txt` | Nhật ký chạy thật `database/sqlserver/tests/huong/test_q11_q14_and_procedures.sql` trên DB cô lập `K75_Huong_Test_Isolated` (SQL Server `17.0.1000.7`). |
| `evidence/backup_restore_drill_log.txt` | Nhật ký chạy thật `BACKUP` (`CHECKSUM`) → `RESTORE VERIFYONLY` → xóa dòng giả lập → `RESTORE` sang DB mới → `DBCC CHECKDB` → dọn DB tạm. |

## Tóm tắt trạng thái kiểm tra

| Hạng mục | Trạng thái | Ghi chú |
|---|---|---|
| Đồng bộ `main` vào `feature/huong` | PASS | Merge commit `cff63e7475ba9280a9c6d80ddf86755c57038433` (không force push). |
| `Q11`–`Q14` + ca biên (SQL Server) | PASS | Chạy trên DB cô lập `K75_Huong_Test_Isolated`, `MismatchCount = 0` khi đối soát `TON_KHO` vs `BIEN_DONG_KHO`. |
| Bổ sung nhật ký `Q12.txt`, `Q13.txt`, `Q14.txt` | PASS | Đã thay 3 tệp 0 byte bằng output thật từ DB cô lập (ghi rõ nhãn fixture giả lập, không phải DB demo). |
| Procedure / Trigger / Rollback (`003`–`007`) | PASS | Xác nhận 51001, 51002, 51005, 51006, 547 (`CK_PX_LYDO`, `CK_TT_PHUONGTHUC`), 51301, và `trg_HangHoa_Audit`. |
| SQL Server backup / verify / restore / `DBCC CHECKDB` | PASS | Chạy trên DB cô lập và xóa cả 2 DB tạm + tệp `.bak` sau khi kiểm tra (`Remaining: 0`). |
| Race condition 2 phiên (`012_concurrency_*`, `outbound.txt`) | Không chạy lại | Đã có minh chứng đạt trước đó (`lastA/B`, `lastVerify`, `raceA/B`, `outbound.txt`). |
| PostgreSQL `backup.ps1` / `restore.ps1` | NOT RUN | Đã rà soát mã nguồn; không chạy lại trên cụm PG 19 (không có Docker và không có fixture cụm PG `55440`/`55441`). |
| Docker / web compose | NOT RUN | Môi trường cục bộ không cài `docker`. |
| `git` cục bộ | NOT RUN | Môi trường cục bộ không cài `git`; commit/push qua GitHub Git Data API. |
| Chứng minh 3NF `TON_KHO` | Đang chuẩn bị | Đã tạo phiếu hướng dẫn `03-ton-kho-3nf-worksheet.md` để Hương tự hoàn thiện và bảo vệ. |
