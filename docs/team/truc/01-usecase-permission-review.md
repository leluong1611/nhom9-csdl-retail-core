# Đối chiếu 18 Use Case Core, Phân quyền & Bảo mật CSDL

> **Trạng thái:** Khung rà soát phục vụ **Issue #6** (PR #11) và vấn đáp DT02. Tài liệu này **không** sửa đổi byte gốc của các tệp trong [Truc.tsv](../../nguon/Truc.tsv) và **không** sửa migration đã merge.

## 1. Đối chiếu 18 Use Case Core với yêu cầu & quyền theo vai trò

Quy ước: `1` = thực hiện hoặc tra cứu chủ động · `2` = chỉ xem · `0` = không có quyền.  
Vai trò ứng dụng: `ACT-01` Quản trị viên (`VT01`) · `ACT-02` Quản lý toàn chuỗi (`VT02`) · `ACT-03` Quản lý chi nhánh (`VT03`) · `ACT-04` Nhân viên kho (`VT04`) · `ACT-05` Nhân viên bán hàng (`VT05`).

| CORE | Nghiệp vụ | UC nguồn (SRS v1.0) | ACT-01 | ACT-02 | ACT-03 | ACT-04 | ACT-05 | Lưu ý quyền / giới hạn bắt buộc |
|---|---|---|---:|---:|---:|---:|---:|---|
| CORE-01 | Đăng nhập | UC-01 | 1 | 1 | 1 | 1 | 1 | Từ chối tài khoản bị khóa hoặc sai mật khẩu băm (`TP-05`) |
| CORE-02 | Đăng xuất | UC-02 | 1 | 1 | 1 | 1 | 1 | Kết thúc phiên, hủy cookie/session |
| CORE-03 | Quản lý tài khoản và phân quyền | UC-03, UC-04 | 1 | 0 | 0 | 0 | 0 | Chỉ `ACT-01` tạo/khóa/gán vai trò cố định (`PER-03`) |
| CORE-04 | Quản lý chi nhánh | UC-07 | 0 | 1 | 2 | 0 | 0 | Tạo chi nhánh kèm kho tương ứng |
| CORE-05 | Quản lý danh mục hàng hóa | UC-08 | 0 | 1 | 2 | 2 | 2 | Kiểm tra cha–con không tạo chu trình (`CBR-23`) |
| CORE-06 | Quản lý hàng hóa và lịch sử giá | UC-09, UC-10 | 0 | 1 | 2 | 2 | 2 | Chỉ `ACT-02` đổi giá (`PER-08`, `TP-01`); lịch sử giá temporal tạm giới hạn `ACT-02` |
| CORE-07 | Quản lý nhà cung cấp | UC-11 | 0 | 1 | 1 | 2 | 0 | `ACT-02/03` thêm/sửa NCC dùng chung; `ACT-04` chỉ xem |
| CORE-08 | Tra cứu tồn kho và lịch sử biến động | UC-12, UC-17 | 0 | 1 | 1 | 1 | 2 | `ACT-05` **chỉ** xem tồn có thể bán, không xem lịch sử nhập/xuất hay giá nhập |
| CORE-09 | Nhập kho | UC-15 | 0 | 2 | 2 | 1 | 0 | `ACT-04` xác nhận nhập đúng kho chi nhánh mình (`PER-06`) |
| CORE-10 | Xuất kho | UC-16 | 0 | 2 | 2 | 1 | 0 | Từ chối xuất vượt tồn hoặc xuất kho chi nhánh khác (`TP-02`) |
| CORE-11 | Lập phiếu chuyển kho | UC-18 | 0 | 2 | 2 | 1 | 0 | Hai kho khác nhau, chưa đổi tồn khi lập nháp |
| CORE-12 | Xác nhận xuất chuyển kho | UC-19 | 0 | 2 | 2 | 1 | 0 | `ACT-04` kho gửi xác nhận, đóng băng số thực gửi (`PER-09`) |
| CORE-13 | Nhận hàng và xử lý chênh lệch | UC-20, UC-21 (rút gọn) | 0 | 2 | 1 | 1 | 0 | `ACT-04` kho nhận xác nhận nhận & ghi sai lệch; `ACT-03` kho nhận duyệt hao hụt (`PER-11`, `TP-06`), không thay `ACT-04` nhận thường |
| CORE-14 | Lập và thanh toán hóa đơn | UC-22, UC-23 | 0 | 2 | 2 | 0 | 1 | `ACT-05` tại chi nhánh mình (`PER-07`); giao dịch nguyên tử + tích điểm |
| CORE-15 | Tra cứu hóa đơn | UC-24 | 0 | 1 | 1 | 0 | 1 | `ACT-02` toàn chuỗi; `ACT-03/05` phạm vi chi nhánh (`TP-04`) |
| CORE-16 | Quản lý khách hàng thành viên và điểm | UC-26, UC-28 | 0 | **2*** | **2*** | 0 | 1 | `ACT-05` thêm/sửa hồ sơ & tra điểm (`TP-07`), không tự chỉnh điểm; `ACT-02/03` **chỉ xem** hồ sơ và tra điểm |
| CORE-17 | Báo cáo bán hàng | UC-29 | 0 | 1 | 1 | 0 | 0 | `ACT-02` toàn chuỗi (`TP-03`); `ACT-03` chi nhánh mình (`TP-04`) |
| CORE-18 | Báo cáo kho | UC-30 | 0 | 1 | 1 | 0 | 0 | Tách bạch tồn tại kho và hàng đang chuyển |

