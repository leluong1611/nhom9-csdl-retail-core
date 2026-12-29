# Cẩm nang vấn đáp 4 truy vấn phụ trách: `Q02`, `Q08`, `Q10`, `Q18`

Nguồn yêu cầu gốc: [PHAN-CONG.md](../../../PHAN-CONG.md) và **Issue #5** (mục *Chuẩn bị vấn đáp* của Mạnh `@manhmin12`).
Tất cả số liệu trích từ bằng chứng thực tế trong repository:
- Bộ dữ liệu Perf cũ ([Q02.txt](../../report/k75/evidence/Q02.txt), [Q08.txt](../../report/k75/evidence/Q08.txt), [Q10.txt](../../report/k75/evidence/Q10.txt))
- Bộ dữ liệu Perf mới tái lập 10.000 hóa đơn / 100.500 biến động kho ([evidence/Q18.txt](evidence/Q18.txt))
- Kiểm thử biên Core 021 ([evidence/q18-reconciliation-2026-12-28.txt](evidence/q18-reconciliation-2026-12-28.txt), [evidence/edge-cases-run.txt](evidence/edge-cases-run.txt))

---

## Truy vấn 1: `Q02` — Doanh thu ngày theo chi nhánh

1. **Mục đích truy vấn**: Thống kê **số lượng hóa đơn hoàn tất** và **tổng doanh thu** theo từng chi nhánh, từng ngày tính theo **múi giờ Việt Nam (`+07:00`)**.
2. **Code SQL hoàn chỉnh** ([Q02_Doanh_thu_ngay_theo_chi_nhanh.sql](../../../database/sqlserver/queries/Q02_Doanh_thu_ngay_theo_chi_nhanh.sql) gọi view trong [008_views_functions.sql](../../../database/sqlserver/migrations/008_views_functions.sql)):
   ```sql
   -- Q02
   SET NOCOUNT ON;
   SELECT *
   FROM dbo.vw_DoanhThuNgay;

   -- Định nghĩa dbo.vw_DoanhThuNgay:
   CREATE OR ALTER VIEW dbo.vw_DoanhThuNgay AS
   SELECT
       h.MaChiNhanh,
       CONVERT(date, SWITCHOFFSET(h.ThoiGianHoanTat, '+07:00')) AS Ngay,
       COUNT_BIG(*) AS SoHoaDon,
       SUM(t.SoTienThanhToan) AS DoanhThu
   FROM dbo.HOA_DON h
   JOIN dbo.THANH_TOAN t ON t.MaHoaDon = h.MaHoaDon
   WHERE h.TrangThai = 'HOAN_TAT'
   GROUP BY
       h.MaChiNhanh,
       CONVERT(date, SWITCHOFFSET(h.ThoiGianHoanTat, '+07:00'));
   ```
3. **Giải thích từng phần**:
   - `FROM dbo.HOA_DON h JOIN dbo.THANH_TOAN t`: ghép mỗi hóa đơn với bản ghi thanh toán tương ứng.
   - `WHERE h.TrangThai = 'HOAN_TAT'`: chỉ tính hóa đơn đã hoàn tất, loại bỏ `NHAP` và `HUY`.
   - `SWITCHOFFSET(h.ThoiGianHoanTat, '+07:00')`: đổi mốc `datetimeoffset` (ví dụ UTC `+00:00`) sang giờ Việt Nam trước khi cắt lấy phần ngày bằng `CONVERT(date, ...)`.
   - `COUNT_BIG(*)`: đếm số hóa đơn (kiểu `bigint` tránh tràn số); không bị nhân dòng nhờ `UQ_THANH_TOAN_MaHoaDon`.
   - `SUM(t.SoTienThanhToan)`: tổng tiền thanh toán thực thu.
4. **Các bảng được sử dụng**: `dbo.HOA_DON`, `dbo.THANH_TOAN` (thông qua view `dbo.vw_DoanhThuNgay`).
5. **Kỹ thuật liên quan**: `VIEW`, `INNER JOIN`, `WHERE`, `GROUP BY`, `COUNT_BIG`, `SUM`, xử lý múi giờ (`SWITCHOFFSET` + `CONVERT(date, ...)`).
6. **Kết quả đầu ra thực tế**:
   - Bộ Perf cũ (`Q02.txt`): **365 dòng** (ví dụ `CN01 2026-04-28 27 5240000`).
   - Bộ Perf mới 10.000 hóa đơn (`evidence/Q18.txt`): **350 dòng** (ví dụ `CN01 | 2026-08-29 | 28 | 9996000`).
   - Seed sạch Core 021 (chưa có hóa đơn): **0 dòng**.
