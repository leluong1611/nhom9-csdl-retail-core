# Giải thích Q02, Q08, Q10, Q18 & đối soát `Q18.txt` — Mạnh (Nhóm 9 · CSDL K75)

Liên quan: **Issue #5** · [Phân công nhóm 9](../../../PHAN-CONG.md) · Người review dự kiến: **Trúc**.

Tài liệu này gom phần chuẩn bị vấn đáp cho đúng 4 câu SQL được giao (`Q02`, `Q08`, `Q10`, `Q18`), làm rõ khoảng trống của `Q18.txt`, và tóm tắt kết quả rà soát View, Function, Index trên DB cô lập ngày **28/12/2026**.

---

## 1. Giải thích 4 truy vấn phụ trách

### Q02 — Doanh thu ngày theo chi nhánh
- **Tệp SQL**: [Q02_Doanh_thu_ngay_theo_chi_nhanh.sql](../../../database/sqlserver/queries/Q02_Doanh_thu_ngay_theo_chi_nhanh.sql) (gọi `dbo.vw_DoanhThuNgay` trong [008_views_functions.sql](../../../database/sqlserver/migrations/008_views_functions.sql)).
- **Mục tiêu**: Thống kê số hóa đơn hoàn tất và tổng doanh thu theo từng chi nhánh, từng ngày theo giờ Việt Nam (`+07:00`).
- **Bảng liên quan**: `dbo.HOA_DON h` `JOIN` `dbo.THANH_TOAN t` trên `t.MaHoaDon = h.MaHoaDon`.
- **Điều kiện & kỹ thuật**:
  - Lọc `h.TrangThai = 'HOAN_TAT'`.
  - Quy đổi múi giờ bằng `CONVERT(date, SWITCHOFFSET(h.ThoiGianHoanTat, '+07:00'))`.
  - `GROUP BY h.MaChiNhanh, CONVERT(date, SWITCHOFFSET(h.ThoiGianHoanTat, '+07:00'))`.
  - `COUNT_BIG(*) AS SoHoaDon` không bị nhân dòng vì `UQ_THANH_TOAN_MaHoaDon` bảo đảm quan hệ tối đa 1–1.
- **Kết quả dự kiến & thực tế**:
  - Tập bằng chứng Perf [Q02.txt](../../report/k75/evidence/Q02.txt): **365 dòng** (ví dụ `CN01 2026-04-28 27 5240000`).
  - Seed Core 021 cô lập ([q18-reconciliation-2026-12-28.txt](evidence/q18-reconciliation-2026-12-28.txt)): **0 dòng** (seed chưa tạo hóa đơn).
- **Ca biên**:
  - Hóa đơn hoàn tất lúc **`2026-06-15 18:30:00 +00:00` (UTC)** phải rơi vào ngày **`2026-06-16`** theo giờ `+07:00`, không phải `2026-06-15` (**TC10 PASS**).
  - *Lưu ý hiệu năng*: Bọc hàm `CONVERT(date, SWITCHOFFSET(...))` trên cột `ThoiGianHoanTat` cản trở Index Seek khi lọc trực tiếp theo `Ngay` ở truy vấn ngoài; đồng thời `vw_DoanhThuNgay` vẫn đếm cả hóa đơn `HOAN_TAT` giá trị 0 đồng.

### Q08 — Xếp hạng hàng bán chạy
- **Tệp SQL**: [Q08_Xep_hang_hang_ban_chay.sql](../../../database/sqlserver/queries/Q08_Xep_hang_hang_ban_chay.sql).
- **Mục tiêu**: Tổng hợp tổng số lượng bán ra của các hóa đơn hoàn tất theo từng mặt hàng và xếp hạng bán chạy giảm dần.
- **Bảng liên quan**: `dbo.CHI_TIET_HOA_DON d` `JOIN` `dbo.HOA_DON h` trên `h.MaHoaDon = d.MaHoaDon`.
- **Điều kiện & kỹ thuật**:
  - Lọc `h.TrangThai = 'HOAN_TAT'` để loại bỏ hóa đơn `NHAP` và `HUY`.
  - `SUM(CONVERT(bigint, d.SoLuongBan))` chống tràn số kiểu `int` khi cộng dồn lớn.
  - `DENSE_RANK() OVER (ORDER BY SUM(CONVERT(bigint, d.SoLuongBan)) DESC)` xếp hạng sau `GROUP BY d.MaHangHoa`.
