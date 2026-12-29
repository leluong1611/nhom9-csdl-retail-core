# Giải thích SQL vấn đáp: Q01, Q06, Q07, Q16 & các trường hợp ngoại lệ

**Phạm vi:** Issue #4 – Khánh Vân (`@khvanng206`).  
**Môi trường kiểm chứng thực tế:** `.\SQLEXPRESS01` / `RetailCore021_VanTest` (**SQL Server 2019 Express `15.0.2000.5`**, không phải SQL Server 2022 Developer).  
**Minh chứng kèm theo:** [evidence/06_queries_live_check.txt](evidence/06_queries_live_check.txt) · [evidence/05_q01_q06_q07_q16_edge_cases.txt](evidence/05_q01_q06_q07_q16_edge_cases.txt) · Script: [`database/sqlserver/tests/van/05_q01_q06_q07_q16_edge_cases.sql`](../../../database/sqlserver/tests/van/05_q01_q06_q07_q16_edge_cases.sql).

---

## 1. Q01 — Tồn kho từng mặt hàng theo kho

- **Tệp SQL:** [`Q01_Ton_kho_tung_mat_hang_theo_kho.sql`](../../../database/sqlserver/queries/Q01_Ton_kho_tung_mat_hang_theo_kho.sql)
- **Mục tiêu:** Liệt kê số lượng tồn hiện tại (`SoLuongTon`) và giá bán niêm yết (`GiaBan`) của từng cặp `(kho, mặt hàng)`, kèm mã chi nhánh quản lý kho.
- **Đối tượng liên quan:** View `dbo.vw_TonKho` (`008_views_functions.sql`), nối `INNER JOIN` 3 bảng: `dbo.TON_KHO t`, `dbo.KHO_HANG k` (`ON k.MaKho = t.MaKho`), `dbo.HANG_HOA h` (`ON h.MaHangHoa = t.MaHangHoa`).
- **Điều kiện lọc:** Không có `WHERE` — không lọc `HANG_HOA.TrangThai` hay `KHO_HANG.TrangThai`, không lọc `SoLuongTon > 0`.
- **Kết quả thực tế (`RetailCore021_VanTest`):** **500 dòng** (`5` kho × `100` mặt hàng). Vì DB mới nạp dữ liệu gốc `002_seed_master_data.sql` (chưa có phiếu nhập/xuất/hóa đơn), **500/500 dòng có `SoLuongTon = 0`** (`min=0, max=0`).
- **Trường hợp ngoại lệ / ca biên đã kiểm chứng:**
  - `Q01-EC1` (**PASS**): Mặt hàng mới `HH_Q01_EC1` chưa có dòng trong `TON_KHO` → **0 dòng** trong `vw_TonKho` (do `INNER JOIN`). Muốn liệt kê cả mặt hàng chưa khởi tạo tồn cần đổi sang `CROSS JOIN` + `LEFT JOIN`.
  - `Q01-EC2` (**PASS**): Đổi `HANG_HOA.TrangThai = 0` (ngừng bán) với `HH001` → vẫn trả **5 dòng** trên 5 kho.
  - `Q01-EC3` (**PASS**): Đổi `KHO_HANG.TrangThai = 0` (tạm ngưng) với `KH01` → vẫn trả **100 dòng**.
- **Lưu ý vấn đáp:** `SELECT *` trên view tiện cho đọc nhanh nhưng khi dùng ở ứng dụng nên chỉ định tường minh cột; `GiaBan` trong view là giá niêm yết hiện hành, không phải giá vốn tồn kho.

---

## 2. Q06 — Hàng có giá cao hơn trung bình danh mục

- **Tệp SQL:** [`Q06_Hang_co_gia_cao_hon_trung_binh_danh_muc.sql`](../../../database/sqlserver/queries/Q06_Hang_co_gia_cao_hon_trung_binh_danh_muc.sql)
- **Mục tiêu:** Tìm các mặt hàng có `GiaBan` cao hơn giá bán trung bình của **chính danh mục** chứa nó.
- **Bảng liên quan:** `dbo.HANG_HOA` (bí danh `h` ở ngoài và `x` trong correlated subquery).
- **Điều kiện lọc:** `h.GiaBan > (SELECT AVG(x.GiaBan) FROM dbo.HANG_HOA x WHERE x.MaDanhMuc = h.MaDanhMuc)` — so sánh **lớn hơn chặt (`>`)**.
- **Kết quả thực tế (`RetailCore021_VanTest`):** **41 dòng** (khớp tuyệt đối với `docs/report/k75/evidence/Q06.txt`). Phân bố theo danh mục (chi tiết ở [evidence/07_erd_vs_catalog_diff.txt](evidence/07_erd_vs_catalog_diff.txt)):
  - 3 danh mục cha `DM01`, `DM05`, `DM08`: `0` mặt hàng → `0` dòng kết quả.
  - `DM02`: 15 hàng (`avg ≈ 10533.33`) → 5 hàng vượt TB; `DM03`: 20 (`avg = 17250.00`) → 8; `DM04`: 10 (`avg = 33200.00`) → 4; `DM06`: 20 (`avg = 13500.00`) → 10; `DM07`: 15 (`avg ≈ 19833.33`) → 5; `DM09`: 10 (`avg = 35700.00`) → 5; `DM10`: 10 (`avg = 22300.00`) → 4.
