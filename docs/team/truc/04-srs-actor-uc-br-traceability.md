# Rà soát SRS, Actor, UC, BR · Ma trận truy vết nghiệp vụ · Đối chiếu Schema 021

> **Mục đích:** Gom một nơi duy nhất phần đối chiếu SRS v1.0 ↔ Core 021, ma trận truy vết nghiệp vụ và đối chiếu số liệu Schema 021 mà **không** nhân bản các file gốc trong `docs/requirements/`.

## 1. Rà soát tổng quan SRS v1.0 so với Core 021

| Thành phần | SRS v1.0 (`docs/requirements/`) | Đề xuất Core 021 (`16–19` / PDF UC) | Đánh giá & lưu ý |
|---|---:|---:|---|
| **Actor** | 5 (`ACT-01`..`ACT-05`) | 5 (`ACT-01`..`ACT-05`) | Khớp hoàn toàn. Khách hàng & NCC không thao tác trực tiếp phần mềm. |
| **Use Case** | 30 (`UC-01`..`UC-30`) | **18 `CORE`** (`24` UC ánh xạ + `2` kỹ thuật + `4` ngoài Core) | `UC-05` (audit), `UC-06` (backup/restore) chuyển kỹ thuật; `UC-13/14` (ngưỡng/HSD), `UC-25` (trả hàng), `UC-27` (dùng điểm) ngoài Core. |
| **Business Rules** | 40 (`BR-01`..`BR-40`) | **24 `CBR`** (`CBR-01`..`CBR-24`) | Giữ giá chung + temporal (`CBR-04`), tồn không âm (`CBR-06`), chuyển kho bảo toàn (`CBR-12–15`), tích điểm 10.000đ/1 điểm (`CBR-21–22`), danh mục không chu trình (`CBR-23`), phân quyền (`CBR-24`). |
| **Functional Req.** | 36 (`FR-01`..`FR-36`) | Bỏ/tạm hoãn `FR-08/09/24/28`; rút gọn phần lô/FEFO ở `FR-06/07/11/12/14/15/17–20` | Cần giữ chú thích rõ rằng `HANG_HOA.LoaiQuanLyHSD` vẫn còn trong DDL nhưng không chứng minh có FEFO/lô hàng. |
| **Non-Functional Req.** | 15 (`NFR-01`..`NFR-15`) | Giữ toàn bộ (đặc biệt `NFR-04..07` về bảo mật/3 role/`GRANT`–`REVOKE`) | `NFR-07` yêu cầu cả `GRANT` và `REVOKE` — đã bổ sung script kiểm thử riêng (`test_security_roles_grant_revoke.sql`, đang `NOT RUN`). |
| **Data Req.** | 24 (`DR-01`..`DR-24`) | Đề xuất bỏ `DR-06` (lô), `DR-08` (ngưỡng), `DR-22` (trả hàng) | Số bảng vật lý thực tế xem Mục 3 bên dưới. |
| **Permission Rules** | 15 (`PER-01`..`PER-15`) + `TP-01..10` | Giữ `PER-01..11, 13..15` (`PER-12` ngừng nếu bỏ trả hàng) | Phát hiện mâu thuẫn `CORE-16` (`ACT-02/03`: `2` ở PDF vs `1` ở `19-core-permission-matrix.md`). |

### Điểm cần chú ý về quy tắc nghiệp vụ (`BR` / `CBR`)
- `CBR-02` (mỗi chi nhánh 1 kho): DDL chỉ có `UQ_KHO_HANG_MaChiNhanh` (ràng buộc `0..1`); phía ứng dụng/procedure giữ `1..1`.
- `CBR-23` (danh mục không chu trình): ràng buộc `CHECK` chỉ chặn tự trỏ cấp 1, chu trình ≥ 2 cấp phải kiểm tra ở tầng ứng dụng/procedure.
- `CBR-21`–`CBR-22` (tích điểm tự động 1 lần bằng Trigger): `trg_HoaDon_TichDiem` chỉ khai báo `AFTER UPDATE` (nếu `INSERT` thẳng trạng thái `'HOAN_TAT'` thì bỏ qua tích điểm và `Q19` không báo lỗi).

---

