# Rà soát Procedure, Trigger, Transaction, ACID, Rollback và Backup/Restore

Phạm vi đọc trực tiếp trên nhánh `feature/huong`:
- `database/sqlserver/migrations/003_inbound.sql`, `004_outbound.sql`, `005_transfer.sql`, `006_sales.sql`, `007_triggers.sql`
- `database/backup/backup.ps1`, `database/backup/restore.ps1`
- Đối chiếu ràng buộc từ `database/sqlserver/migrations/001_foundation.sql` (nhánh `feature/van`, chỉ đọc).

## 1. Stored Procedure & Giao dịch / ACID

| Tệp | Procedure | Điểm mạnh đã xác nhận | Lưu ý / điểm nên nêu khi review |
|---|---|---|---|
| `003_inbound.sql` | `sp_TaoPhieuNhap`, `sp_ThemChiTietPhieuNhap`, `sp_XacNhanPhieuNhap` | `SET XACT_ABORT ON`, `TRY...CATCH` rollback khi `XACT_STATE()<>0`; khóa `UPDLOCK, HOLDLOCK` trên `PHIEU_NHAP` và khi kiểm tra tồn; gom nhóm `@items` chống trùng mặt hàng; kiểm tra tràn `int` (`<=2147483647`). | `CHI_TIET_PHIEU_NHAP` không có `UNIQUE(MaPhieuNhap, MaHangHoa)` (khác `CTPX`/`CTCK`/`CTHD`), nên việc gom `@items` là bắt buộc. Khi hai phiên cùng nhập mặt hàng chưa có dòng `TON_KHO`, `HOLDLOCK` có thể gây deadlock (client cần retry lỗi `1205`). |
| `004_outbound.sql` | `sp_TaoPhieuXuat`, `sp_ThemChiTietPhieuXuat`, `sp_XacNhanPhieuXuat` | Kiểm tra quyền `VT04` theo đúng chi nhánh/kho hoạt động; cập nhật trừ tồn có điều kiện `t.SoLuongTon >= i.Qty`; kiểm tra `@@ROWCOUNT <> COUNT(*)`; ném `51005` và rollback toàn bộ nếu thiếu hàng. | `@LyDoXuat` rỗng/khoảng trắng chưa kiểm tra mã lỗi `51xxx` trong thủ tục mà dựa vào `CK_PX_LYDO` (lỗi SQL `547`). Đã test PASS: lỗi `547` khi toàn khoảng trắng. |
| `005_transfer.sql` | `sp_TaoPhieuChuyen`, `sp_ThemChiTietChuyen`, `sp_XuatChuyen`, `sp_KiemDemChuyen`, `sp_XuLyChenhLechChuyen`, `sp_NhanChuyen` | Tách rõ quyền `VT04` (xuất/kiểm đếm/nhận) và `VT03` (xử lý chênh lệch); dùng `OPENJSON` + PK `@r` kiểm tra đủ toàn bộ dòng chi tiết khi kiểm đếm; chặn `sp_NhanChuyen` nếu còn dòng chênh lệch `CHO_XU_LY` (`51006`). | Khi **giao dư** (`@counted > @sent`), `sp_KiemDemChuyen` đặt `SoLuongThucNhan = NULL` và đưa vào `CHENH_LECH_CHUYEN_KHO`; `sp_XuLyChenhLechChuyen` ép `@actual = @sent` (do `CK_CTCK_THUCNHAN` giới hạn `SoLuongThucNhan <= SoLuongThucGui`), nên phần dư được ghi ở `LyDoChenhLech` với `SoLuongThatThoat = 0`. |
| `006_sales.sql` | `sp_TaoHoaDon`, `sp_ThemChiTietHoaDon`, `sp_ThanhToanHoaDon` | `sp_ThanhToanHoaDon` kiểm tra trigger `trg_HoaDon_TichDiem` tồn tại và đang bật (`51209`); kiểm tra tổng tiền khớp `@SoTien` (`51204`); chèn `THANH_TOAN` trước khi cập nhật `HOA_DON='HOAN_TAT'`; rollback toàn phần nếu thiếu hàng (`51205`) hoặc sai ràng buộc (`547`). | **`sp_TaoHoaDon`** không bọc `BEGIN TRY...BEGIN TRAN...CATCH` như các thủ tục khác (chấp nhận được vì chỉ 1 lệnh `INSERT` với `XACT_ABORT ON`, nhưng nên ghi chú nếu muốn đồng nhất chuẩn). |

## 2. Trigger (`007_triggers.sql`)

- **`trg_HoaDon_TichDiem` (`AFTER UPDATE` trên `HOA_DON`):**
  - Chặn mở lại hóa đơn đã `HOAN_TAT` (`51301`) — đã test PASS.
  - Chặn chuyển sang `HOAN_TAT` nếu thiếu `THANH_TOAN` (`51302`).
  - Xử lý được đa dòng (`inserted`/`deleted` nối theo `MaHoaDon` và `GROUP BY MaKhachHang`).
  - **Lưu ý rà soát:**
    1. Điều kiện `d.TrangThai <> 'HOAN_TAT'` cho phép tình huống cập nhật SQL trực tiếp từ `HUY` → `HOAN_TAT` nếu có sẵn bản ghi `THANH_TOAN` (mặc dù `sp_ThanhToanHoaDon` đã chặn và chỉ cho `NHAP` → `HOAN_TAT`). Nếu siết thêm ở tầng DB, nên đổi thành `d.TrangThai = 'NHAP'`.
    2. `CONVERT(int, FLOOR(t.SoTienThanhToan / 10000.0))` có thể tràn `int` với hóa đơn cực lớn (≥ 21,47 nghìn tỷ).
    3. `UPDATE k SET SoDiemHienCo = k.SoDiemHienCo + e.Diem` chưa chặn tràn `int` khi cộng `bigint`.
