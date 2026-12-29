# Benchmark độc lập chỉ mục `IX_PCK_DICH_STATUS`

## 1. Thông tin chỉ mục (từ `database/sqlserver/migrations/009_indexes.sql`)

```sql
CREATE INDEX IX_PCK_DICH_STATUS
ON dbo.PHIEU_CHUYEN_KHO (MaKhoDich, TrangThai)
INCLUDE (MaKhoNguon, ThoiGianXuat);
```

- **Bảng**: `dbo.PHIEU_CHUYEN_KHO` (PK clustered: `MaPhieuChuyen`).
- **Cột khóa (KEY)**: `(MaKhoDich, TrangThai)` — cột chọn lọc kho đích đứng trước, trạng thái đứng sau.
- **Cột phủ (`INCLUDE`)**: `(MaKhoNguon, ThoiGianXuat)` — kết hợp với khóa clustered `MaPhieuChuyen` tạo covering index cho màn hình phiếu chuyển đang đến kho đích.
- **Mục đích**: Tăng tốc truy vấn lọc các phiếu chuyển kho **đến một kho đích cụ thể** theo trạng thái (`DANG_CHUYEN`, `CHO_XU_LY`), tránh quét toàn bảng (`Clustered Index Scan`) và tránh `Key Lookup`.
- **Trạng thái kiểm tra trước khi tạo**: `INDEX_CHECK_BEFORE = 0` (chưa tồn tại trong DB cô lập trước migration 009). Trên Core 021 đã có mặt trong `009_indexes.sql`.

## 2. Môi trường & phương pháp đo

- **Máy chủ**: `DESKTOP-IURRM77\SQLEXPRESS01` — SQL Server 2022 Express (`16.0.1000.6`, 64-bit), compatibility level `160`.
- **Database thử cô lập**: `MultiBranchRetailCore_Perf_20261230` (đã xóa sau khi lưu log và `.sqlplan`; không chạm DB demo hay DB khác).
- **Script tạo dữ liệu tái lập**: [perf_setup_10k_100k.sql](../../../database/sqlserver/tests/manh/perf_setup_10k_100k.sql).
- **Quy mô bảng `PHIEU_CHUYEN_KHO`**: **10.000 dòng** (9.000 `HOAN_TAT`, 400 `NHAP`, 300 `HUY`, 200 `DANG_CHUYEN`, 100 `CHO_XU_LY`), đã chạy `UPDATE STATISTICS WITH FULLSCAN`.
- **Phân bố tại `MaKhoDich = 'KH02'`**: `HOAN_TAT=1800`, `NHAP=80`, `HUY=60`, `DANG_CHUYEN=40`, `CHO_XU_LY=20` (tổng 60 dòng cần lấy / 10.000 = **0,6%**).
- **Quy trình đo**: Không dùng `FORCE INDEX` hay index hint. Chạy `OPTION(RECOMPILE)`, `STATISTICS IO/TIME/XML ON`, cùng kết nối, bỏ lượt 1 làm nóng, lấy **trung vị lượt 2–4**.
- **Kích thước chỉ mục sau khi tạo**: `index_depth = 2`, `leaf_pages = 65`, `record_count = 10.000`, `size = 520 KB`.

## 3. Hai truy vấn đại diện

**Query A (khớp tiền tố khóa — selective):**
```sql
SELECT MaPhieuChuyen, MaKhoNguon, ThoiGianXuat
FROM dbo.PHIEU_CHUYEN_KHO
WHERE MaKhoDich = 'KH02'
  AND TrangThai IN ('DANG_CHUYEN', 'CHO_XU_LY')
OPTION (RECOMPILE);
```

**Query B (đối chứng âm — `Q13` toàn chuỗi, KHÔNG có `MaKhoDich`):**
```sql
SELECT MaPhieuChuyen, MaKhoNguon, MaKhoDich, TrangThai
FROM dbo.PHIEU_CHUYEN_KHO
WHERE TrangThai IN ('DANG_CHUYEN', 'CHO_XU_LY')
OPTION (RECOMPILE);
```

## 4. Kết quả so sánh Trước / Sau (số liệu thực tế)

