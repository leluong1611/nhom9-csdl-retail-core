# Câu hỏi vấn đáp & Gợi ý trả lời · Trúc (`TV2`)

> **Cách dùng:** Đọc hiểu và tự diễn đạt lại bằng lời của mình trước khi bảo vệ. Các câu hỏi bám sát đúng schema Core `021`, `010_security.sql`, `013_web_authentication.sql`, `Q03/Q05/Q09/Q19` và bảng `KHACH_HANG`.

## 1. SRS, Use Case & Phân quyền nghiệp vụ

1. **Vì sao SRS v1.0 có 30 UC nhưng hồ sơ Core 021 chỉ có 18 `CORE`?**  
   - *Gợi ý:* 24 UC nghiệp vụ cốt lõi được gom thành 18 `CORE` (ví dụ `UC-03+04 → CORE-03`, `UC-09+10 → CORE-06`, `UC-22+23 → CORE-14`). `UC-05` (audit) và `UC-06` (backup/restore) chuyển thành yêu cầu kỹ thuật; 4 UC (`UC-13/14` định mức/cảnh báo HSD, `UC-25` trả hàng, `UC-27` tiêu điểm) nằm ngoài phạm vi trình diễn Core.
2. **Tại sao phát hiện mâu thuẫn ở `CORE-16` và nên thống nhất theo hướng nào?**  
   - *Gợi ý:* Do gộp `UC-26` (`ACT-02/03 = 2`, chỉ xem hồ sơ) với `UC-28` (`ACT-02/03 = 1`, tra cứu điểm). PDF Use Case và ghi chú dòng 30 của `19-core-permission-matrix.md` đều khẳng định `ACT-02/03` chỉ xem → nên chuẩn hóa **`0/2/2/0/1`** và ghi chú rõ *chỉ xem hồ sơ khách & tra cứu điểm, không thêm/sửa hay chỉnh điểm*.
3. **Nhân viên bán hàng (`ACT-05`) được xem tồn kho không? Khác gì nhân viên kho (`ACT-04`)?**  
   - *Gợi ý:* `ACT-05` chỉ xem **tồn có thể bán** phục vụ lập hóa đơn; không được xem lịch sử nhập/xuất hay giá nhập. `ACT-04` xem và thao tác nhập/xuất/chuyển tại kho chi nhánh mình.
4. **Trong chuyển kho (`CORE-13`), vai trò nào xác nhận nhận hàng, vai trò nào duyệt hao hụt?**  
   - *Gợi ý:* `ACT-04` (nhân viên kho nhận) xác nhận nhận hàng và ghi nhận sai lệch; `ACT-03` (quản lý chi nhánh nhận) duyệt hao hụt có lý do sau khi đối chiếu với chi nhánh gửi (`PER-11`, `TP-06`).

## 2. Bảo mật & 3 role CSDL (`db_admin`, `db_app`, `db_readonly`)

5. **Vì sao phải tách 3 role CSDL mà không dùng tài khoản `sa`/`dbo` cho ứng dụng web?**  
   - *Gợi ý:* Áp dụng nguyên tắc **đặc quyền tối thiểu** (*least privilege*, `NFR-07`). Nếu web bị lỗi SQL Injection hoặc lộ cấu hình, `db_app` không có quyền `DROP TABLE` (`TP-10`) hay đọc trực tiếp bảng gốc (`TON_KHO`, `TAI_KHOAN`). `db_readonly` chỉ đọc view công khai `vw_DanhMucCongKhai` và bị chặn `DELETE` (`TP-09`).
6. **Phân biệt `REVOKE` và `DENY` trên SQL Server — đặc biệt với `db_admin`?**  
   - *Gợi ý:* `REVOKE` xóa quyền đã `GRANT`/`DENY` trực tiếp trước đó: với `db_app` và `db_readonly`, sau `REVOKE SELECT` trên bảng thử sẽ bị lỗi **`229`** ngay. Riêng `db_admin` được gán `CONTROL ON DATABASE` (`010_security.sql`), nên `REVOKE SELECT` mức bảng **không** chặn được quyền kế thừa từ cấp DB; chỉ **`DENY SELECT`** mới ghi đè và trả lỗi `229`.
7. **Tại sao `dbo.sp_TimTaiKhoanDangNhap` (`013_web_authentication.sql`) lại trả `MatKhauHash` cho `db_app`? Có an toàn không?**  
   - *Gợi ý:* Ứng dụng ASP.NET Core MVC cần hash để xác minh mật khẩu bằng bcrypt/Argon2 ở backend (không gửi mật khẩu thô xuống SQL). Giảm thiểu rủi ro: `db_app` **không** được `SELECT` trực tiếp `dbo.TAI_KHOAN`, chỉ gọi procedure có tham số `@TenDangNhap` (chống SQL Injection — `NFR-06`). So với PostgreSQL `retail_api` (ẩn `MatKhauHash` hoàn toàn), đây là điểm đánh đổi kiến trúc có kiểm soát.
