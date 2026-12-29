# Hồ sơ Issue #4 – Khánh Vân (`@khvanng206`)

- **Repository:** `leluong1611/nhom9-csdl-retail-core`
- **Nhánh làm việc:** `feature/van` · **PR:** [#9](https://github.com/leluong1611/nhom9-csdl-retail-core/pull/9) · **Issue:** [#4](https://github.com/leluong1611/nhom9-csdl-retail-core/issues/4)
- **Người review dự kiến:** Hương (`@maihuong2056`) theo [`PHAN-CONG.md`](../../../PHAN-CONG.md)
- **Phạm vi vấn đáp:** `Q01`, `Q06`, `Q07`, `Q16` và tự chứng minh 3NF bảng `HANG_HOA`
- **Phạm vi tệp:** `docs/team/van/` và `database/sqlserver/tests/van/` (không sửa SQL gốc, DB demo hay tệp của thành viên khác)

> **Lưu ý nguồn gốc:** Bộ `01`–`05`, script `01`–`04` và `evidence/01`–`04.txt` được bàn giao từ bản tổng hợp `multi-branch-retail-management` (ghi nhận tại [`docs/nguon/Van.tsv`](../../nguon/Van.tsv)). Các tệp `06`–`08`, script `05_q01_q06_q07_q16_edge_cases.sql` và `evidence/05`–`07.txt` được bổ sung trực tiếp trên nhánh `feature/van` sau khi đồng bộ với `origin/main` (`1d93efd`).

## Danh mục tài liệu & script

| Tệp | Nội dung | Trạng thái |
|---|---|---|
| [01-schema-audit-report.md](01-schema-audit-report.md) | Kiểm tra độc lập 5 nguồn (Live SQL, migration, EF Core, CSV/MD, ERD) — 13 phát hiện `F-01`..`F-13` (từ bản bàn giao) | PASS (lịch sử bàn giao) |
| [02-normalization-review-and-guide.md](02-normalization-review-and-guide.md) | Rà soát chuẩn hóa, rủi ro dư thừa `HANG_HOA`/`TON_KHO`/`CHI_TIET_HOA_DON` & quy trình tự chứng minh 3NF | PARTIAL (chờ bài tự làm SV) |
| [03-erd-audit-and-conceptual-guide.md](03-erd-audit-and-conceptual-guide.md) | Đánh giá ERD kỹ thuật 021, phân tích lực lượng & hướng dẫn tự vẽ ERD khái niệm ≥ 10 thực thể | PARTIAL (chờ SV tự vẽ `.drawio`) |
| [04-test-report.md](04-test-report.md) | Báo cáo kiểm thử SQL `01`–`04` trên DB cô lập `RetailCore021_VanTest` (SQL Server 2019 Express `15.0.2000.5`) | PASS |
| [05-interview-qa-and-sql-guide.md](05-interview-qa-and-sql-guide.md) | 20 câu hỏi vấn đáp mở rộng về kiểm định độc lập, giải thích script `01`–`04` và phản biện | PASS |
| [06-sql-q01-q06-q07-q16-guide.md](06-sql-q01-q06-q07-q16-guide.md) | Giải thích mục tiêu, bảng/view, điều kiện, kết quả thực tế và các ca biên của **Q01, Q06, Q07, Q16** | PASS |
| [07-hang-hoa-3nf-worksheet.md](07-hang-hoa-3nf-worksheet.md) | Phiếu hướng dẫn & bài tập trống để Vân **tự chứng minh 3NF bảng `HANG_HOA`** (không làm thay) | PARTIAL (chờ Vân tự điền) |
| [08-core021-erd-catalog-reconciliation.md](08-core021-erd-catalog-reconciliation.md) | Đối chiếu 3 lớp: `001_foundation.sql` (`main`) · ERD 021 · Catalog đầy đủ Core 021 | PASS |
| [`05_q01_q06_q07_q16_edge_cases.sql`](../../../database/sqlserver/tests/van/05_q01_q06_q07_q16_edge_cases.sql) | 15 ca kiểm thử trường hợp biên cho `Q01`, `Q06`, `Q07`, `Q16` + `POST_CHECK_CLEAN` | PASS 15/15 |
| [`evidence/05_q01_q06_q07_q16_edge_cases.txt`](evidence/05_q01_q06_q07_q16_edge_cases.txt) | Đầu ra thực tế chạy script `05` trên `.\SQLEXPRESS01 / RetailCore021_VanTest` | PASS |
| [`evidence/06_queries_live_check.txt`](evidence/06_queries_live_check.txt) | Đầu ra thực tế chạy `Q01`, `Q06`, `Q07`, `Q16` trên `.\SQLEXPRESS01 / RetailCore021_VanTest` | PASS |
| [`evidence/07_erd_vs_catalog_diff.txt`](evidence/07_erd_vs_catalog_diff.txt) | Minh chứng SQL chênh lệch ERD (23 bảng) vs Catalog (24 bảng), metadata `HANG_HOA`, thống kê `Q06` | PASS |
| `evidence/01..04*.txt` & `tests/van/01..04*.sql` | Bộ 4 script & đầu ra kiểm định bàn giao (`01_schema_metadata_audit`..`04_edge_case_harness`) | PASS |

## Phần còn thiếu (cần sinh viên / nhóm xử lý)

- Bài **tự chứng minh 3NF `HANG_HOA`** do Vân tự điền vào [07-hang-hoa-3nf-worksheet.md](07-hang-hoa-3nf-worksheet.md) (hoặc bản sao riêng).
- **ERD khái niệm độc lập** (≥ 10 thực thể, tệp gốc `.drawio`) do Vân tự vẽ theo [03-erd-audit-and-conceptual-guide.md](03-erd-audit-and-conceptual-guide.md).
- Xác nhận chéo của **Hương (`@maihuong2056`)** trên PR #9 và Issue #4.
- Chạy lại trên **SQL Server 2022 Developer** nếu cần xác nhận đúng phiên bản báo cáo (máy cục bộ chỉ có SQL Server 2019 Express `15.0.2000.5`).
- Migration `014`–`021` (gồm `021_loyalty_normalization.sql`) hiện nằm trên nhánh `origin/feature/luong` (PR #1 chưa merge vào `main`).