7. **Câu hỏi giảng viên có thể hỏi**:
   - *Hỏi 1*: Vì sao không dùng `CAST(h.ThoiGianHoanTat AS date)` trực tiếp?
   - *Hỏi 2*: `JOIN` với `THANH_TOAN` có làm nhân đôi số hóa đơn không?
   - *Hỏi 3*: Nếu ngoài view mình viết `WHERE Ngay = '2026-06-16'` thì SQL Server có seek tốt trên `IX_HD_CN_TIME` không?
   - *Hỏi 4*: Hóa đơn `HOAN_TAT` lúc `2026-06-15 18:30:00 +00:00` sẽ rơi vào ngày nào?
8. **Câu trả lời ngắn gọn, dễ hiểu**:
   - *Đáp 1*: Vì nếu server hoặc dữ liệu lưu múi giờ UTC, `CAST` trực tiếp sẽ cắt sai ngày (lệch 7 tiếng). `SWITCHOFFSET(..., '+07:00')` quy đúng về giờ Việt Nam trước khi cắt ngày (**TC10 PASS**).
   - *Đáp 2*: Không, vì bảng `THANH_TOAN` có ràng buộc `UQ_THANH_TOAN_MaHoaDon` đảm bảo mỗi hóa đơn có tối đa **1** dòng thanh toán.
   - *Đáp 3*: Không seek được trực tiếp theo ngày vì cột `ThoiGianHoanTat` bị bọc trong hàm (`SWITCHOFFSET` + `CONVERT` — không SARGable). Muốn seek tốt nên lọc theo khoảng `[2026-06-16T00:00:00+07:00, 2026-06-17T00:00:00+07:00)`.
   - *Đáp 4*: Rơi vào **`2026-06-16`** theo giờ Việt Nam (`18:30 + 7h = 01:30` ngày hôm sau).

---

## Truy vấn 2: `Q08` — Xếp hạng hàng bán chạy

1. **Mục đích truy vấn**: Tính tổng số lượng đã bán của từng mặt hàng (chỉ trên hóa đơn hoàn tất) và xếp hạng giảm dần không nhảy bậc khi đồng hạng.
2. **Code SQL hoàn chỉnh** ([Q08_Xep_hang_hang_ban_chay.sql](../../../database/sqlserver/queries/Q08_Xep_hang_hang_ban_chay.sql)):
   ```sql
   -- Q08
   SET NOCOUNT ON;

   SELECT
       d.MaHangHoa,
       SUM(CONVERT(bigint, d.SoLuongBan)) AS SoLuong,
       DENSE_RANK() OVER (
           ORDER BY SUM(CONVERT(bigint, d.SoLuongBan)) DESC
       ) AS Hang
   FROM dbo.CHI_TIET_HOA_DON d
   JOIN dbo.HOA_DON h
       ON h.MaHoaDon = d.MaHoaDon
   WHERE h.TrangThai = 'HOAN_TAT'
   GROUP BY d.MaHangHoa;
   ```
3. **Giải thích từng phần**:
   - `JOIN dbo.HOA_DON h ON h.MaHoaDon = d.MaHoaDon`: cần nối lên đầu hóa đơn để biết trạng thái đơn.
   - `WHERE h.TrangThai = 'HOAN_TAT'`: loại hóa đơn `NHAP` và `HUY`.
   - `GROUP BY d.MaHangHoa`: gom toàn bộ dòng chi tiết theo từng mã hàng.
   - `SUM(CONVERT(bigint, d.SoLuongBan))`: ép `bigint` trước khi cộng để chống tràn `int` (`Arithmetic overflow`) trên dữ liệu lớn.
   - `DENSE_RANK() OVER (ORDER BY SUM(...) DESC)`: hàm cửa sổ xếp hạng giảm dần sau khi `GROUP BY` xong; các mặt hàng bằng số lượng có chung hạng và **không bỏ trống số hạng tiếp theo**.