8. **Nếu ứng dụng chỉ ẩn nút trên giao diện Razor mà không kiểm tra quyền ở Controller/DB thì vi phạm quy tắc nào?**  
   - *Gợi ý:* Vi phạm **`PER-14`** (*Backend kiểm tra quyền, không chỉ ẩn nút*) và `TP-08` (gọi API/URL trực tiếp ngoài quyền phải bị từ chối).

## 3. Bốn truy vấn ôn tập (`Q03`, `Q05`, `Q09`, `Q19`)

9. **Trong `Q03`, vì sao phải đặt `a.TrangThai = 'HOAN_TAT'` trong `ON` thay vì `WHERE`?**  
   - *Gợi ý:* Đặt ở `WHERE` sẽ lọc bỏ các dòng `NULL` sinh ra từ `LEFT JOIN`, biến phép nối thành `INNER JOIN` và làm mất mọi mặt hàng chưa bán hoặc chỉ nằm trong hóa đơn `NHAP`/`HUY`.
10. **Trong `Q03`, tại sao dùng `COUNT(a.MaHoaDon) = 0` thay vì `COUNT(*) = 0` hoặc `COUNT(d.MaHangHoa) = 0`?**  
    - *Gợi ý:* `COUNT(*)` đếm cả dòng có `NULL` nên luôn ≥ 1 sau `LEFT JOIN`. `COUNT(d.MaHangHoa)` sẽ sai nếu mặt hàng chỉ xuất hiện ở hóa đơn `NHAP`/`HUY` (có dòng `CHI_TIET_HOA_DON` nhưng không khớp `HOA_DON` hoàn tất).
11. **Trong `Q09`, vì sao dùng `NOT EXISTS` thay vì `NOT IN`?**  
    - *Gợi ý:* Hóa đơn khách vãng lai có `HOA_DON.MaKhachHang IS NULL`. Nếu tồn tại dù chỉ 1 giá trị `NULL` trong subquery, `NOT IN` trả kết quả rỗng (UNKNOWN), còn `NOT EXISTS` vẫn chính xác.
12. **Trong `Q19`, tại sao phải có cả `LEFT JOIN`, `COALESCE(..., 0)` và `CONVERT(bigint, ...)`?**  
    - *Gợi ý:* `LEFT JOIN` giữ lại cả khách chưa có dòng `LICH_SU_DIEM` nào; `COALESCE(..., 0)` tránh `SoDiemHienCo <> NULL` trả UNKNOWN (bỏ sót lỗi khách có điểm khống); `CONVERT(bigint, ...)` phòng tràn số `int` khi cộng dồn.
13. **Kết quả `Q19` trả 0 dòng đã đủ kết luận dữ liệu đúng chưa? Điểm mù của `Q19` là gì?**  
    - *Gợi ý:* Chỉ đủ kết luận *"khớp giữa `KHACH_HANG` và `LICH_SU_DIEM`"* khi có log chạy chứng minh (không nhầm với file `Q19.txt` 0 byte chưa rõ nguồn). Điểm mù thật: `trg_HoaDon_TichDiem` chỉ là `AFTER UPDATE`, nên nếu có hóa đơn ≥ 10.000đ `INSERT` thẳng trạng thái `'HOAN_TAT'`, cả `SoDiemHienCo` và `LICH_SU_DIEM` đều thiếu → `0 = 0`, `Q19` không báo lỗi.

## 4. Chuẩn hóa 3NF bảng `KHACH_HANG`

14. **`KHACH_HANG` có những khóa ứng viên nào? Vì sao chọn `MaKhachHang` làm PK?**  
    - *Gợi ý:* Có 2 khóa ứng viên đơn: `MaKhachHang` (`PK`) và `SoDienThoai` (`UNIQUE` theo `BR-29`). Chọn `MaKhachHang` vì là mã nhân tạo bất biến; nếu đổi SĐT thì không kéo theo cập nhật FK ở `HOA_DON` và `LICH_SU_DIEM`.
15. **`SoDiemHienCo` có thể suy từ `SUM(LICH_SU_DIEM.SoDiemThayDoi)`, vậy có làm `KHACH_HANG` vi phạm 3NF không?**  
    - *Gợi ý:* Về mặt FD **nội tại bảng `KHACH_HANG`**, không vi phạm (mọi FD không tầm thường đều có vế trái là siêu khóa `MaKhachHang` hoặc `SoDienThoai`). Tuy nhiên, giữa các bảng đây là **dư thừa/snapshot có kiểm soát** để đọc nhanh số dư, được bảo vệ bằng `CK_KH_DIEM`, Trigger giao dịch và truy vấn đối soát `Q19`.
