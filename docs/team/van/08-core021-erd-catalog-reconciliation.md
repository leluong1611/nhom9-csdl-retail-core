# Đối chiếu 3 lớp: Repo Nhóm 9 (`main`) · ERD 021 · Catalog Core 021

**Phạm vi:** Issue #4 – Bước 2 & 4 (rá soát ERD, DDL, PK, FK, UNIQUE, CHECK và giải thích chênh lệch giữa ERD và catalog đầy đủ).  
**Minh chứng thực tế:** [evidence/07_erd_vs_catalog_diff.txt](evidence/07_erd_vs_catalog_diff.txt) · [evidence/01_schema_metadata_audit.txt](evidence/01_schema_metadata_audit.txt) · [01-schema-audit-report.md](01-schema-audit-report.md).

---

## 1. Bảng đối chiếu tổng thể 3 nguồn

| Chỉ tiêu | `001_foundation.sql` (nền trên `main`/`feature/van`) | ERD kỹ thuật 021 (`00-Tong-the-021.svg` / `ERD-021.md`) | Catalog đầy đủ Core 021 (`RetailCore021_VanTest`, 19 migration) | Lý do chênh lệch |
|---|---:|---:|---:|---|
| Bảng (`is_ms_shipped = 0`) | 22 tạo mới *(+1 `HANG_HOA_HISTORY` tự sinh = 23)* | **23** | **24** | Catalog có thêm bảng kỹ thuật **`WebComposeMigration`** (2 cột, 1 PK, 1 DEFAULT `AppliedAt`). |
| Cột | 145 *(gồm `LICH_SU_DIEM.LoaiBienDong`, chưa có `WebComposeMigration`)* | **144** | **146** | `146 - 2 (WebComposeMigration) = 144` đúng bằng ERD 021. Bản `001` còn cột `LoaiBienDong` (đã bỏ ở migration `021`). |
| Primary Key (`PK`) | 22 | **22** | **23** | `WebComposeMigration` có 1 PK tự sinh tên (`PK__WebCompo__*`); `HANG_HOA_HISTORY` **không có PK**. |
| Foreign Key (`FK`) | 39 | **39** | **39** | Khớp hoàn toàn (40 cột FK; duy nhất `FK_BDK_TONKHO` ghép 2 cột). Cả 39 FK là `NO_ACTION`. |
| Unique Constraint (`UQ`) | 10 | 10 | **10** | Khớp hoàn toàn. |
| Filtered Unique Index (`UX`) | 4 | 4 | **4** | `UX_BDK_BAN/CHUYEN/NHAP/XUAT` (`WHERE ... IS NOT NULL`). |
| `CHECK` constraint | **38** | *(không vẽ trực quan)* | **37** | Migration `021_loyalty_normalization.sql` (ở PR #1 lúc đối chiếu mốc `1d93efd`, đã gộp vào `main` tại `aa24f6f`) xóa `CK_LSD_LOAI` cùng cột `LoaiBienDong`. |
| `DEFAULT` constraint | 22 | *(không vẽ trực quan)* | **22** | Bỏ `DEFAULT` của `LICH_SU_DIEM.LoaiBienDong` ở `021`, nhưng cộng thêm `DEFAULT` của `WebComposeMigration.AppliedAt` nên tổng vẫn là 22. |
| Trigger DML | 0 *(nằm ở migration sau)* | *(không vẽ trực quan)* | **2** | `trg_HoaDon_TichDiem`, `trg_HangHoa_Audit`. |

---

## 2. Lưu ý quan trọng khi kiểm tra trên repo `nhom9-csdl-retail-core`

Sau khi đồng bộ `feature/van` với `origin/main` (`1d93efd`):
- Các tệp migration `001_foundation.sql`, `002_seed_master_data.sql`, `008_business_queries.sql`, `008_views_functions.sql`, `009_benchmark.sql`, `009_indexes.sql`, `011_large_dataset.sql` đã có sẵn trên `main`/`feature/van`.
- Ở thời điểm đồng bộ `1d93efd`, các migration ứng dụng **`014`–`021`** (trong đó có `021_loyalty_normalization.sql`) nằm ở nhánh `origin/feature/luong` (PR #1); từ mốc gộp `aa24f6f` ngày 30/12/2026, đủ 19 migration (`001`–`010`, `013`–`021`) đã có trên `main`.
- Do đó, nếu chạy riêng `001_foundation.sql` trên `main` sẽ nhận được **38 `CHECK` và cột `LICH_SU_DIEM.LoaiBienDong`** (mốc `001`), còn catalog **Core 021** đầy đủ trên DB cô lập `RetailCore021_VanTest` có **37 `CHECK` và không còn `LoaiBienDong`**.

---

## 3. Tóm tắt sai lệch chính giữa ERD 021 và Catalog 021

1. **`WebComposeMigration` (2 cột, 1 PK):** Chỉ là bảng theo dõi migration đã chạy (`Name` kiểu `nvarchar(128)`, `AppliedAt`), không mang nghiệp vụ nên **không** đưa lên ERD 021. Tên PK là hệ thống tự sinh (`PK__WebCompo__*`), sẽ khác hậu tố hex giữa mỗi lần tạo DB (`F-01`).
2. **`HANG_HOA_HISTORY` (10 cột, 0 PK):** Được vẽ trên ERD 23 bảng để minh họa lịch sử giá Temporal (`Q16`), nhưng **không có PK/FK/trigger**. Ràng buộc `PERIOD FOR SYSTEM_TIME` do SQL Server quản lý, không phải FK đồ họa.
3. **Lực lượng `CHI_NHANH – KHO_HANG` (`0..1` vs `1..1`):** DDL chỉ có `UQ_KHO_HANG_MaChiNhanh` (chặn tối đa 1 kho), nên thực tế là `0..1`; quy tắc `1..1` (`CBR-02`) do thủ tục/ứng dụng giữ (`EC-04`).
4. **Ràng buộc không hiển thị trên ERD:** 37 `CHECK` (đáng chú ý `CK_BDK_NGUON` XOR, `CK_PCK_KHO`, `CK_DANHMUC_CHA` chỉ chặn tự trỏ cấp 1 — không chặn chu trình 2+ cấp như `Q07-EC1`/`EC-01`), `NO ACTION` trên 39 FK, và cơ chế phối hợp `UX_BDK_CHUYEN` + `CK_BDK_CHIEU` đằng sau chú thích `"02 có tối đa 2 biến động chuyển"`.
5. **Trung thực môi trường:** Kiểm thử live trên `.\SQLEXPRESS01` / `RetailCore021_VanTest` chạy **SQL Server 2019 Express (`15.0.2000.5`)**, **không phải** SQL Server 2022 Developer (`MajorVersion = 16`). Mọi kiểm tra đều cô lập, không chạm DB demo hay sửa migration.