4. **Các bảng được sử dụng**: `dbo.CHI_TIET_HOA_DON`, `dbo.HOA_DON`.
5. **Kỹ thuật liên quan**: `INNER JOIN`, `WHERE`, `GROUP BY`, `SUM` kèm ép kiểu `CONVERT(bigint, ...)`, Window Function `DENSE_RANK() OVER (...)`.
6. **Kết quả đầu ra thực tế**:
   - Bộ Perf cũ (`Q08.txt`) & bộ Perf mới (`evidence/Q18.txt`): **100 dòng**, cả 100 mặt hàng đều bán `1000` sản phẩm nên đồng hạng **`Hang = 1`**.
   - Ca kiểm thử biên **TC05 PASS**: dữ liệu lượng bán `(5, 5, 2)` trả thứ hạng **`(1, 1, 2)`**.
   - Seed sạch Core 021: **0 dòng**.
7. **Câu hỏi giảng viên có thể hỏi**:
   - *Hỏi 1*: `DENSE_RANK()` khác `RANK()` và `ROW_NUMBER()` ở điểm nào?
   - *Hỏi 2*: Tại sao phải `CONVERT(bigint, d.SoLuongBan)`?
   - *Hỏi 3*: Mặt hàng chưa bán được cái nào có hiện trong kết quả không? Nếu muốn hiện `0` thì sửa sao?
   - *Hỏi 4*: `DENSE_RANK()` chạy trước hay sau `GROUP BY`?
8. **Câu trả lời ngắn gọn, dễ hiểu**:
   - *Đáp 1*: Với lượng bán `(5, 5, 2)`: `ROW_NUMBER()` trả `(1, 2, 3)` (ép khác hạng); `RANK()` trả `(1, 1, 3)` (nhảy mất hạng 2); `DENSE_RANK()` trả `(1, 1, 2)` (đồng hạng, không nhảy bậc).
   - *Đáp 2*: `SoLuongBan` có kiểu `int` (tối đa ~2,14 tỷ). Ép sang `bigint` trước khi `SUM` tránh lỗi tràn số khi tổng hợp lịch sử nhiều năm.
   - *Đáp 3*: Không hiện vì truy vấn bắt đầu bằng `INNER JOIN` từ `CHI_TIET_HOA_DON`. Muốn hiện cả hàng bán `0`, cần `LEFT JOIN` từ `HANG_HOA` sang subquery/CTE đã lọc `HOAN_TAT` và dùng `COALESCE(SUM(...), 0)`.
   - *Đáp 4*: Chạy **sau** `GROUP BY` (và sau `WHERE`/`HAVING`), vì thứ tự xử lý SQL là `FROM/JOIN → WHERE → GROUP BY → HAVING → SELECT (Window Functions) → ORDER BY`.

---

## Truy vấn 3: `Q10` — Hàng còn ở tất cả kho đang hoạt động

1. **Mục đích truy vấn**: Tìm những mặt hàng **đang còn tồn dương (`SoLuongTon > 0`) ở MỌI kho đang hoạt động** (`KHO_HANG.TrangThai = 1`). Đây là bài toán **phép chia quan hệ (relational division)**.
2. **Code SQL hoàn chỉnh** ([Q10_Hang_con_o_tat_ca_kho_dang_hoat_dong.sql](../../../database/sqlserver/queries/Q10_Hang_con_o_tat_ca_kho_dang_hoat_dong.sql)):
   ```sql
   -- Q10
   SET NOCOUNT ON;

   SELECT h.MaHangHoa
   FROM dbo.HANG_HOA h
   WHERE EXISTS (
       SELECT 1
       FROM dbo.KHO_HANG
       WHERE TrangThai = 1
   )
   AND NOT EXISTS (
       SELECT 1
       FROM dbo.KHO_HANG k
       WHERE k.TrangThai = 1
       AND NOT EXISTS (
           SELECT 1
           FROM dbo.TON_KHO t
           WHERE t.MaKho = k.MaKho
             AND t.MaHangHoa = h.MaHangHoa
             AND t.SoLuongTon > 0
       )
   );
   ```
3. **Giải thích từng phần**:
   - `EXISTS (SELECT 1 FROM dbo.KHO_HANG WHERE TrangThai = 1)`: chốt bảo vệ đảm bảo có ít nhất 1 kho đang hoạt động (tránh chân lý rỗng).
   - `NOT EXISTS (... FROM dbo.KHO_HANG k ... AND NOT EXISTS (... FROM dbo.TON_KHO t ...))`: phủ định kép của "tồn tại một kho đang hoạt động mà mặt hàng đó không còn hàng (`SoLuongTon <= 0` hoặc thiếu dòng `TON_KHO`)" ⇒ tương đương "mọi kho đang hoạt động đều có `SoLuongTon > 0`".