- **Kết quả dự kiến & thực tế**:
  - Tập bằng chứng Perf [Q08.txt](../../report/k75/evidence/Q08.txt): **100 dòng** (tất cả 100 mặt hàng đều bán `1000`, đồng hạng `Hang = 1`).
  - Seed Core 021 cô lập: **0 dòng** (chưa có hóa đơn).
- **Ca biên**:
  - Khi có đồng hạng số lượng bán **`(5, 5, 2)`**: `DENSE_RANK()` trả **`(1, 1, 2)`** (không nhảy bậc), khác với `RANK()` trả `(1, 1, 3)` và `ROW_NUMBER()` trả `(1, 2, 3)` (**TC05 PASS**).
  - *Lưu ý*: Vì dùng `INNER JOIN` từ `CHI_TIET_HOA_DON`, mặt hàng bán 0 cái sẽ không xuất hiện trong bảng xếp hạng.

### Q10 — Hàng còn ở tất cả kho đang hoạt động
- **Tệp SQL**: [Q10_Hang_con_o_tat_ca_kho_dang_hoat_dong.sql](../../../database/sqlserver/queries/Q10_Hang_con_o_tat_ca_kho_dang_hoat_dong.sql).
- **Mục tiêu**: Tìm các mặt hàng còn tồn dương (`SoLuongTon > 0`) ở **mọi** kho đang hoạt động (`KHO_HANG.TrangThai = 1`) — bài toán **phép chia quan hệ**.
- **Bảng liên quan**: `dbo.HANG_HOA h`, `dbo.KHO_HANG k`, `dbo.TON_KHO t`.
- **Điều kiện & kỹ thuật**:
  - Chốt bảo vệ `EXISTS (SELECT 1 FROM dbo.KHO_HANG WHERE TrangThai = 1)`.
  - Hai lớp phủ định `NOT EXISTS` diễn đạt "không tồn tại kho đang hoạt động nào mà mặt hàng này không có dòng `TON_KHO` với `SoLuongTon > 0`".
- **Kết quả dự kiến & thực tế**:
  - Tập bằng chứng Perf [Q10.txt](../../report/k75/evidence/Q10.txt): **100 dòng** (`HH001`–`HH100`).
  - Seed Core 021 cô lập: **0 dòng** (tồn kho seed mặc định bằng `0`).
- **Ca biên**:
  - Khi **không còn kho nào đang hoạt động** (`0` kho `TrangThai = 1`): nếu bỏ chốt `EXISTS`, truy vấn rơi vào **chân lý rỗng (vacuous truth)** và trả nhầm toàn bộ **100** mặt hàng. Có chốt `EXISTS` sẽ trả đúng **`0` dòng** (**TC07 PASS**).
  - *Lưu ý*: Q10 chưa lọc `HANG_HOA.TrangThai = 1` và `CHI_NHANH.TrangThai = 1` (đã ghi nhận trong rà soát).