- **`trg_HangHoa_Audit` (`AFTER UPDATE` trên `HANG_HOA`):**
  - Ghi JSON trước/sau khi `i.GiaBan <> d.GiaBan` (an toàn vì `GiaBan` là `NOT NULL`).
  - **Lưu ý rà soát:** Cột `MaNhanVien` trong `NHAT_KY_HE_THONG` đang để `NULL` (đã xác nhận trong `test_run_log.txt`: `DATABASE|CAP_NHAT_GIA|NULL|HH001`). Nếu cần truy vết người thao tác ở DB, có thể cân nhắc `SESSION_CONTEXT` (phạm vi cải tiến tương lai, không sửa SQL trong đợt này).

## 3. Tính chất ACID & Rollback

- **Atomicity (Nguyên tử):** Các thao tác nhiều bảng (cập nhật `TON_KHO` + chèn `BIEN_DONG_KHO` + chèn `THANH_TOAN` + cập nhật `HOA_DON` + trigger `LICH_SU_DIEM` / `KHACH_HANG`) nằm chung một giao dịch; đã test lỗi `547` (`INVALID`) và `51005` (thiếu tồn) đều rollback hoàn toàn (`HD_T_1_AFTER_ROLLBACK`: `NHAP | 45 | 0 | 0`, `PX_T_OVER_AFTER`: `NHAP | 75`).
- **Consistency (Nhất quán):** Đối soát `TON_KHO.SoLuongTon` vs `SUM(BIEN_DONG_KHO.SoLuongBienDong)` sau toàn bộ chuỗi test trả về **`MismatchCount = 0`**.
- **Isolation (Cô lập):** Sử dụng `UPDLOCK, HOLDLOCK` trên đầu chứng từ và `UPDATE` có điều kiện `SoLuongTon >= qty` để ngăn lost update/bán âm (không chỉ dựa vào `CHECK (SoLuongTon >= 0)`). Minh chứng tranh chấp 2 phiên đã đạt trước đó (`lastA/B`, `lastVerify`, `raceA/B`, `outbound.txt`) — không chạy lại.
- **Durability (Bền vững):** Giao dịch `COMMIT` ghi vào transaction log; đã xác minh thực tế trên SQL Server bằng chu trình `BACKUP DATABASE ... WITH CHECKSUM` → `RESTORE VERIFYONLY` → xóa dòng giả lập → `RESTORE DATABASE` sang DB mới → `DBCC CHECKDB` (`RESTORE_AND_CHECKDB_PASS`).

## 4. Sao lưu & Phục hồi (`database/backup/`)

- **`backup.ps1` / `restore.ps1` (PostgreSQL):**
  - Điểm tốt: khóa thư mục backup ngoài repo, đặt ACL chặt bằng `icacls` (gỡ kế thừa), kiểm tra `system_identifier` + `server_version_num` + `default_transaction_read_only='on'` + xác nhận không có session client khác trước/sau `pg_dump`, kiểm tra SHA-256 của cả 3 tệp (`retail.dump`, `retail.globals.sql`, `retail.toc.txt`), chặn `SUPERUSER`/`CREATEROLE`/`CREATEDB`/`BYPASSRLS`/`REPLICATION`/`PASSWORD` trong globals, và `pg_restore --exit-on-error --single-transaction`.
  - **Trạng thái chạy thực tế:** **NOT RUN** trong môi trường này (không có Docker và không dựng cụm PG cô lập cổng `55440`/`55441`).
- **SQL Server backup/restore:** Đã chạy thật trên DB cô lập `K75_Huong_Test_Isolated` (xem `evidence/backup_restore_drill_log.txt`) và đã dọn sạch DB tạm + tệp `.bak`.

## 5. Kết quả chạy thật trên DB cô lập (`K75_Huong_Test_Isolated`)

Tóm tắt từ `evidence/test_run_log.txt` (SQL Server `17.0.1000.7`, script `database/sqlserver/tests/huong/test_q11_q14_and_procedures.sql`):
- `sp_XacNhanPhieuNhap` xác nhận lại → PASS (`51002`)
- `sp_TaoPhieuNhap` sai chi nhánh → PASS (`51001`)
- `sp_XacNhanPhieuXuat` vượt tồn → PASS (`51005`, giữ `NHAP`, tồn `75`)
- `sp_TaoPhieuXuat` lý do toàn khoảng trắng → PASS (`547`, `CK_PX_LYDO`)
- `sp_NhanChuyen` khi còn chênh lệch `CHO_XU_LY` → PASS (`51006`)
- `sp_XuLyChenhLechChuyen` giao dư `actual > sent` → PASS (`51006`)
- `sp_ThanhToanHoaDon` phương thức `INVALID` → PASS (`547`, rollback toàn bộ)
- `sp_ThanhToanHoaDon` hợp lệ → PASS (`HOAN_TAT`, tồn `45 → 42`, cộng `1` điểm qua trigger)
- Mở lại hóa đơn `HOAN_TAT` → PASS (`51301`)
- Đổi giá `HH001` (`4500 → 5000`) → PASS (`trg_HangHoa_Audit` ghi JSON, `MaNhanVien = NULL`)
- Đối soát `TON_KHO` vs `BIEN_DONG_KHO` → PASS (`MismatchCount = 0`)
- Backup / `VERIFYONLY` / delete drill / restore / `DBCC CHECKDB` → PASS (`Remaining K75_Huong_Test_* DBs: 0`)