4. **Các bảng được sử dụng**: `dbo.HANG_HOA`, `dbo.KHO_HANG`, `dbo.TON_KHO`.
5. **Kỹ thuật liên quan**: Subquery tương quan (correlated subquery), 2 lớp `NOT EXISTS` (phép chia quan hệ), chốt `EXISTS` chống vacuous truth.
6. **Kết quả đầu ra thực tế**:
   - Bộ Perf cũ (`Q10.txt`) & bộ Perf mới (`evidence/Q18.txt`): **100 dòng** (`HH001`–`HH100`, do mỗi cặp kho–hàng đều còn tồn `800 > 0` ở bộ Perf mới).
   - Seed sạch Core 021 (tồn kho mặc định `0`): **0 dòng**.
   - Ca kiểm thử biên **TC07 PASS**: khi tắt toàn bộ kho (`TrangThai = 0`), có chốt `EXISTS` trả **`0` dòng**; bỏ chốt trả nhầm cả **`100` mặt hàng**.
7. **Câu hỏi giảng viên có thể hỏi**:
   - *Hỏi 1*: Vì sao phải có điều kiện `EXISTS (SELECT 1 FROM dbo.KHO_HANG WHERE TrangThai = 1)`?
   - *Hỏi 2*: Có cách nào viết Q10 không dùng `NOT EXISTS` kép không?
   - *Hỏi 3*: Q10 hiện có điểm hạn chế nghiệp vụ nào nếu một mặt hàng ngừng kinh doanh (`HANG_HOA.TrangThai = 0`) hoặc chi nhánh đóng (`CHI_NHANH.TrangThai = 0`) nhưng vẫn còn tồn `> 0`?
8. **Câu trả lời ngắn gọn, dễ hiểu**:
   - *Đáp 1*: Để tránh **chân lý rỗng (vacuous truth)**: nếu không còn kho nào hoạt động, mệnh đề `NOT EXISTS` luôn đúng nên truy vấn trả nhầm toàn bộ 100 mặt hàng thay vì 0 (**TC07 PASS**).
   - *Đáp 2*: Có — dùng `GROUP BY` + `HAVING COUNT(DISTINCT t.MaKho) = (SELECT COUNT(*) FROM dbo.KHO_HANG WHERE TrangThai = 1)` kết hợp `HAVING COUNT(*) > 0`. Nhưng `NOT EXISTS` kép thường dừng sớm (anti semi-join) và diễn đạt trực tiếp logic vị từ $\forall$.
   - *Đáp 3*: Q10 hiện chưa lọc `h.TrangThai = 1` và `CHI_NHANH.TrangThai = 1`, nên mặt hàng ngừng bán nhưng còn tồn ở các kho hoạt động vẫn xuất hiện. Em đã ghi nhận rõ điều này trong phần rà soát.

---

## Truy vấn 4: `Q18` — Đối soát tồn kho với sổ biến động

1. **Mục đích truy vấn**: Kiểm toán toàn bộ cặp `(MaKho, MaHangHoa)` để phát hiện sai lệch giữa số dư tức thời **`TON_KHO.SoLuongTon`** và tổng lịch sử đại số **`SUM(BIEN_DONG_KHO.SoLuongBienDong)`** (giả định tồn đầu kỳ = `0`).
2. **Code SQL hoàn chỉnh** ([Q18_Doi_soat_ton_kho_voi_so_bien_dong.sql](../../../database/sqlserver/queries/Q18_Doi_soat_ton_kho_voi_so_bien_dong.sql)):
   ```sql
   -- Q18
   SET NOCOUNT ON;

   SELECT
       t.MaKho,
       t.MaHangHoa,
       t.SoLuongTon,
       COALESCE(SUM(CONVERT(bigint, b.SoLuongBienDong)), 0) AS SoLuongSoCai
   FROM dbo.TON_KHO t
   LEFT JOIN dbo.BIEN_DONG_KHO b
       ON b.MaKho = t.MaKho
      AND b.MaHangHoa = t.MaHangHoa
   GROUP BY t.MaKho, t.MaHangHoa, t.SoLuongTon
   HAVING t.SoLuongTon <> COALESCE(SUM(CONVERT(bigint, b.SoLuongBienDong)), 0);
   ```