## 2. Ma trận truy vết nghiệp vụ (`CORE ↔ UC ↔ FR ↔ BR/CBR ↔ DR ↔ Bảng SQL ↔ Kiểm tra`)

| CORE | Nghiệp vụ | UC nguồn | FR liên quan | BR / CBR | DR | Bảng / Đối tượng SQL chính | Kiểm tra / Truy vấn |
|---|---|---|---|---|---|---|---|
| CORE-01 | Đăng nhập | UC-01 | FR-33 | PER-01 | DR-23 | `TAI_KHOAN`, `VAI_TRO`, `sp_TimTaiKhoanDangNhap` | `TC-01`, `TP-05` |
| CORE-02 | Đăng xuất | UC-02 | FR-33 | PER-01 | DR-23 | Phiên ứng dụng / cookie | `TC-02` |
| CORE-03 | Tài khoản & vai trò | UC-03, UC-04 | FR-34, FR-35 | CBR-24, PER-02/03 | DR-23, DR-24 | `TAI_KHOAN`, `VAI_TRO`, `NHAT_KY_HE_THONG` | `TC-03`, `TC-04`, `TP-08` |
| CORE-04 | Chi nhánh | UC-07 | FR-01, FR-02 | BR-01/02/05, CBR-01/02/05 | DR-01, DR-02 | `CHI_NHANH`, `KHO_HANG` | `TC-07` |
| CORE-05 | Danh mục | UC-08 | FR-03 | CBR-23 | DR-03 | `DANH_MUC` | `TC-08`, `Q07` |
| CORE-06 | Hàng hóa & lịch sử giá | UC-09, UC-10 | FR-04, FR-05 | BR-03/04/05, CBR-03/04/05 | DR-04 | `HANG_HOA`, `HANG_HOA_HISTORY`, `fn_GiaTaiThoiDiem` | `TC-09`, `TC-10`, `TP-01`, `Q06`, `Q16` |
| CORE-07 | Nhà cung cấp | UC-11 | FR-10 | BR-05, CBR-05 | DR-05 | `NHA_CUNG_CAP` | `TC-11` |
| CORE-08 | Tồn & lịch sử kho | UC-12, UC-17 | FR-06, FR-07, FR-13, FR-16 | BR-07, CBR-07 | DR-07, DR-09 | `TON_KHO`, `BIEN_DONG_KHO`, `vw_TonKho` | `TC-12`, `TC-17`, `Q01`, `Q10`, `Q18` |
| CORE-09 | Nhập kho | UC-15 | FR-11, FR-12 | BR-06/13/14, CBR-06/08/09 | DR-10, DR-11 | `PHIEU_NHAP`, `CHI_TIET_PHIEU_NHAP`, `sp_XacNhanPhieuNhap` | `TC-15`, `Q11` |
| CORE-10 | Xuất kho | UC-16 | FR-14, FR-15 | BR-06/13/15–17, CBR-06/08/10/11 | DR-12, DR-13 | `PHIEU_XUAT`, `CHI_TIET_PHIEU_XUAT`, `sp_XacNhanPhieuXuat` | `TC-16`, `TP-02`, `Q12` |
| CORE-11 | Lập phiếu chuyển | UC-18 | FR-17 | BR-18/19, CBR-12/13 | DR-14, DR-15 | `PHIEU_CHUYEN_KHO`, `CHI_TIET_CHUYEN_KHO` | `TC-18`, `Q13` |
| CORE-12 | Xác nhận xuất chuyển | UC-19 | FR-18 | BR-06/17/19/20, CBR-06/11/13 | DR-14, DR-15 | `sp_XuatChuyen`, `TON_KHO`, `BIEN_DONG_KHO` | `TC-19`, `Q13` |
| CORE-13 | Nhận hàng & sai lệch | UC-20, UC-21 | FR-19, FR-20 | BR-21–23, CBR-14/15, PER-10/11 | DR-14–16 | `KIEM_DEM_CHUYEN_KHO`, `CHENH_LECH_CHUYEN_KHO`, `sp_NhanChuyen`, `sp_XuLyChenhLechChuyen` | `TC-20`, `TC-21`, `TP-06`, `Q14` |
| CORE-14 | Lập & thanh toán HĐ | UC-22, UC-23 | FR-21, FR-22, FR-27 | BR-06/24–28/30/31/35, CBR-06/16–19/21/22 | DR-17–19, DR-21 | `HOA_DON`, `CHI_TIET_HOA_DON`, `THANH_TOAN`, `trg_HoaDon_TichDiem` | `TC-22`, `TC-23`, `Q03`, `Q15`, `Q20` |
| CORE-15 | Tra cứu hóa đơn | UC-24 | FR-23 | BR-25, CBR-17, PER-04/05/07 | DR-17–19 | `HOA_DON`, `CHI_TIET_HOA_DON`, `fn_TongTienHoaDon` | `TC-24`, `TP-04` |
| CORE-16 | Khách hàng & điểm | UC-26, UC-28 | FR-25, FR-26, FR-29 | BR-29/33, CBR-20–22, PER-13 | DR-20, DR-21 | `KHACH_HANG`, `LICH_SU_DIEM` | `TC-26`, `TC-28`, `TP-07`, `Q05`, `Q09`, `Q19` |
| CORE-17 | Báo cáo bán hàng | UC-29 | FR-30, FR-32 | PER-04/05 | DR-17–21 | `vw_DoanhThuNgay` | `TC-29`, `TP-03`, `TP-04`, `Q02`, `Q04`, `Q08`, `Q17` |
| CORE-18 | Báo cáo kho | UC-30 | FR-31 | BR-22, CBR-14 | DR-07, DR-09–15 | `vw_TonKho`, `TON_KHO`, `BIEN_DONG_KHO` | `TC-30`, `Q01`, `Q11–14`, `Q18` |
| *(Kỹ thuật)* | Nhật ký / Sao lưu / 3 role | UC-05, UC-06 | FR-35, FR-36 | NFR-04..07, NFR-11, PER-15 | DR-24 | `NHAT_KY_HE_THONG`, `010_security.sql`, `db_admin`/`db_app`/`db_readonly` | `TC-05`, `TC-06`, `TP-09`, `TP-10` |

