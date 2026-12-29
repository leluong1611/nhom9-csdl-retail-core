# Benchmark độc lập chỉ mục `IX_PN_KHO_TIME`

## 1. Thông tin chỉ mục (từ `database/sqlserver/migrations/009_indexes.sql`)

```sql
CREATE INDEX IX_PN_KHO_TIME
ON dbo.PHIEU_NHAP (MaKho, ThoiGianXacNhan)
INCLUDE (MaNhaCungCap, TrangThai);
```

- **Bảng**: `dbo.PHIEU_NHAP` (PK clustered: `MaPhieuNhap`).
- **Cột khóa (KEY)**: `(MaKho, ThoiGianXacNhan)` — tuân thủ quy tắc **Equality (`MaKho`) → Range (`ThoiGianXacNhan`)**.
- **Cột phủ (`INCLUDE`)**: `(MaNhaCungCap, TrangThai)` — cùng khóa clustered `MaPhieuNhap` tạo covering index cho báo cáo nhập kho theo kỳ.
- **Mục đích**: Tăng tốc tra cứu lịch sử phiếu nhập của một kho theo khoảng ngày xác nhận (tương tự `IX_HD_CN_TIME` trên `HOA_DON`).
- **Trạng thái kiểm tra trước khi tạo**: `INDEX_CHECK_BEFORE = 0` (chưa tồn tại trong DB cô lập trước migration 009). Trên Core 021 đã có mặt trong `009_indexes.sql`.

## 2. Môi trường & phương pháp đo

- **Máy chủ**: `DESKTOP-IURRM77\SQLEXPRESS01` — SQL Server 2022 Express (`16.0.1000.6`, 64-bit), compatibility level `160`.
- **Database thử cô lập**: `MultiBranchRetailCore_Perf_20261230` (đã xóa sau khi lưu log và `.sqlplan`; không chạm DB demo hay DB khác).
- **Script tạo dữ liệu tái lập**: [perf_setup_10k_100k.sql](../../../database/sqlserver/tests/manh/perf_setup_10k_100k.sql).
- **Quy mô bảng `PHIEU_NHAP`**: **10.000 dòng** (5 phiếu nhập đầu kỳ + 9.995 phiếu nhập 2024–2026), đã chạy `UPDATE STATISTICS WITH FULLSCAN`.
- **Phân bố tại `MaKho = 'KH01'`**: `XAC_NHAN=1800`, `NHAP=120` (`ThoiGianXacNhan IS NULL`), `HUY=80` (`ThoiGianXacNhan IS NULL`). Trong quý 4/2026 (`2026-10-01` → `2027-01-01` giờ `+07:00`) có **128 dòng** (**1,28%**).
- **Quy trình đo**: Không dùng `FORCE INDEX` hay index hint. Chạy `OPTION(RECOMPILE)`, `STATISTICS IO/TIME/XML ON`, cùng kết nối, bỏ lượt 1 làm nóng, lấy **trung vị lượt 2–4**.
- **Kích thước chỉ mục sau khi tạo**: `index_depth = 2`, `leaf_pages = 64`, `record_count = 10.000`, `size = 512 KB`.

## 3. Hai truy vấn đại diện

**Query C (lọc đúng 2 cột khóa — selective):**
```sql
SELECT MaPhieuNhap, MaNhaCungCap, TrangThai
FROM dbo.PHIEU_NHAP
WHERE MaKho = 'KH01'
  AND ThoiGianXacNhan >= '2026-10-01T00:00:00+07:00'
  AND ThoiGianXacNhan <  '2027-01-01T00:00:00+07:00'
OPTION (RECOMPILE);
```

**Query D (kiểm tra thêm điều kiện `TrangThai = 'XAC_NHAN'` nằm ở `INCLUDE`):**
```sql
SELECT MaPhieuNhap, MaNhaCungCap, TrangThai
FROM dbo.PHIEU_NHAP
WHERE MaKho = 'KH01'
  AND ThoiGianXacNhan >= '2026-10-01T00:00:00+07:00'
  AND ThoiGianXacNhan <  '2027-01-01T00:00:00+07:00'
  AND TrangThai = 'XAC_NHAN'
OPTION (RECOMPILE);
```

## 4. Kết quả so sánh Trước / Sau (số liệu thực tế)

