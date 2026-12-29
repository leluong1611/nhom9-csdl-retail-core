# Giải thích Q11, Q12, Q13, Q14, ca biên và câu hỏi vấn đáp

Nguồn SQL: `database/sqlserver/queries/Q11_*.sql` – `Q14_*.sql` (đã đồng bộ từ `main`).
Nguồn kết quả kiểm thử mới: DB cô lập `K75_Huong_Test_Isolated` (SQL Server `17.0.1000.7`), script `database/sqlserver/tests/huong/test_q11_q14_and_procedures.sql`, log đầy đủ ở `evidence/test_run_log.txt`.
*(Lưu ý: Trên `002_seed_master_data.sql` ban đầu, các bảng `PHIEU_NHAP`, `PHIEU_XUAT`, `PHIEU_CHUYEN_KHO`, `CHENH_LECH_CHUYEN_KHO` đều có 0 dòng; đó là lý do `Q12.txt`–`Q14.txt` trước đây là 0 byte.)*

---

## Q11 · Tổng số lượng nhập theo kho

```sql
SELECT p.MaKho, SUM(CONVERT(bigint, d.SoLuongNhap)) AS TongNhap
FROM dbo.PHIEU_NHAP p
JOIN dbo.CHI_TIET_PHIEU_NHAP d ON d.MaPhieuNhap = p.MaPhieuNhap
WHERE p.TrangThai = 'XAC_NHAN'
GROUP BY p.MaKho;
```

- **Mục tiêu:** Tính tổng số lượng hàng thực sự đã nhập (đã xác nhận) theo từng kho.
- **Bảng & liên kết:** `PHIEU_NHAP` nối trong (`INNER JOIN`) `CHI_TIET_PHIEU_NHAP` theo `MaPhieuNhap`.
- **Điều kiện lọc:** `p.TrangThai = 'XAC_NHAN'` (loại phiếu `NHAP` và `HUY`).
- **Tại sao dùng `CONVERT(bigint, ...)`?** Tránh lỗi tràn kiểu `int` (`Arithmetic overflow`) khi cộng dồn số lượng lớn trên nhiều dòng nhập.
- **Kết quả thực tế (fixture cô lập):** `KH01 | 150` (gồm 2 dòng `HH001` là `40 + 60` và `HH002` là `50`), `KH02 | 20` (`HH003`). Phiếu nháp `999` và phiếu hủy `888` đều bị loại. *(Trên bản dữ liệu lớn trước đó `docs/report/k75/evidence/Q11.txt`: mỗi kho `KH01..KH05` là `100000`.)*
- **Ca biên cần nêu:**
  1. Một phiếu nhập có **nhiều dòng cùng mã hàng** (`CHI_TIET_PHIEU_NHAP` không có `UNIQUE(MaPhieuNhap, MaHangHoa)`): `SUM` vẫn cộng đúng tất cả các dòng.
  2. Kho chưa từng có phiếu `XAC_NHAN` (chỉ có `NHAP`/`HUY` hoặc không có phiếu): **không xuất hiện** trong kết quả do `INNER JOIN` + `WHERE`. Nếu cần hiện cả kho có `TongNhap = 0`, phải `LEFT JOIN` từ `KHO_HANG`.

---

## Q12 · Tổng số lượng xuất theo kho

```sql
SELECT p.MaKho, SUM(CONVERT(bigint, d.SoLuongXuat)) AS TongXuat
FROM dbo.PHIEU_XUAT p
JOIN dbo.CHI_TIET_PHIEU_XUAT d ON d.MaPhieuXuat = p.MaPhieuXuat
WHERE p.TrangThai = 'XAC_NHAN'
GROUP BY p.MaKho;
```