---

## 3. Đối chiếu số liệu Schema 021 & ERD kỹ thuật 021

> **Nguồn minh chứng đối chiếu:** đọc trực tiếp từ `origin/feature/van:docs/team/van/08-core021-erd-catalog-reconciliation.md` và `origin/feature/van:docs/team/van/evidence/07_erd_vs_catalog_diff.txt` *(chưa chạy lại trên SQL Server ở máy hiện tại — xem `06-test-evidence-and-gaps.md`)*.

| Chỉ tiêu | `001_foundation.sql` (nền trên `main`) | ERD kỹ thuật 021 | Catalog Core 021 đầy đủ | Giải thích chênh lệch |
|---|---:|---:|---:|---|
| **Bảng** | 22 tạo mới *(+`HANG_HOA_HISTORY` = 23)* | **23** | **24** | Catalog thêm bảng kỹ thuật `WebComposeMigration` (theo dõi migration Compose). |
| **Cột / Thuộc tính** | 145 | **144** | **146** | `146 - 2` cột của `WebComposeMigration` = `144` khớp ERD; bản `001` còn cột `LICH_SU_DIEM.LoaiBienDong` (đã bỏ ở migration `021`). |
| **Primary Key (`PK`)** | 22 | **22** | **23** | `WebComposeMigration` có 1 PK tự sinh tên; `HANG_HOA_HISTORY` có **0 PK**. |
| **Foreign Key (`FK`)** | 39 | **39** | **39** | Khớp hoàn toàn (40 cột FK; riêng `FK_BDK_TONKHO` ghép 2 cột; cả 39 FK là `NO_ACTION`). |
| **Unique (`UQ`)** | 10 | 10 | **10** | Khớp hoàn toàn (gồm `UQ_KHACH_HANG_SoDienThoai`). |
| **Filtered Unique Index (`UX`)** | 4 | 4 | **4** | `UX_BDK_BAN/CHUYEN/NHAP/XUAT`. |
| **`CHECK`** | 38 | *(không vẽ)* | **37** | Migration `021_loyalty_normalization.sql` (ở nhánh `feature/luong`) xóa `CK_LSD_LOAI` cùng cột `LoaiBienDong`. |
| **Trigger DML** | 0 *(ở migration sau)* | *(không vẽ)* | **2** | `trg_HoaDon_TichDiem`, `trg_HangHoa_Audit`. |
