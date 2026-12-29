# Phân công công việc · Nhóm 9 · DT02

Mỗi thành viên phụ trách một mảng, chuẩn bị bốn truy vấn và tự chứng minh 3NF cho một bảng. Bấm vào mã câu để mở SQL. Cột cuối ghi người được phân công kiểm tra chéo.

| Thành viên | Công việc | SQL vấn đáp | Bảng 3NF | Người review |
|---|---|---|---|---|
|Lượng|Web, Docker, kiểm thử và tích hợp|[Q04](database/sqlserver/queries/Q04_Tong_doanh_thu_theo_chi_nhanh.sql), [Q15](database/sqlserver/queries/Q15_Tong_tien_tung_hoa_don.sql), [Q17](database/sqlserver/queries/Q17_Doanh_thu_luy_ke_theo_chi_nhanh.sql), [Q20](database/sqlserver/queries/Q20_Thong_ke_theo_phuong_thuc_thanh_toan.sql)|HOA_DON|Vân|
|Trúc|SRS, Use Case, bảo mật và phân quyền|[Q03](database/sqlserver/queries/Q03_Hang_chua_co_hoa_don_hoan_tat.sql), [Q05](database/sqlserver/queries/Q05_Khach_hang_co_diem_tich_luy.sql), [Q09](database/sqlserver/queries/Q09_Khach_chua_co_hoa_don_hoan_tat.sql), [Q19](database/sqlserver/queries/Q19_Doi_soat_diem_voi_lich_su_tich_diem.sql)|KHACH_HANG|Lượng|
|Vân|ERD, DDL, dữ liệu mẫu và kiểm định|[Q01](database/sqlserver/queries/Q01_Ton_kho_tung_mat_hang_theo_kho.sql), [Q06](database/sqlserver/queries/Q06_Hang_co_gia_cao_hon_trung_binh_danh_muc.sql), [Q07](database/sqlserver/queries/Q07_Cay_danh_muc_hang_hoa.sql), [Q16](database/sqlserver/queries/Q16_Lich_su_gia_mat_hang_HH001.sql)|HANG_HOA|Hương|
|Mạnh|Truy vấn, View, Function và hiệu năng|[Q02](database/sqlserver/queries/Q02_Doanh_thu_ngay_theo_chi_nhanh.sql), [Q08](database/sqlserver/queries/Q08_Xep_hang_hang_ban_chay.sql), [Q10](database/sqlserver/queries/Q10_Hang_con_o_tat_ca_kho_dang_hoat_dong.sql), [Q18](database/sqlserver/queries/Q18_Doi_soat_ton_kho_voi_so_bien_dong.sql)|CHI_TIET_HOA_DON|Trúc|
|Hương|Procedure, Trigger, giao dịch và phục hồi|[Q11](database/sqlserver/queries/Q11_Tong_so_luong_nhap_theo_kho.sql), [Q12](database/sqlserver/queries/Q12_Tong_so_luong_xuat_theo_kho.sql), [Q13](database/sqlserver/queries/Q13_Phieu_dang_chuyen_hoac_cho_xu_ly.sql), [Q14](database/sqlserver/queries/Q14_Chenh_lech_khi_chuyen_kho.sql)|TON_KHO|Mạnh|

## Sản phẩm cần kiểm tra

- **Lượng** kiểm tra giao diện, cấu hình Docker và tích hợp các phần. Ghi lại cách chạy, kết quả kiểm thử và lỗi còn mở.
- **Trúc** đối chiếu 18 Use Case với yêu cầu và quyền của từng vai trò. Chuẩn bị một ca được phép và một ca bị từ chối.
- **Vân** đối chiếu ERD với DDL, khóa và ràng buộc. Kiểm tra dữ liệu mẫu và giải thích cách xử lý dữ liệu sai.
- **Mạnh** rà soát truy vấn, View và Function. Giải thích kế hoạch thực thi trước và sau khi thêm chỉ mục, phân biệt kết quả Q18 không có dòng lệch với thiếu nhật ký chạy.
- **Hương** kiểm tra Procedure, Trigger và giao dịch. Chuẩn bị tình huống tranh chấp tồn kho, rollback và minh chứng sao lưu, phục hồi.

## Bàn giao và vấn đáp

1. Dùng tài khoản cá nhân và nhánh riêng. Ghi rõ tệp bàn giao, thay đổi mới và minh chứng trong PR. Người review ghi nhận kết quả trên GitHub.
2. Với từng truy vấn, trình bày mục tiêu, bảng liên quan, điều kiện, kết quả dự kiến và một ca biên. Mỗi người cần giải thích được phần SQL mình commit.
3. Với bảng 3NF, xác định phụ thuộc hàm, tính bao đóng, tìm khóa ứng viên và kiểm tra từng dạng chuẩn. Ghi rõ giả định nghiệp vụ và phần có AI hỗ trợ.

Đây là phân công trách nhiệm và ôn tập. Việc xác nhận tác giả và kết quả cá nhân dựa trên minh chứng thực tế.

[Xem danh sách 20 câu theo thứ tự](database/sqlserver/queries/README.md)
