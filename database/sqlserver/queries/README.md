# 20 truy vấn SQL Server · Nhóm 9

Chọn mã câu để xem SQL. Chạy từng tệp trên cơ sở dữ liệu Retail Core đã có đủ bảng, view và hàm. [Bản tổng hợp](../migrations/008_business_queries.sql) dùng cho quy trình cài đặt.

[Phân công công việc nhóm 9](../../../PHAN-CONG.md)

| Mã | Nội dung | Phụ trách ôn tập |
|---|---|---|
| [Q01](Q01_Ton_kho_tung_mat_hang_theo_kho.sql) | Tồn kho từng mặt hàng theo kho | Vân |
| [Q02](Q02_Doanh_thu_ngay_theo_chi_nhanh.sql) | Doanh thu ngày theo chi nhánh | Mạnh |
| [Q03](Q03_Hang_chua_co_hoa_don_hoan_tat.sql) | Hàng chưa có hóa đơn hoàn tất | Trúc |
| [Q04](Q04_Tong_doanh_thu_theo_chi_nhanh.sql) | Tổng doanh thu theo chi nhánh | Lượng |
| [Q05](Q05_Khach_hang_co_diem_tich_luy.sql) | Khách hàng có điểm tích lũy | Trúc |
| [Q06](Q06_Hang_co_gia_cao_hon_trung_binh_danh_muc.sql) | Hàng có giá cao hơn trung bình danh mục | Vân |
| [Q07](Q07_Cay_danh_muc_hang_hoa.sql) | Cây danh mục hàng hóa | Vân |
| [Q08](Q08_Xep_hang_hang_ban_chay.sql) | Xếp hạng hàng bán chạy | Mạnh |
| [Q09](Q09_Khach_chua_co_hoa_don_hoan_tat.sql) | Khách chưa có hóa đơn hoàn tất | Trúc |
| [Q10](Q10_Hang_con_o_tat_ca_kho_dang_hoat_dong.sql) | Hàng còn ở tất cả kho đang hoạt động | Mạnh |
| [Q11](Q11_Tong_so_luong_nhap_theo_kho.sql) | Tổng số lượng nhập theo kho | Hương |
| [Q12](Q12_Tong_so_luong_xuat_theo_kho.sql) | Tổng số lượng xuất theo kho | Hương |
| [Q13](Q13_Phieu_dang_chuyen_hoac_cho_xu_ly.sql) | Phiếu đang chuyển hoặc chờ xử lý | Hương |
| [Q14](Q14_Chenh_lech_khi_chuyen_kho.sql) | Chênh lệch khi chuyển kho | Hương |
| [Q15](Q15_Tong_tien_tung_hoa_don.sql) | Tổng tiền từng hóa đơn | Lượng |
| [Q16](Q16_Lich_su_gia_mat_hang_HH001.sql) | Lịch sử giá mặt hàng HH001 | Vân |
| [Q17](Q17_Doanh_thu_luy_ke_theo_chi_nhanh.sql) | Doanh thu lũy kế theo chi nhánh | Lượng |
| [Q18](Q18_Doi_soat_ton_kho_voi_so_bien_dong.sql) | Đối soát tồn kho với sổ biến động | Mạnh |
| [Q19](Q19_Doi_soat_diem_voi_lich_su_tich_diem.sql) | Đối soát điểm với lịch sử tích điểm | Trúc |
| [Q20](Q20_Thong_ke_theo_phuong_thuc_thanh_toan.sql) | Thống kê theo phương thức thanh toán | Lượng |

Q10 yêu cầu ít nhất một kho đang hoạt động. Q18 giả định tồn đầu bằng 0. Q18 và Q19 chỉ liệt kê các dòng lệch.
