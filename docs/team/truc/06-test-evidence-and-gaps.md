# Minh chứng kiểm thử & Danh sách tồn tại · Trúc (`TV2`)

> **Nguyên tắc:** Ghi trung thực `PASS` / `FAIL` / `NOT RUN`. Không chạy lại bài đã `PASS` có minh chứng hợp lệ; không bịa log hay sửa dữ liệu demo.

## 1. Bảng tổng hợp kết quả kiểm tra thực tế

| Hạng mục | Phạm vi / Nguồn | Trạng thái | Ghi chú trung thực |
|---|---|---|---|
| **Khớp hash gói bàn giao `Truc.tsv`** | 38 tệp gốc + bảng kê `docs/nguon/Truc.tsv` | **PASS** | 38/38 Git blob khớp commit `b6672c5`. *(SHA-256 trên ổ đĩa Windows lệch 31 file text chỉ do `core.autocrlf=true` đổi LF → CRLF khi checkout.)* |
| **Gỡ tệp thừa `Prompt-Truc.txt`** | Commit `41480cf` | **PASS** | Đã xóa khỏi nhánh `feature/truc`. |
| **Không xung đột đường dẫn nhánh** | `feature/truc` vs `main`, `van`, `huong`, `manh`, `luong` | **PASS** | 0 đường dẫn trùng lặp. |
| **Kiểm tra secret cơ bản** | `docs/team/truc/` và `database/sqlserver/tests/truc/` | **PASS** | Không chứa mật khẩu, connection string thật, token hay key cá nhân. |
| **Đối chiếu Schema 021** | `origin/feature/van` (`08-core021-erd-catalog-reconciliation.md` & `07_erd_vs_catalog_diff.txt`) | **PASS (tái sử dụng minh chứng của Vân)** | Catalog 021: **24 bảng, 146 cột, 23 PK, 39 FK, 10 UQ, 4 UX, 37 CHECK, 22 DEFAULT, 2 Trigger**. ERD kỹ thuật 021: **23 bảng, 144 thuộc tính, 22 PK, 39 FK**. *(Chênh lệch `WebComposeMigration`: 2 cột, 1 PK; `021` bỏ `LICH_SU_DIEM.LoaiBienDong` & `CK_LSD_LOAI`.)* |
| **Rà soát liên kết `docs/` gốc** | `docs/requirements/`, `docs/report/` | **WARN (tồn tại đã ghi nhận)** | Một số file gốc trỏ tới `08-use-case-list.md`, `09-use-case-specifications.md`, `20-core-use-case-specifications.md`, `k75/README.md`, `Retail_Core_ERD_DBeaver.webp`, `Retail-Core-DT02.pdf`, `src/Retail.Web/...` hiện chưa có trên nhánh `feature/truc`. |
| **Test PostgreSQL 17 bảo mật** | `database/checks/security_permissions_validation.py` | **NOT RUN** | Thuộc hồ sơ nền PostgreSQL 17 cũ; môi trường hiện tại không chạy cụm PG17 cô lập. |
| **Test SQL Server 3 role & `GRANT`/`REVOKE`** | `database/sqlserver/tests/truc/test_security_roles_grant_revoke.sql` | **NOT RUN** | Đã soạn đầy đủ và kiểm tra cú pháp tĩnh (sửa `RAISEERROR` → `RAISERROR`), nhưng không kết nối được instance SQL Server (`localhost` / `.\SQLEXPRESS01` đều timeout). |
| **Log cũ SQL Server `security.txt`** | `docs/report/k75/evidence/security.txt` (9 dòng) | **PASS (chỉ phạm vi hẹp)** | Xác nhận `229` trên `TON_KHO` (`db_app`, `db_readonly`) và `vw_TonKho` (`db_readonly`), nhưng **không** chứng minh chu trình `GRANT`/`REVOKE`, `TP-09`, `TP-10` hay `vw_DoanhThuNgay`. |
| **Truy vấn `Q05`** | `docs/report/k75/evidence/Q05.txt` (14.997 byte) | **PASS (tái sử dụng)** | Có 500 dòng kết quả khách hàng có điểm > 0. |
| **Truy vấn `Q03`, `Q09`, `Q19`** | `docs/report/k75/evidence/{Q03,Q09,Q19}.txt` (0 byte) | **NOT RUN / THIẾU LOG XÁC NHẬN** | Tệp 0 byte chưa phân biệt được giữa tập kết quả rỗng (0 dòng) và chưa xuất log. |
| **Kiểm thử quyền ứng dụng web (`TP-01`..`TP-08`)** | Ứng dụng ASP.NET Core MVC (`feature/luong`) | **NOT RUN** | Chưa chạy trên nhánh `feature/truc` (không có mã nguồn web trên nhánh này). |

## 2. Cách tự chạy lại trên SQL Server cô lập (khi bạn có máy mở SQL Server)

1. Tạo một DB test cô lập (ví dụ `RetailCore_TrucTest_021`, **không** dùng DB demo), chạy migration `001`..`010` (và `013` nếu muốn kiểm tra `sp_TimTaiKhoanDangNhap`).
2. Chạy script kiểm thử bảo mật:
   ```powershell
   sqlcmd -S <SERVER> -d RetailCore_TrucTest_021 -E -i database\sqlserver\tests\truc\test_security_roles_grant_revoke.sql -o docs\team\truc\evidence\security_grant_revoke_run.txt
   ```
3. Chạy lại `Q03`, `Q05`, `Q09`, `Q19` (từ `main`) có in rõ số dòng / banner ngày chạy; riêng `Q19` nên thử thêm ca tiêm lệch điểm trong transaction rồi `ROLLBACK`.
4. Xóa DB test cô lập sau khi lấy log.

## 3. Danh sách tồn tại cần Trúc tự hoàn tất

1. **Chạy thực tế & lưu log** cho `test_security_roles_grant_revoke.sql` (`GRANT` → OK → `REVOKE` → `229`, `TP-09`, `TP-10`) và 4 truy vấn `Q03`, `Q05`, `Q09`, `Q19` (giải thích rõ `Q03.txt`, `Q09.txt`, `Q19.txt` 0 byte).
2. **Tự hoàn thiện phần cá nhân trong `03-khach-hang-3nf-worksheet.md`** (điền phản ví dụ, bao đóng, bảng xác nhận và ký tự xác nhận).
3. **Bổ sung bằng chứng thực tế 1 ca được phép + 1 ca bị từ chối** vào `01-usecase-permission-review.md` (từ log chạy thật ở mục 1 hoặc ảnh chụp web khi test cùng Lượng).
4. **Đồng bộ `CORE-16`** (`0/2/2/0/1` vs `0/1/1/0/1`) với Lượng khi tổng hợp tài liệu cuối cùng.
5. **Xác nhận và gửi review chéo PR #8 của Mạnh** (bản nháp nhận xét đã được chuẩn bị để bạn đọc trước khi gửi).
6. **Chờ phản hồi của Lượng trên PR #11** và chỉnh sửa nếu có góp ý.
