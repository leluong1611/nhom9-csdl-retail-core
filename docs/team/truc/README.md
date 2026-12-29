# Hồ sơ cá nhân · Trúc (`TV2`) · SRS, Use Case, Bảo mật & Phân quyền

> **Vai trò:** Phân tích nghiệp vụ và bảo mật (phụ trách chính: SRS, 18 Use Case, 24 quy tắc dự thảo và phân quyền CSDL; hỗ trợ: đối chiếu quyền trên ứng dụng).  
> **Truy vấn ôn tập:** `Q03`, `Q05`, `Q09`, `Q19` · **Bảng tự chứng minh 3NF:** `KHACH_HANG` · **Review chéo dự kiến:** Lượng (review bài Trúc); Trúc review bài Mạnh (`CHI_TIET_HOA_DON`, `Q02/Q08/Q10/Q18`).

## 1. Mục lục tài liệu trong `docs/team/truc/`

| Tệp | Nội dung |
|---|---|
| [README.md](README.md) | Tổng quan phạm vi, đính chính bối cảnh cũ vs DT02 hiện tại, khai báo AI hỗ trợ và checklist hoàn tất PR |
| [01-usecase-permission-review.md](01-usecase-permission-review.md) | Đối chiếu 18 Use Case Core với quyền từng vai trò, xử lý mâu thuẫn `CORE-16`, giải trình bảo mật SQL Server vs PostgreSQL, ca được phép / bị từ chối |
| [02-q03-q05-q09-q19-guide.md](02-q03-q05-q09-q19-guide.md) | Khung giải thích `Q03`, `Q05`, `Q09`, `Q19` (mục tiêu, bảng, điều kiện, kết quả dự kiến, ca biên) và làm rõ trạng thái file log 0 byte |
| [03-khach-hang-3nf-worksheet.md](03-khach-hang-3nf-worksheet.md) | Khung tự chứng minh 3NF bảng `KHACH_HANG` (FD, bao đóng, khóa ứng viên, 1NF/2NF/3NF, giả định nghiệp vụ) |

Script kiểm thử bảo mật SQL Server bổ sung (chạy trên DB cô lập, không sửa migration gốc):
- [test_security_roles_grant_revoke.sql](../../../database/sqlserver/tests/truc/test_security_roles_grant_revoke.sql)

## 2. Nguồn gốc & đính chính bối cảnh tài liệu cũ

Gói 38 tệp gốc + bảng kê [Truc.tsv](../../nguon/Truc.tsv) được bàn giao từ kho tổng hợp `leluong1611/multi-branch-retail-management` (SHA-256 và Git blob trong `Truc.tsv` khớp 38/38 tệp; **không** sửa đổi nội dung byte gốc của các tệp trong bảng kê). Khi đọc tài liệu gốc, cần lưu ý các điểm bối cảnh đã thay đổi so với DT02 hiện tại:

| Nội dung ghi trong tài liệu gốc | Thực tế DT02 / Nhóm 9 hiện tại |
|---|---|
| `SRS-v1.0.md`, `00-decisions.md`, `15-review-checklist.md` ghi *"Một sinh viên thực hiện toàn bộ năm nhóm công việc"* và *"chờ review PR #8"* | Đồ án thực hiện theo **Nhóm 9 (5 thành viên)** trên repo `nhom9-csdl-retail-core`, mỗi người một nhánh `feature/*` |
| `SRS-v1.0.md` và `00-decisions.md` ghi *"PostgreSQL 17 cho môi trường phát triển hiện tại; Backend, Frontend và ORM chưa chốt"* | Stack DT02 hiện hành là **SQL Server 2022 + ASP.NET Core MVC + EF Core + Docker Compose** |
| Các tệp `database/migrations/013_add_least_privilege.psql`, `database/security/013_*.sql`, `database/checks/security_permissions_*` | Là thiết kế & kiểm thử bảo mật cho **PostgreSQL 17 (hồ sơ nền cũ)**, không chạy trực tiếp trên SQL Server 2022 |
| `docs/report/k75/08-srs-core-gap-analysis.md` và một số tài liệu cũ trỏ link tới `08-use-case-list.md`, `09-use-case-specifications.md`, `20-core-use-case-specifications.md`, `k75/README.md`, `Retail_Core_ERD_DBeaver.webp`, `Retail-Core-DT02.pdf`, `src/Retail.Web/...` | Các tệp này nằm ở repo gốc `multi-branch-retail-management` hoặc nhánh khác chưa merge vào `feature/truc`, nên link cục bộ trên nhánh hiện tại chưa mở được |
| `Prompt-Truc.txt` bị đưa nhầm ở commit `b6672c5` | Đã xóa khỏi nhánh để giữ đúng danh sách sạch không chứa file hướng dẫn |

## 3. Khai báo công cụ AI hỗ trợ

- AI hỗ trợ rà soát đối chiếu danh mục tệp theo `Truc.tsv`, phát hiện lệch ma trận quyền `CORE-16`, phát hiện các file evidence 0 byte (`Q03.txt`, `Q09.txt`, `Q19.txt`), soạn khung tài liệu rà soát (`docs/team/truc/*.md`) và khung script kiểm thử SQL Server `GRANT`/`REVOKE`.
- Trúc cần **tự rà soát, tự chạy kiểm thử thực tế trên SQL Server cô lập, tự điền kết quả/log thật và tự giải thích được** toàn bộ nội dung `KHACH_HANG` 3NF, `Q03/Q05/Q09/Q19`, 18 UC và phân quyền trước khi bảo vệ.

## 4. Checklist trước khi gửi / merge PR vào `main`

- [x] Xóa `Prompt-Truc.txt` khỏi nhánh
- [x] Tạo bộ khung `docs/team/truc/` (4 tệp)
- [x] Tạo script `database/sqlserver/tests/truc/test_security_roles_grant_revoke.sql` (không sửa migration gốc)
- [ ] Chạy `test_security_roles_grant_revoke.sql` trên SQL Server cô lập và lưu log thực tế vào `docs/team/truc/evidence/`
- [ ] Chạy lại `Q03`, `Q05`, `Q09`, `Q19` trên SQL Server cô lập và cập nhật log thực tế (làm rõ `Q03`, `Q09`, `Q19` rỗng do 0 dòng hay chưa chạy)
- [ ] Trúc rà soát & tự xác nhận bảng `KHACH_HANG` 3NF trong `03-khach-hang-3nf-worksheet.md`
- [ ] Trúc bổ sung bằng chứng 1 ca được phép + 1 ca bị từ chối thực tế (trên DB hoặc web) vào `01-usecase-permission-review.md`
- [ ] Chụp/ghi nhận đính chính `CORE-16` (`ACT-02/03 = 2` chỉ xem) khi đồng bộ lại tài liệu chung nhóm
- [ ] Review chéo bài của Mạnh (`CHI_TIET_HOA_DON`, `Q02/Q08/Q10/Q18`) trên GitHub