### `*` Đính chính mâu thuẫn `CORE-16` phát hiện khi rà soát

- **Nguồn lệch:**
  - [Retail_Core_Tong_hop_toan_bo_Use_Case (1).pdf](../../design/Retail_Core_Tong_hop_toan_bo_Use_Case%20(1).pdf) (trang 2 & trang 23) và [Phu-luc-Use-Case-021.pdf](../../report/k75/Phu-luc-Use-Case-021.pdf) (trang 2 & trang 23) ghi `CORE-16` = **`— / 2 / 2 / — / 1`**.
  - [19-core-permission-matrix.md](../../requirements/19-core-permission-matrix.md) (dòng 23) và [08-srs-core-gap-analysis.md](../../report/k75/08-srs-core-gap-analysis.md) (dòng 65) lại ghi **`0 / 1 / 1 / 0 / 1`**, **mâu thuẫn trực tiếp** với ghi chú dòng 30 của chính `19-core-permission-matrix.md` (*"ACT-02/03 chỉ xem hồ sơ, tra điểm"*).
- **Nguyên nhân:** Khi gộp `UC-26` (`0/2/2/0/1`) và `UC-28` (`0/1/1/0/1`) từ [12-permission-matrix.md](../../requirements/12-permission-matrix.md), hai tài liệu chọn khác nhau giữa quyền chỉ xem hồ sơ (`2`) và quyền tra cứu điểm chủ động (`1`).
- **Chuẩn đề xuất khi đồng bộ tài liệu chung:** Dùng **`0 / 2 / 2 / 0 / 1`** kèm ghi chú rõ *"ACT-02/03 chỉ xem hồ sơ khách và tra cứu điểm; không có quyền thêm/sửa hồ sơ khách hay chỉnh điểm"*. (Cần thống nhất cùng Lượng trước khi sửa file gốc ngoài `docs/team/truc/`.)

### Các UC ngoài Core / chuyển sang kỹ thuật (theo `08-srs-core-gap-analysis.md`)
- **Chuyển sang yêu cầu kỹ thuật:** `UC-05` (audit/nhật ký), `UC-06` (backup/restore).
- **Ngoài phạm vi Core:** `UC-13` (định mức tồn tối thiểu), `UC-14` (cảnh báo tồn/HSD), `UC-25` (trả hàng & hoàn tiền), `UC-27` (sử dụng điểm thưởng).

