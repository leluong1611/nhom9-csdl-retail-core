# Phân công bàn giao · DT02 · Nhóm 9

## Trách nhiệm chính và hỗ trợ

| Mã | Thành viên | Vai trò | Phụ trách chính | Hỗ trợ |
|---|---|---|---|---|
| TV1 | Lượng | Trưởng nhóm, phát triển web | GitHub, ASP.NET Core MVC, EF Core, API, giao diện và Docker Compose | Kiểm thử tích hợp, Testcontainers và demo |
| TV2 | Trúc | Phân tích nghiệp vụ và bảo mật | SRS, 18 Use Case, 24 quy tắc dự thảo và phân quyền CSDL | Đối chiếu quyền trên ứng dụng |
| TV3 | Vân | Thiết kế CSDL | ERD, lược đồ quan hệ, 3NF, từ điển dữ liệu, DDL và dữ liệu mẫu | Tổng hợp và biên tập báo cáo |
| TV4 | Mạnh | Truy vấn và hiệu năng | 20 truy vấn, View, Function, Index và phân tích kế hoạch thực thi | Kiểm thử truy vấn, đối soát dữ liệu |
| TV5 | Hương | Lập trình và quản trị CSDL | Stored Procedure, Trigger, giao dịch, xử lý đồng thời, sao lưu và phục hồi | Kiểm tra toàn vẹn dữ liệu sau phục hồi |

## Ôn tập và kiểm tra chéo

|Thành viên|Phạm vi|Truy vấn ôn tập|Tự chứng minh 3NF|Review bởi|
|---|---|---|---|---|
|Lượng|Web, Docker, kiểm thử và tích hợp|Q04, Q15, Q17, Q20|HOA_DON|Vân|
|Trúc|SRS, Use Case, bảo mật và phân quyền|Q03, Q05, Q09, Q19|KHACH_HANG|Lượng|
|Vân|ERD, DDL, dữ liệu mẫu và kiểm định|Q01, Q06, Q07, Q16|HANG_HOA|Hương|
|Mạnh|Truy vấn, View, Function và hiệu năng|Q02, Q08, Q10, Q18|CHI_TIET_HOA_DON|Trúc|
|Hương|Procedure, Trigger, giao dịch và phục hồi|Q11, Q12, Q13, Q14|TON_KHO|Mạnh|

## Nguồn và giới hạn

Đây là đợt nhập lại sản phẩm đã tổng hợp. Xem [lịch sử gốc](https://github.com/leluong1611/multi-branch-retail-management), [Core 021](https://github.com/leluong1611/multi-branch-retail-management/tree/e5811f09218dc1645f87d296d4a31317856f033c), [PR 11](https://github.com/leluong1611/multi-branch-retail-management/pull/11) và [PR 12](https://github.com/leluong1611/multi-branch-retail-management/pull/12). Các nhánh mới ghi người bàn giao. Tác giả ban đầu cần đối chiếu hồ sơ, không suy ra từ tên nhánh. Bảng trên phân công ôn tập và kiểm tra, chưa xác nhận tác giả hay kết quả cá nhân. Chi tiết nguồn từng tệp trong docs/nguon.

Mỗi thành viên dùng tài khoản riêng, gửi PR vào main và chờ ít nhất một bạn khác review. Không thay đổi migration, DB demo, tag hoặc lịch sử cũ. Gói Mạnh giữ tệp truy vấn chung nguyên trạng. Tệp ôn SQL của mỗi người là trích dẫn để học. ERD và chuẩn hóa do nhóm tự thực hiện. Khai báo công cụ AI trong phụ lục, bao gồm hỗ trợ đóng gói và đối chiếu. Giữ các trạng thái học thuật còn mở. Tài liệu cũ mô tả thời điểm trước khi phân công lại.