| Truy vấn | Dòng | Toán tử (Trước → Sau) | Logical Reads | SubTree Cost | Wall Time trung vị (runs 2–4) | CPU / Elapsed (`STATISTICS TIME`) | Residual Predicate | MissingIndex Hint |
| --- | ---: | --- | ---: | ---: | ---: | --- | --- | --- |
| **Query A** (`MaKhoDich='KH02'` + `TrangThai`) | 60 → 60 | `Clustered Index Scan` → **`Index Seek`** | **122 → 7** (**−94,26%**, 17,43× ít hơn) | **0,10243 → 0,00342958** (**−96,65%**) | **5,76 ms → 3,81 ms** (**−33,85%**) | 0 → 0 ms *(dưới tick ~15 ms)* | Có → **Không** | 83,79% → **Không** |
| **Query B** (`Q13` không lọc `MaKhoDich`) | 300 → 300 | `Clustered Index Scan` → **`Index Scan`** (quét cả index phụ) | **122 → 67** (**−45,08%**) | **0,10243 → 0,0616894** (**−39,77%**) | 9,00 ms → 8,49 ms (−5,67%) | 0 → 0 ms *(dưới tick ~15 ms)* | Có → **Vẫn có** | 73,22% → **57,74%** |

### Chi tiết từng lượt chạy (từ [bench-IX_PCK_DICH_STATUS.txt](evidence/bench-IX_PCK_DICH_STATUS.txt))
- **Query A (Trước)**: `122 reads` cả 4 lượt; `wall_ms`: `8,34` (warmup), `7,16`, `5,70`, `5,76` (trung vị `5,76`). `EstRows=134,164` vs `ActRows=60`.
- **Query A (Sau)**: `7 reads` cả 4 lượt; `wall_ms`: `4,25` (warmup), `3,81`, `3,84`, `3,57` (trung vị `3,81`). `EstRows=134,164` vs `ActRows=60`.
- **Query B (Trước)**: `122 reads` cả 4 lượt; `wall_ms`: `10,21` (warmup), `7,25`, `9,00`, `9,44` (trung vị `9,00`). `EstRows=300` vs `ActRows=300`.
- **Query B (Sau)**: `67 reads` cả 4 lượt; `wall_ms`: `7,52` (warmup), `8,20`, `8,49`, `8,64` (trung vị `8,49`). `EstRows=300` vs `ActRows=300`.

## 5. Phân tích tác động & hạn chế

1. **Hiệu quả rõ rệt khi truy vấn khớp tiền tố `(MaKhoDich, TrangThai)`**: SQL Server tự chọn `Index Seek` không cần hint, loại sạch `ResidualPredicate`, giảm **94,26% logical reads** (`122 → 7`) và **96,65% SubTreeCost**.
2. **Vì sao `Q13` (Query B) KHÔNG Seek được?** Vì `Q13` chỉ lọc `TrangThai` mà không lọc `MaKhoDich` (cột đầu của khóa). SQL Server vẫn chuyển sang `Index Scan` trên `IX_PCK_DICH_STATUS` vì lá index hẹp hơn (65 trang so với 122 trang clustered), nhưng vẫn đọc toàn bộ 10.000 dòng và cảnh báo `MissingIndex` (57,74%) vẫn còn.
3. **Chi phí đánh đổi**: Tốn thêm **520 KB** dung lượng và chi phí cập nhật B-Tree khi `INSERT`/`UPDATE` cột `TrangThai` (khi phiếu chuyển `NHAP → DANG_CHUYEN → CHO_XU_LY → HOAN_TAT`). Với tần suất chuyển kho thấp hơn bán hàng, chi phí ghi là chấp nhận được.
4. **Giới hạn độ phân giải CPU/Elapsed**: Do toàn bộ bảng 10.000 dòng (~1 MB) nằm gọn trong buffer pool RAM (`physical_reads = 0`), `CPU time` và `elapsed time` của SQL Server đều ghi `0 ms` (dưới ngưỡng tick ~15 ms). Chỉ số ổn định nhất để kết luận hiệu quả là `logical reads`, `SubTreeCost` và toán tử trên `.sqlplan`.

## 6. Minh chứng đính kèm
- Log thô: [bench-IX_PCK_DICH_STATUS.txt](evidence/bench-IX_PCK_DICH_STATUS.txt)
- Execution Plan XML: [pck-before-selective.sqlplan](evidence/pck-before-selective.sqlplan), [pck-after-selective.sqlplan](evidence/pck-after-selective.sqlplan), [pck-before-q13.sqlplan](evidence/pck-before-q13.sqlplan), [pck-after-q13.sqlplan](evidence/pck-after-q13.sqlplan)