- **Trường hợp ngoại lệ / ca biên đã kiểm chứng:**
  - `Q06-EC1` (**PASS**): Danh mục chỉ có **1 mặt hàng** (`GiaBan = AVG`) → **0 dòng** (vì dùng `>`).
  - `Q06-EC2` (**PASS**): Hai mặt hàng cùng giá (`10000`, `10000`) → **0 dòng**.
  - `Q06-EC3` (**PASS**): `GiaBan` kiểu `decimal(18,0)` nên `AVG(GiaBan)` trả **`decimal(...,6)`** (với `1, 2, 2` trả **`1.666666`**, cắt cụt ở chữ số thập phân thứ 6 — không cắt thành số nguyên `1` như `AVG(int)` nhưng cũng không làm tròn thành `1.666667`).
  - `Q06-EC4` (**PASS**): Danh mục rỗng (`DM01`, `DM05`, `DM08`) → **0 dòng**, không lỗi chia cho 0 hay `NULL`.
  - `Q06-EC5` (**PASS**): Hàng ngừng bán (`TrangThai = 0`, giá `90000`) vẫn được tính vào mẫu số `AVG` và vẫn xuất hiện ở kết quả Q06 (do không lọc `TrangThai = 1`).
- **Lưu ý vấn đáp:** `AVG` chỉ xét mặt hàng gắn **trực tiếp** cùng `MaDanhMuc`, không gộp danh mục con vào danh mục cha. Khi bảng lớn có thể tối ưu bằng window function `AVG(GiaBan) OVER (PARTITION BY MaDanhMuc)` thay vì subquery tương quan.

---

## 3. Q07 — Cây danh mục hàng hóa

- **Tệp SQL:** [`Q07_Cay_danh_muc_hang_hoa.sql`](../../../database/sqlserver/queries/Q07_Cay_danh_muc_hang_hoa.sql)
- **Mục tiêu:** Duyệt phân cấp cha–con của bảng tự tham chiếu `dbo.DANH_MUC`, tính độ sâu (`Cap`, gốc = `0`) và đường dẫn đầy đủ (`DuongDan`, vd `/DM01/DM02/`).
- **Bảng liên quan:** `dbo.DANH_MUC` (tự tham chiếu qua `FK_DANHMUC_CHA: MaDanhMucCha → MaDanhMuc`).
- **Điều kiện & cơ chế:** Recursive CTE `Tree`:
  - Phần neo (anchor): `WHERE MaDanhMucCha IS NULL` (`Cap = 0`).
  - Phần đệ quy: `JOIN Tree t ON d.MaDanhMucCha = t.MaDanhMuc`, chặn lặp vô hạn bằng `WHERE CHARINDEX('/' + d.MaDanhMuc + '/', t.DuongDan) = 0`.
  - Giới hạn độ sâu: `OPTION (MAXRECURSION 100)`.
- **Kết quả thực tế (`RetailCore021_VanTest`):** **10 dòng** (3 danh mục gốc `DM01`, `DM05`, `DM08` ở `Cap = 0` và 7 danh mục con ở `Cap = 1`). Khớp `docs/report/k75/evidence/Q07.txt`.
- **Trường hợp ngoại lệ / ca biên đã kiểm chứng:**
  - `Q07-EC1` (**PASS**): Chu trình tách rời 2 cấp `Q07_CYC1 ↔ Q07_CYC2` (qua được `CK_DANHMUC_CHA` vì `CHECK` chỉ chặn tự trỏ cấp 1) → **biến mất hoàn toàn (`visible = 0`)** khỏi Q07 do không có nút gốc `NULL`! Vì vậy cần script kiểm định `03_hierarchy_cycles_temporal.sql` (khởi phát từ mọi nút).
  - `Q07-EC2` (**PASS**): Nhánh sâu 3 cấp (`Q07_L0 → L1 → L2 → L3`) → `Cap = 3`, `DuongDan = '/Q07_L0/Q07_L1/Q07_L2/Q07_L3/'`.
  - `Q07-EC3` (**PASS**): Cây sâu **101 cấp** (`D_000 → ... → D_101`) → ném lỗi **`Msg 530`** do `OPTION (MAXRECURSION 100)`.