### Q18 — Đối soát tồn kho với sổ biến động
- **Tệp SQL**: [Q18_Doi_soat_ton_kho_voi_so_bien_dong.sql](../../../database/sqlserver/queries/Q18_Doi_soat_ton_kho_voi_so_bien_dong.sql).
- **Mục tiêu**: Phát hiện các cặp `(MaKho, MaHangHoa)` có số dư tức thời trong `TON_KHO` lệch với tổng đại số lịch sử trong sổ biến động `BIEN_DONG_KHO` (giả định tồn đầu kỳ = `0`).
- **Bảng liên quan**: `dbo.TON_KHO t` `LEFT JOIN` `dbo.BIEN_DONG_KHO b` trên `b.MaKho = t.MaKho AND b.MaHangHoa = t.MaHangHoa`.
- **Điều kiện & kỹ thuật**:
  - `LEFT JOIN` giữ lại cả dòng `TON_KHO` chưa có bất kỳ biến động nào.
  - `COALESCE(SUM(CONVERT(bigint, b.SoLuongBienDong)), 0)` quy `NULL` về `0` và chống tràn `int`.
  - `GROUP BY t.MaKho, t.MaHangHoa, t.SoLuongTon`.
  - `HAVING t.SoLuongTon <> COALESCE(SUM(CONVERT(bigint, b.SoLuongBienDong)), 0)` chỉ xuất các dòng lệch.
- **Kết quả dự kiến & thực tế**:
  - **Không có dòng lệch** nghĩa là query *đã chạy xong* và mọi dòng `TON_KHO` đều khớp sổ cái.
  - Seed Core 021 cô lập ([q18-reconciliation-2026-12-28.txt](evidence/q18-reconciliation-2026-12-28.txt)): **0 dòng lệch** (`TON_KHO=500`, `BIEN_DONG_KHO=0`, `TON_KHO_khac_0=0`).
  - Thử nghiệm tiêm lệch trong giao dịch tự `ROLLBACK`:
    - `TC_Q18_BAL` (tồn `10`, sổ cái `+10` từ phiếu nhập `TC_PN_Q18`) → không bị báo lỗi.
    - `TC_Q18_ZRO` (tồn `0`, không biến động) → không báo giả.
    - `TC_Q18_DR1` (tồn `5`, không biến động) → **bắt đúng**: `KH01 | TC_Q18_DR1 | 5 | 0`.
    - `TC_Q18_DR2` (tồn `7`, sổ cái `+10`) → **bắt đúng**: `KH01 | TC_Q18_DR2 | 7 | 10`.
    - Sau `ROLLBACK` chạy lại Q18 → **0 dòng**.
- **Ca biên**:
  - Tồn `0` không có biến động không được báo giả; tồn `5` thiếu biến động bị bắt đúng (**TC11 PASS** và thí nghiệm ngày 28/12/2026).
  - *Giới hạn*: Q18 chưa phát hiện được lỗi mất dòng `TON_KHO` nhưng còn dòng `BIEN_DONG_KHO` (cần `FULL OUTER JOIN` nếu không tin cậy `FK_BDK_TONKHO`) và chưa đối chiếu ngược từ `BIEN_DONG_KHO` về chứng từ gốc.

---

## 2. Phân biệt `Q18.txt` đang trống với kết quả Q18 trả 0 dòng lệch

| Tiêu chí | `docs/report/k75/evidence/Q18.txt` hiện có | Kết quả chạy thực tế ngày 28/12/2026 |
| --- | --- | --- |
| Kích thước / nội dung | **0 byte (rỗng hoàn toàn)** | File log đầy đủ tại [q18-reconciliation-2026-12-28.txt](evidence/q18-reconciliation-2026-12-28.txt) |
| Có header, tên DB, thời điểm chạy? | **Không** | Có (`DESKTOP-IURRM77\SQLEXPRESS01`, `RetailCore_ManhTest_Issue5`, SQL Server `16.0.1000.6`, `Compat=160`, `2026-12-28 15:42:17 +07:00`) |
| Có đối chứng bắt lỗi dương tính giả/thật? | **Không** | Có (tiêm 2 dòng lệch `DR1`, `DR2`, bắt đủ 2 dòng, `ROLLBACK` về 0 dòng) |
| Ý nghĩa kiểm định | **Thiếu nhật ký chạy** — KHÔNG được suy diễn là "Q18 đã đối soát khớp trên bộ Perf" | Xác minh **Q18 hoạt động đúng trên schema Core 021 (seed)**; vẫn **chưa** thay thế cho nhật ký chạy trên bộ dữ liệu Perf `MultiBranchRetailCore_Perf` (10k hóa đơn / 100.5k biến động) |