| Truy vấn | Dòng | Toán tử (Trước → Sau) | Logical Reads | SubTree Cost | Wall Time trung vị (runs 2–4) | CPU / Elapsed (`STATISTICS TIME`) | Residual Predicate |
| --- | ---: | --- | ---: | ---: | ---: | --- | --- |
| **Query C** (`MaKho` + Q4/2026) | 128 → 128 | `Clustered Index Scan` → **`Index Seek`** | **92 → 4** (**−95,65%**, 23,00× ít hơn) | **0,0802079 → 0,00434078** (**−94,59%**) | **4,78 ms → 3,31 ms** (**−30,75%**) | 0 → 0 ms *(dưới tick ~15 ms)* | Có → **Không** |
| **Query D** (`MaKho` + Q4/2026 + `XAC_NHAN`) | 128 → 128 | `Clustered Index Scan` → **`Index Seek`** | **92 → 4** (**−95,65%**, 23,00× ít hơn) | **0,0802079 → 0,00434078** (**−94,59%**) | **6,28 ms → 3,83 ms** (**−39,01%**) | 0 → 0 ms *(dưới tick ~15 ms)* | Có → **Còn `TrangThai='XAC_NHAN'`** |

### Chi tiết từng lượt chạy (từ [bench-IX_PN_KHO_TIME.txt](evidence/bench-IX_PN_KHO_TIME.txt))
- **Query C (Trước)**: `92 reads` cả 4 lượt; `wall_ms`: `16,11` (warmup), `6,67`, `3,67`, `4,78` (trung vị `4,78`). `EstRows=289,124` vs `ActRows=128`.
- **Query C (Sau)**: `4 reads` cả 4 lượt; `wall_ms`: `3,67` (warmup), `3,18`, `3,50`, `3,31` (trung vị `3,31`). `EstRows=289,124` vs `ActRows=128`.
- **Query D (Trước)**: `92 reads` cả 4 lượt; `wall_ms`: `6,10` (warmup), `6,28`, `25,60`, `5,29` (trung vị `6,28`). `EstRows=281,607` vs `ActRows=128`.
- **Query D (Sau)**: `4 reads` cả 4 lượt; `wall_ms`: `3,96` (warmup), `3,69`, `3,83`, `4,21` (trung vị `3,83`). `EstRows=281,607` vs `ActRows=128`.

## 5. Phân tích tác động & hạn chế

1. **Hiệu quả Seek rõ rệt**: Từ quét toàn bộ 92 trang clustered xuống còn **4 trang** (`1` root + `3` leaf? thực tế 2 cấp gồm root/leaf đọc đúng 4 trang B-Tree), giảm **95,65% logical reads** và **94,59% SubTreeCost**, không cần `Key Lookup` hay index hint.
2. **Vì sao Query D vẫn có `ResidualPredicate` trên `TrangThai`?** Tương tự `IX_HD_CN_TIME`, do `TrangThai` nằm trong `INCLUDE` chứ không nằm trong khóa, SQL Server phải kiểm tra lại `TrangThai = 'XAC_NHAN'` ở trang lá. Tuy nhiên, nhờ ràng buộc `CK_PN_THOIGIAN`, mọi phiếu có `ThoiGianXacNhan IS NOT NULL` thực chất đều đã là `XAC_NHAN`, nên `ResidualPredicate` này không làm tăng số dòng đọc thêm! (Với `HOA_DON` cũng tương tự nhờ `CK_HD_THOIGIAN`.)
3. **Quan sát về ước lượng dòng (`EstRows` vs `ActRows`)**: `EstRows = 289,124` vs `ActRows = 128` (lệch ~2,26×) do histogram mặc định cho khoảng ngày cuối 2026 trên phân bố đều; vẫn chọn đúng `Index Seek`.
4. **Chi phí đánh đổi**: Tốn thêm **512 KB** và cập nhật khi xác nhận phiếu nhập (`ThoiGianXacNhan` từ `NULL → timestamp`). Tần suất ghi bảng `PHIEU_NHAP` thấp hơn nhiều so với `HOA_DON`/`BIEN_DONG_KHO` nên rất đáng giữ.
5. **Lưu ý độ phân giải CPU/Elapsed**: Do dữ liệu nằm trong buffer pool RAM ấm (`physical_reads = 0`), `STATISTICS TIME` trả `0 ms` (dưới tick ~15 ms). Đánh giá khách quan nhất dựa trên `logical reads`, `SubTreeCost` và XML plan.

## 6. Minh chứng đính kèm
- Log thô: [bench-IX_PN_KHO_TIME.txt](evidence/bench-IX_PN_KHO_TIME.txt)
- Execution Plan XML: [pn-before-selective.sqlplan](evidence/pn-before-selective.sqlplan), [pn-after-selective.sqlplan](evidence/pn-after-selective.sqlplan), [pn-before-status.sqlplan](evidence/pn-before-status.sqlplan), [pn-after-status.sqlplan](evidence/pn-after-status.sqlplan)