---

## 2. Phân quyền CSDL 3 vai trò (`db_admin`, `db_app`, `db_readonly`)

### A. So sánh hai nhánh script trong repo

| Hạng mục | SQL Server 2022 (stack DT02 hiện hành) | PostgreSQL 17 (hồ sơ nền cũ) |
|---|---|---|
| Tệp migration / script | [010_security.sql](../../../database/sqlserver/migrations/010_security.sql), [013_web_authentication.sql](../../../database/sqlserver/migrations/013_web_authentication.sql) | [013_add_least_privilege.psql](../../../database/migrations/013_add_least_privilege.psql), [013_dependencies.sql](../../../database/security/013_dependencies.sql), [013_api.sql](../../../database/security/013_api.sql) |
| Role chính | `db_admin`, `db_app`, `db_readonly` | `db_admin`, `db_app`, `db_readonly` (+ 2 executor nội bộ `retail_write_exec`, `retail_read_exec`) |
| `db_admin` | `GRANT CONTROL ON DATABASE::...` | `CONNECT, CREATE, TEMPORARY` + ownership bảng/view/routine |
| `db_app` | `EXECUTE` 15 `sp_*` + `sp_TimTaiKhoanDangNhap` + `fn_TongTienHoaDon`; `SELECT` 3 view (`vw_TonKho`, `vw_DoanhThuNgay`, `vw_DanhMucCongKhai`) & `fn_GiaTaiThoiDiem` | `EXECUTE` 26 API trong schema `retail_api` (`SECURITY DEFINER`, xác thực `session_user`) |
| `db_readonly` | Chỉ `SELECT` trên `dbo.vw_DanhMucCongKhai` | Chỉ `EXECUTE` `retail_api.fn_doanh_thu()` và `retail_api.fn_bao_cao_ton()` |
| Thu hồi quyền (`REVOKE`) | `010_security.sql` **chưa có lệnh `REVOKE`/`DENY` tường minh** → bổ sung kiểm thử trong [test_security_roles_grant_revoke.sql](../../../database/sqlserver/tests/truc/test_security_roles_grant_revoke.sql) | Có `REVOKE ... FROM PUBLIC` cho DB, schema, table, sequence, routine |
| Kiểm thử tự động | Mới bổ sung `test_security_roles_grant_revoke.sql` *(cần chạy trên SQL Server cô lập để lấy log)* | [security_permissions_validation.py](../../../database/checks/security_permissions_validation.py) + [security_permissions_fixture.sql](../../../database/checks/security_permissions_fixture.sql) |

### B. Điểm cần lưu ý bảo mật khi vấn đáp
1. **`sp_TimTaiKhoanDangNhap` (`013_web_authentication.sql`) trả cả cột `MatKhauHash` cho `db_app`:**
   - Mục đích: cho phép tầng ASP.NET Core MVC xác minh mật khẩu bằng bcrypt/Argon2 ở ứng dụng thay vì gửi mật khẩu thô xuống SQL.
   - Biện pháp giảm thiểu: `db_app` **không** được `SELECT` trực tiếp bảng `dbo.TAI_KHOAN`, chỉ gọi được qua stored procedure có tham số `@TenDangNhap` (chống SQL Injection — `NFR-06`), và kết nối DB lưu qua biến môi trường.
   - So sánh học thuật: mô hình PostgreSQL `retail_api` kiểm soát `session_user` ở tầng DB và ẩn hoàn toàn `MatKhauHash` khỏi mọi API.
2. **Bằng chứng cũ [security.txt](../../report/k75/evidence/security.txt) (9 dòng) chưa đủ chứng minh `GRANT`/`REVOKE`:**
   - File này chỉ ghi kết quả truy cập 3 đối tượng (`vw_DanhMucCongKhai`, `TON_KHO`, `vw_TonKho`) với lỗi `229`, chưa thể hiện lịch sử `GRANT` → truy cập thành công → `REVOKE` → bị từ chối, chưa kiểm thử `DELETE` cho `db_readonly` (`TP-09`), `DROP TABLE` cho `db_app` (`TP-10`) hay `vw_DoanhThuNgay`.