> **Nguyên tắc trung thực**: Giữ nguyên [Q18.txt](../../report/k75/evidence/Q18.txt) ở trạng thái gốc (0 byte), tuyệt đối không chép kết quả seed vào để giả lập nhật ký Perf cũ.

---

## 3. Rà soát nhanh View, Function & Index (cập nhật 28/12/2026)

| Nhóm | Đối tượng | Trạng thái xác minh ngày 28/12/2026 | Lưu ý kỹ thuật chính |
| --- | --- | --- | --- |
| View | `dbo.vw_TonKho` | Tồn tại, `TC14 PASS` | Chưa lọc `TrangThai = 1` (hiện cả hàng ngừng KD). |
| View | `dbo.vw_DoanhThuNgay` | Tồn tại, `TC10 PASS` | Đổi đúng UTC → `+07:00`; gồm hóa đơn 0 đồng; bọc hàm ngày cản seek. |
| View | `dbo.vw_DanhMucCongKhai` | Tồn tại, `TC14 PASS` | Lọc `h.TrangThai = 1`; chỉ view này cấp `SELECT` cho `db_readonly`. |
| Function | `dbo.fn_TongTienHoaDon` | `SQL_SCALAR_FUNCTION`, `is_inlineable = True`, `TC08 PASS` | Hóa đơn rỗng/mã sai trả `0`; inlineable trên SQL Server 2022 (`compat 160`). |
| Function | `dbo.fn_GiaTaiThoiDiem` | `SQL_INLINE_TABLE_VALUED_FUNCTION`, `TC09 PASS` | Bắt buộc truyền mốc **UTC** (`datetime2`). |
| Index (009) | `IX_HD_CN_TIME`, `IX_CTHD_HH`, `IX_BDK_KHO_HH_TIME`, `IX_PCK_DICH_STATUS`, `IX_PN_KHO_TIME` | Đủ **5/5** (`NONCLUSTERED`, `TC15 PASS`) | 3 index đầu đã có benchmark trước/sau ([02-index-benchmark-plan-analysis.md](02-index-benchmark-plan-analysis.md)); 2 index cuối **chưa đo Perf riêng**. |

---

## 4. Phần còn thiếu cần ghi nhận trung thực

1. **Nhật ký `Q18.txt` trên bộ dữ liệu Perf** (`MultiBranchRetailCore_Perf`, 10.000 hóa đơn, 100.500 biến động kho): hiện chỉ có tệp 0 byte từ lần bàn giao cũ; chưa có bản tái chạy trên dữ liệu Perf thật.
2. **Benchmark riêng cho `IX_PCK_DICH_STATUS` và `IX_PN_KHO_TIME`**: chưa có fixture lớn cho phiếu chuyển và phiếu nhập.
3. **Liên kết tệp ngoài repo**: một số liên kết cũ trong `01-query-view-function-review.md` trỏ tới tệp nằm ở repo nguồn `multi-branch-retail-management` (`001_foundation.sql`, `010_security.sql`, `021_loyalty_normalization.sql`, `17-core-business-rules-proposal.md`, `Q04-*.txt`, `021.txt`) chưa được bàn giao sang `nhom9-csdl-retail-core`.
4. **Phần học thuật cá nhân (chưa xác nhận thay sinh viên)**: Mạnh cần tự hoàn thành bài chứng minh 3NF cho bảng `CHI_TIET_HOA_DON` (phụ thuộc hàm, bao đóng, khóa ứng viên, kiểm tra 1NF/2NF/3NF, giả định nghiệp vụ, ghi chú phần AI hỗ trợ) và tự luyện vấn đáp 4 truy vấn.
5. **Review chéo của Trúc**: chưa có nhận xét chính thức trên PR mới.
