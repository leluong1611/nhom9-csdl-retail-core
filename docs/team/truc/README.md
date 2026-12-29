# Hồ sơ cá nhân · Trúc (`TV2`) · SRS, Use Case, Bảo mật & Phân quyền

> **Liên kết:** **Issue #6** (`Trúc – SRS, Use Case, bảo mật và phân quyền`) · **PR #11** (`feature/truc`) · Review chéo dự kiến: **Lượng** review bài Trúc; **Trúc** review bài Mạnh (**PR #8** — `CHI_TIET_HOA_DON`, `Q02/Q08/Q10/Q18`).  
> **Vai trò:** Phân tích nghiệp vụ và bảo mật (phụ trách chính: SRS, 18 Use Case, 24 quy tắc dự thảo và phân quyền CSDL; hỗ trợ: đối chiếu quyền trên ứng dụng).  
> **Truy vấn ôn tập:** `Q03`, `Q05`, `Q09`, `Q19` · **Bảng tự chứng minh 3NF:** `KHACH_HANG`.

## 1. Mục lục tài liệu trong `docs/team/truc/`

| Tệp | Nội dung |
|---|---|
| [README.md](README.md) | Tổng quan phạm vi, đính chính bối cảnh cũ vs DT02 hiện tại, khai báo AI hỗ trợ và checklist hoàn tất PR #11 / Issue #6 |
| [01-usecase-permission-review.md](01-usecase-permission-review.md) | Đối chiếu 18 Use Case Core với quyền từng vai trò, xử lý mâu thuẫn `CORE-16`, giải trình bảo mật SQL Server vs PostgreSQL, ca được phép / bị từ chối |
| [02-q03-q05-q09-q19-guide.md](02-q03-q05-q09-q19-guide.md) | Hướng dẫn chuẩn `Q03`, `Q05`, `Q09`, `Q19` (SQL định dạng rõ, mục tiêu, bảng, điều kiện, kết quả dự kiến, ca biên, điểm mù `Q19`) |
| [03-khach-hang-3nf-worksheet.md](03-khach-hang-3nf-worksheet.md) | Phiếu hướng dẫn tự chứng minh 3NF bảng `KHACH_HANG` (PK/FK/UNIQUE/CHECK, FD, bao đóng, khóa ứng viên, 1NF/2NF/3NF/BCNF) |
| [04-srs-actor-uc-br-traceability.md](04-srs-actor-uc-br-traceability.md) | Rà soát SRS v1.0, Actor, UC, BR/CBR, **ma trận truy vết nghiệp vụ** và đối chiếu số liệu **Schema 021** (24 bảng / 146 cột / 23 PK / 39 FK vs ERD 23 bảng / 144 thuộc tính) |
| [05-defense-qa.md](05-defense-qa.md) | Bộ câu hỏi vấn đáp kèm gợi ý trả lời ngắn gọn, bám sát mã nguồn và dữ liệu thực tế |
| [06-test-evidence-and-gaps.md](06-test-evidence-and-gaps.md) | Tổng hợp minh chứng kiểm thử (`PASS`/`FAIL`/`NOT RUN`), kết quả kiểm tra `git diff`/liên kết/secrets và danh sách việc còn tồn tại |

Script kiểm thử bảo mật SQL Server bổ sung (chạy trên DB cô lập, không sửa migration gốc):
- [test_security_roles_grant_revoke.sql](../../../database/sqlserver/tests/truc/test_security_roles_grant_revoke.sql)

## 2. Nguồn gốc & đính chính bối cảnh tài liệu cũ

Gói 38 tệp gốc + bảng kê [Truc.tsv](../../nguon/Truc.tsv) được bàn giao từ kho tổng hợp `leluong1611/multi-branch-retail-management` (Git blob trong `Truc.tsv` khớp 38/38 tệp; **không** sửa đổi nội dung byte gốc của các tệp trong bảng kê). Các điểm bối cảnh cũ đã khác DT02 hiện tại:

| Nội dung ghi trong tài liệu gốc | Thực tế DT02 / Nhóm 9 hiện tại |
|---|---|
| `SRS-v1.0.md`, `00-decisions.md`, `15-review-checklist.md` ghi *"Một sinh viên thực hiện toàn bộ năm nhóm công việc"* và *"chờ review PR #8"* | Đồ án thực hiện theo **Nhóm 9 (5 thành viên)** trên repo `nhom9-csdl-retail-core`; nhánh cá nhân của Trúc là **`feature/truc` (PR #11, Issue #6)**. *(Lưu ý: trên repo mới, **PR #8** là PR của Mạnh.)* |
| `SRS-v1.0.md` và `00-decisions.md` ghi *"PostgreSQL 17 cho môi trường phát triển hiện tại; Backend, Frontend và ORM chưa chốt"* | Stack DT02 hiện hành là **SQL Server 2022 + ASP.NET Core MVC + EF Core + Docker Compose** |
| Các tệp `database/migrations/013_add_least_privilege.psql`, `database/security/013_*.sql`, `database/checks/security_permissions_*` | Là thiết kế & kiểm thử bảo mật cho **PostgreSQL 17 (hồ sơ nền cũ)**, không chạy trực tiếp trên SQL Server 2022 |
| Một số tài liệu trỏ link tới `08-use-case-list.md`, `09-use-case-specifications.md`, `20-core-use-case-specifications.md`, `k75/README.md`, `Retail_Core_ERD_DBeaver.webp`, `Retail-Core-DT02.pdf`, `src/Retail.Web/...` | Nằm ở repo gốc hoặc nhánh khác chưa merge vào `feature/truc`, nên link cục bộ chưa mở được |
| `Prompt-Truc.txt` bị đưa nhầm ở commit `b6672c5` | Đã xóa ở commit `41480cf` |

## 3. Khai báo công cụ AI hỗ trợ

- AI hỗ trợ đối chiếu `Truc.tsv`, rà soát GitHub Issue #6 / PR #11 / PR #8, phát hiện lệch `CORE-16`, phát hiện file evidence 0 byte (`Q03.txt`, `Q09.txt`, `Q19.txt`), soạn khung tài liệu `docs/team/truc/*.md` và khung script `test_security_roles_grant_revoke.sql`.
- Trúc cần **tự rà soát, tự chạy kiểm thử thực tế trên SQL Server cô lập, tự điền phần trống/log thật và tự xác nhận** nội dung học thuật trước khi bảo vệ.

## 4. Checklist theo Issue #6

- [x] Xóa `Prompt-Truc.txt` khỏi nhánh (`41480cf`)
- [x] Hoàn thiện bộ tài liệu rà soát `docs/team/truc/` (7 tệp) không trùng lặp file gốc
- [x] Tạo script `database/sqlserver/tests/truc/test_security_roles_grant_revoke.sql` (không sửa migration gốc)
- [ ] Chạy `test_security_roles_grant_revoke.sql` trên SQL Server cô lập và lưu log thực tế (`NOT RUN` — môi trường hiện tại không có instance SQL Server khả dụng)
- [ ] Chạy lại `Q03`, `Q05`, `Q09`, `Q19` trên SQL Server cô lập và lưu log (làm rõ `Q03.txt`, `Q09.txt`, `Q19.txt` 0 byte)
- [ ] Trúc tự hoàn thiện & xác nhận phiếu 3NF bảng `KHACH_HANG`
- [ ] Bổ sung bằng chứng thực tế 1 ca được phép + 1 ca bị từ chối (DB hoặc ứng dụng web)
- [ ] Trúc xác nhận & gửi nhận xét review chéo trên **PR #8** của Mạnh
- [ ] Ghi nhận phản hồi của Lượng trên **PR #11** và xử lý điểm cần sửa