- **Lưu ý vấn đáp:** Ký tự phân cách `/` dùng trong `CHARINDEX('/' + MaDanhMuc + '/', DuongDan)` tránh khớp nhầm chuỗi con (vd `DM1` nằm trong `DM10`). Tuy nhiên nếu `MaDanhMuc` có thể chứa dấu `/` (không có `CHECK` cấm `/`), logic dò chu trình sẽ yếu đi — điểm tốt để nêu khi bảo vệ!

---

## 4. Q16 — Lịch sử giá mặt hàng `HH001`

- **Tệp SQL:** [`Q16_Lich_su_gia_mat_hang_HH001.sql`](../../../database/sqlserver/queries/Q16_Lich_su_gia_mat_hang_HH001.sql)
- **Mục tiêu:** Tra cứu toàn bộ các phiên bản giá bán của mặt hàng `HH001` theo thời gian hiệu lực (`SysStartTime`, `SysEndTime`, múi giờ **UTC**).
- **Đối tượng liên quan:** Bảng hệ thống có phiên bản `dbo.HANG_HOA` (`SYSTEM_VERSIONED_TEMPORAL_TABLE`) + bảng lịch sử `dbo.HANG_HOA_HISTORY`.
- **Điều kiện & cơ chế:** `FROM dbo.HANG_HOA FOR SYSTEM_TIME ALL WHERE MaHangHoa = 'HH001' ORDER BY SysStartTime`.
- **Kết quả thực tế (`RetailCore021_VanTest`):** **1 dòng** (`HH001`, `4500`, `SysStartTime = 2026-12-25 06:51:44.7920060`, `SysEndTime = 9999-12-31 23:59:59.9999999`). *(Chênh mốc `SysStartTime` so với `docs/report/k75/evidence/Q16.txt` là `2026-12-14` do DB cô lập `RetailCore021_VanTest` được khởi tạo vào ngày `2026-12-25` UTC — hoàn toàn bình thường.)*
- **Trường hợp ngoại lệ / ca biên đã kiểm chứng:**
  - `Q16-EC1` (**PASS**): Mã hàng không tồn tại `'HH_NOT_EXIST'` → **0 dòng**, không lỗi.
  - `Q16-EC2A` (**PASS**): 3 giao dịch riêng biệt (`INSERT 10000`, `UPDATE 12000`, `UPDATE 15000`, cách nhau `WAITFOR 50ms`) → luôn tạo **`all = 3, zeroLen = 0`**.
  - `Q16-EC2B` (**PASS — phát hiện thực tế quan trọng**): Thêm 2 lệnh `UPDATE` (`16000` rồi `17000`) **trong cùng 1 giao dịch**: lần chạy `05_q01_q06_q07_q16_edge_cases.sql` ghi nhận **`all = 4, zeroLen = 0`** (SQL Server 2019 RTM gộp bản trung gian `16000` không đưa vào history), trong khi ở `04_edge_case_harness.sql` (`EC-09`) ghi nhận **`hist = 2, zeroLen = 1`** (có 1 dòng `SysStartTime = SysEndTime`). Kết luận trung thực: **không được giả định** `FOR SYSTEM_TIME ALL` luôn lưu đủ mọi thay đổi trong cùng một transaction, và cũng **không được giả định** `SysStartTime` luôn phân biệt duy nhất thứ tự các phiên bản lịch sử!
  - `Q16-EC3` (**PASS**): Sau khi `DELETE` mặt hàng thử `HH_Q16_EC`, bảng hiện hành còn `cur = 0` nhưng `FOR SYSTEM_TIME ALL` vẫn giữ **`all = 4`**.
- **Lưu ý vấn đáp:** `SysStartTime`/`SysEndTime` là **UTC** (lệch 7 giờ so với giờ Việt Nam `+07:00`). Q16 không lọc `GiaBan` khác nhau giữa các dòng — nếu sửa `TenHangHoa` hoặc `TrangThai` (không đổi giá), Q16 vẫn trả thêm dòng mới có cùng `GiaBan`. Muốn chỉ lấy thời điểm đổi giá thực sự cần lọc bằng `LAG(GiaBan) OVER (ORDER BY SysStartTime)`.