- **Mục tiêu:** Tính tổng số lượng hàng xuất kho khác (hỏng, hủy, kiểm kê…) đã xác nhận theo từng kho (không gồm xuất bán hay xuất chuyển kho).
- **Bảng & liên kết:** `PHIEU_XUAT` `JOIN` `CHI_TIET_PHIEU_XUAT` theo `MaPhieuXuat`.
- **Điều kiện lọc:** `p.TrangThai = 'XAC_NHAN'`.
- **Kết quả thực tế (fixture cô lập):** `KH01 | 40` (`HH001: 25`, `HH002: 15`). Phiếu `PX_T_DRAFT` (`10`), `PX_T_CANCEL` (`20`) và `PX_T_OVER` (bị rollback về `NHAP` do lỗi `51005`) đều bị loại.
- **Ca biên cần nêu:**
  1. Phiếu xuất bị rollback khi thiếu tồn (`51005`) giữ trạng thái `NHAP`, không được cộng vào `TongXuat`.
  2. Kho không có phiếu xuất `XAC_NHAN` (như `KH02` trong test) không hiện dòng `0`.
  3. Lưu ý phân biệt **Q12** (`PHIEU_XUAT`, chỉ xuất kho nghiệp vụ) với tổng biến động âm trong `BIEN_DONG_KHO` (còn gồm `XUAT_CHUYEN` và `XUAT_BAN`).

---

## Q13 · Phiếu đang chuyển hoặc chờ xử lý

```sql
SELECT MaPhieuChuyen, MaKhoNguon, MaKhoDich, TrangThai
FROM dbo.PHIEU_CHUYEN_KHO
WHERE TrangThai IN ('DANG_CHUYEN', 'CHO_XU_LY');
```

- **Mục tiêu:** Liệt kê các phiếu chuyển kho chưa khép kín (hàng đang trên đường hoặc đã kiểm đếm nhưng chờ xử lý/nhận kho đích).
- **Bảng:** Chỉ đọc `PHIEU_CHUYEN_KHO`.
- **Điều kiện lọc:** `TrangThai IN ('DANG_CHUYEN', 'CHO_XU_LY')`.
- **Kết quả thực tế (fixture cô lập):**
  - `PCK_T_INTRANS | KH01 | KH02 | DANG_CHUYEN`
  - `PCK_T_OVER | KH01 | KH02 | CHO_XU_LY`
  - `PCK_T_SHORT | KH01 | KH02 | CHO_XU_LY`
  - Loại trừ `PCK_T_DRAFT` (`NHAP`), `PCK_T_CANCEL` (`HUY`), `PCK_T_DONE` (`HOAN_TAT`).
- **Ca biên cần nêu:**
  1. Khi `sp_KiemDemChuyen` phát hiện lệch (thiếu hoặc dư), phiếu chuyển sang `CHO_XU_LY` — vẫn còn trong Q13 vì chưa hoàn tất nhận vào kho đích.
  2. Phiếu `NHAP` chưa trừ kho nguồn nên không nằm trong danh sách hàng đang chuyển; phiếu `HOAN_TAT` đã nhập kho đích nên cũng được loại.
  3. Nếu `PHIEU_CHUYEN_KHO` không có phiếu nào đang treo (như trên seed mặc định), truy vấn trả 0 dòng là hợp lệ.

---

## Q14 · Chênh lệch khi chuyển kho

```sql
SELECT p.MaPhieuChuyen, d.MaHangHoa, c.SoLuongKiemDem, c.SoLuongThatThoat, c.TrangThaiXuLy
FROM dbo.CHENH_LECH_CHUYEN_KHO c
JOIN dbo.CHI_TIET_CHUYEN_KHO d ON d.MaChiTietChuyen = c.MaChiTietChuyen
JOIN dbo.PHIEU_CHUYEN_KHO p ON p.MaPhieuChuyen = d.MaPhieuChuyen;
```

- **Mục tiêu:** Theo dõi toàn bộ các dòng kiểm đếm bị lệch giữa `SoLuongThucGui` và `SoLuongKiemDem`, gồm cả chưa xử lý và đã xử lý.
- **Bảng & liên kết:** `CHENH_LECH_CHUYEN_KHO` → `CHI_TIET_CHUYEN_KHO` (`MaChiTietChuyen`, quan hệ 1–1 nhờ `UQ_CHENH_LECH_CHUYEN_KHO_MaChiTietChuyen`) → `PHIEU_CHUYEN_KHO` (`MaPhieuChuyen`).
- **Điều kiện lọc:** Không lọc `TrangThaiXuLy` (hiển thị cả `CHO_XU_LY` và `DA_XU_LY`).
- **Kết quả thực tế (fixture cô lập):**
  - `PCK_T_SHORT | HH001 | 7 | 0 | CHO_XU_LY` (gửi 10, đếm 7, chưa xử lý nên `SoLuongThatThoat = 0` theo `CK_CLCK_XULY`)
  - `PCK_T_OVER | HH001 | 12 | 0 | CHO_XU_LY` (gửi 10, đếm 12 — giao dư)
  - `PCK_T_DONE | HH002 | 8 | 2 | DA_XU_LY` (gửi 10, đếm 8, quản lý chốt thực nhận 8 → thất thoát 2)