3. **Ứng dụng web cần đối chiếu bổ sung `PER-14`:**
   - Xác minh backend chặn API/POST trái quyền (trả `403`/`401`), không chỉ ẩn nút trên Razor View.

---

## 3. Khung 1 ca ĐƯỢC PHÉP & 1 ca BỊ TỪ CHỐI (bổ sung log thật sau khi chạy)

### Ca được phép (ví dụ chuẩn ở tầng CSDL)
- **Role / Tài khoản:** `db_readonly` (hoặc `usr_truc_readonly`) và `db_app` (hoặc `usr_truc_app`)
- **Hành động:**
  - `db_readonly` thực hiện `SELECT TOP (5) * FROM dbo.vw_DanhMucCongKhai;`
  - Hoặc `db_app` thực hiện `SELECT` sau khi được `GRANT SELECT ON dbo._truc_sec_probe TO db_app;`
- **Kết quả mong đợi:** Thành công (không phát sinh lỗi `229`).
- **Kết quả thực tế / đường dẫn log:** `________________` *(dán sau khi chạy `test_security_roles_grant_revoke.sql`)*

### Ca bị từ chối (ví dụ chuẩn ở tầng CSDL)
- **Role / Tài khoản:** `db_readonly` (và `db_app` sau `REVOKE`)
- **Hành động:**
  - `db_readonly` thực hiện `SELECT * FROM dbo.TON_KHO;` hoặc `DELETE FROM dbo._truc_sec_probe;`
  - `db_app` thực hiện `SELECT * FROM dbo._truc_sec_probe;` **ngay sau** lệnh `REVOKE SELECT ON dbo._truc_sec_probe FROM db_app;`
  - `db_app` thực hiện `DROP TABLE dbo.TON_KHO;` (`TP-10`)
- **Kết quả mong đợi:** Bị từ chối với mã lỗi **`229`** (`The SELECT/DELETE permission was denied...`) hoặc **`3701`** khi `DROP TABLE` không có quyền.
- **Kết quả thực tế / đường dẫn log:** `________________` *(dán sau khi chạy `test_security_roles_grant_revoke.sql`)*

### Gợi ý bảng đối chiếu `TP-01` đến `TP-10` khi kiểm tra thêm trên web/DB

| Mã | Kịch bản kiểm tra | Kết quả mong đợi | Trạng thái trên `feature/truc` |
|---|---|---|---|
| TP-01 | NVBH sửa giá bán | Từ chối | Chưa có log web/DB SQL Server |
| TP-02 | NVK xuất kho chi nhánh khác | Từ chối | Chưa có log web/DB SQL Server |
| TP-03 | QLC xem báo cáo toàn chuỗi | Cho phép | Chưa có log web/DB SQL Server |
| TP-04 | QLCN xem doanh thu chi nhánh khác | Từ chối | Chưa có log web/DB SQL Server |
| TP-05 | Tài khoản bị khóa đăng nhập | Từ chối | Chưa có log web/DB SQL Server |
| TP-06 | NVK xác nhận hao hụt | Từ chối | Chưa có log web/DB SQL Server |
| TP-07 | NVBH tra điểm khách chi nhánh khác | Cho phép | Chưa có log web/DB SQL Server |
| TP-08 | Gọi API ngoài quyền (`PER-14`) | Từ chối | Chưa có log HTTP trên nhánh này |
| TP-09 | `db_readonly` thực hiện `DELETE` | Từ chối (`229`) | Có trong `test_security_roles_grant_revoke.sql` (chờ chạy) |
| TP-10 | `db_app` thực hiện `DROP TABLE` | Từ chối (`3701`/`229`) | Có trong `test_security_roles_grant_revoke.sql` (chờ chạy) |