3. **Giải thích từng phần**:
   - `LEFT JOIN dbo.BIEN_DONG_KHO b`: giữ lại cả các dòng `TON_KHO` chưa có bất kỳ biến động nào (quan trọng để bắt trường hợp `SoLuongTon = 5` mà không có dòng sổ cái nào!).
   - `COALESCE(SUM(CONVERT(bigint, b.SoLuongBienDong)), 0)`: ép `bigint` chống tràn số và quy `NULL` (khi không có biến động) về `0` để phép `<>` không bị `UNKNOWN`.
   - `GROUP BY t.MaKho, t.MaHangHoa, t.SoLuongTon`: gom biến động theo từng cặp kho–hàng.
   - `HAVING t.SoLuongTon <> COALESCE(...)`: chỉ xuất các cặp bị **lệch**. Trả 0 dòng nghĩa là toàn bộ tồn kho **khớp** sổ cái.
4. **Các bảng được sử dụng**: `dbo.TON_KHO`, `dbo.BIEN_DONG_KHO`.
5. **Kỹ thuật liên quan**: `LEFT JOIN`, `GROUP BY`, `HAVING`, `SUM` kèm `CONVERT(bigint, ...)` và `COALESCE`.
6. **Kết quả đầu ra thực tế**:
   - **Bộ Perf mới 10.000 hóa đơn / 100.500 biến động kho** ([evidence/Q18.txt](evidence/Q18.txt)):
     - Dữ liệu sạch: **`0` dòng lệch** (`logical reads = 1.128`: `TON_KHO=4`, `BIEN_DONG_KHO=1.124`, `CPU = 78 ms`, `elapsed = 79 ms`).
     - Thử nghiệm tiêm lệch `-5` tại `KH01/HH001` trong giao dịch tự `ROLLBACK`: bắt đúng **`1` dòng** `KH01 | HH001 | 795 | 800`; sau `ROLLBACK` về lại **`0` dòng**.
   - **Seed sạch Core 021** ([evidence/q18-reconciliation-2026-12-28.txt](evidence/q18-reconciliation-2026-12-28.txt)): `0` dòng; tiêm 2 dòng lệch (`DR1: 5 vs 0`, `DR2: 7 vs 10`) bắt đủ 2 dòng; sau `ROLLBACK` về `0`.
   - *Lưu ý minh chứng cũ*: `docs/report/k75/evidence/Q18.txt` (từ gói bàn giao cũ) vẫn **0 byte** — không được coi là bằng chứng 0 dòng lệch mà là thiếu log của lần chạy cũ.
7. **Câu hỏi giảng viên có thể hỏi**:
   - *Hỏi 1*: Vì sao dùng `LEFT JOIN` chứ không dùng `INNER JOIN`?
   - *Hỏi 2*: Nếu bỏ `COALESCE(..., 0)` thì ca `SoLuongTon = 5`, không có biến động gì sẽ ra sao?
   - *Hỏi 3*: Q18 trả 0 dòng có chứng minh chắc chắn dữ liệu kho không có lỗi gì không?
   - *Hỏi 4*: Cảnh báo `Warning: Null value is eliminated by an aggregate...` có phải lỗi không?
8. **Câu trả lời ngắn gọn, dễ hiểu**:
   - *Đáp 1*: Nếu dùng `INNER JOIN`, một dòng `TON_KHO` bị sửa tay lên `5` nhưng không hề có dòng biến động nào sẽ bị rớt khỏi kết quả và **không bị phát hiện**.
   - *Đáp 2*: `SUM(...)` trả `NULL`, phép so sánh `5 <> NULL` cho giá trị `UNKNOWN` (bị loại khỏi `HAVING`), nên làm **sót lỗi**!
   - *Đáp 3*: Chưa tuyệt đối — Q18 giả định tồn đầu = `0`, chưa đối soát ngược từ `BIEN_DONG_KHO` về chứng từ gốc (`CHI_TIET_PHIEU_NHAP`/`XUAT`/`CHUYEN`/`HOA_DON`), và phụ thuộc `FK_BDK_TONKHO` còn nguyên vẹn (nếu cần phòng xa hơn thì dùng `FULL OUTER JOIN`).
   - *Đáp 4*: Không phải lỗi — chỉ là thông báo chuẩn ANSI SQL khi hàm `SUM` gặp giá trị `NULL` từ `LEFT JOIN` trên những cặp kho–hàng chưa có biến động nào.