- **Ca biên cần nêu:**
  1. **Tại sao dòng `CHO_XU_LY` thiếu hàng lại có `SoLuongThatThoat = 0`?** Vì ràng buộc `CK_CLCK_XULY` bắt buộc `SoLuongThatThoat = 0` khi chưa xử lý; số thất thoát thực tế chỉ được ghi khi `VT03` gọi `sp_XuLyChenhLechChuyen`.
  2. **Ca giao dư (`SoLuongKiemDem > SoLuongThucGui`):** `sp_XuLyChenhLechChuyen` chỉ cho phép chốt `@actual = @sent` (do `CK_CTCK_THUCNHAN`), phần dư được ghi nhận trong `LyDoChenhLech` và `SoLuongThatThoat = 0`.
  3. **Khác Q13:** Phiếu `HOAN_TAT` đã biến mất khỏi Q13 nhưng **vẫn hiện** trong Q14 để phục vụ truy vết/đối soát sau này.

---

## Câu hỏi vấn đáp gợi ý (Hương)

1. **Vì sao không dùng mỗi `CHECK (SoLuongTon >= 0)` mà vẫn phải viết `UPDATE ... WHERE SoLuongTon >= qty` và `UPDLOCK, HOLDLOCK`?**
   - Vì `CHECK` chỉ kiểm tra trạng thái sau khi ghi; nếu hai phiên cùng đọc tồn `1` rồi cùng gán `0` (lost update) thì `CHECK` vẫn thỏa nhưng đã bán `2`. `UPDATE` có điều kiện kết hợp khóa ghi buộc phiên thứ hai thấy tồn mới và rollback (`51205` / `51005`).
2. **Nếu `sp_ThanhToanHoaDon` lỗi `547` ở `INSERT THANH_TOAN` thì dòng `TON_KHO` và `BIEN_DONG_KHO` đã chạy trước đó xử lý thế nào?**
   - Toàn bộ nằm trong 1 transaction với `SET XACT_ABORT ON` và `IF XACT_STATE() <> 0 ROLLBACK`, nên cả tồn kho lẫn biến động đều hoàn tác về trạng thái đầu.
3. **Tại sao đặt logic tích điểm trong trigger `trg_HoaDon_TichDiem` thay vì chỉ để trong ứng dụng?**
   - Đảm bảo bất biến liên bảng ngay cả khi cập nhật qua công cụ SQL khác; `sp_ThanhToanHoaDon` còn chặn (`51209`) nếu trigger bị xóa hoặc vô hiệu hóa.
4. **Quy trình `backup.ps1` / `restore.ps1` có rủi ro gì nếu restore thẳng lên DB đang chạy?**
   - Có thể mất dữ liệu phát sinh sau mốc backup hoặc ghi đè sai cụm. Do đó script kiểm tra `ClusterId`, cổng, tên DB đích chưa tồn tại, SHA-256 của 3 tệp, và chỉ diễn tập trên DB cô lập rồi kiểm tra `DBCC CHECKDB` / dữ liệu mẫu.
5. **Q14 trả `SoLuongThatThoat = 0` có phải luôn nghĩa là không mất hàng không?**
   - Không! Phải xem kèm `TrangThaiXuLy`: nếu `CHO_XU_LY` thì thất thoát chưa được chốt; chỉ khi `DA_XU_LY` mới khẳng định được chênh lệch cuối cùng.
6. **Vì sao `Q12.txt`–`Q14.txt` ban đầu lại 0 byte?**
   - Vì script seed nền (`002_seed_master_data.sql`) chưa tạo dữ liệu `PHIEU_XUAT`, `PHIEU_CHUYEN_KHO`, `CHENH_LECH_CHUYEN_KHO`; sau khi chạy fixture cô lập `test_q11_q14_and_procedures.sql`, cả 3 truy vấn đã có dữ liệu thật để đối chiếu.
