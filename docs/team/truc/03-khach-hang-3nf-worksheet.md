# Phiếu hướng dẫn tự chứng minh 3NF bảng `KHACH_HANG`

> [!NOTE]
> Đây là **khung hướng dẫn chuẩn** có AI hỗ trợ biên soạn. Trúc cần **tự rà soát, tự tính lại từng bước, tự điền phản ví dụ và tự xác nhận các giả định nghiệp vụ** trước khi bảo vệ. Tệp này **không** tự xác nhận kết quả học thuật thay người thực hiện.

## 1. Lược đồ thực tế (theo `database/sqlserver/migrations/001_foundation.sql`)

```sql
CREATE TABLE dbo.KHACH_HANG (
    MaKhachHang  varchar(32)   NOT NULL,
    HoTen        nvarchar(150) NOT NULL,
    SoDienThoai  varchar(32)   NOT NULL,
    NgayDangKy   date          NOT NULL DEFAULT CONVERT(date, sysdatetime()),
    SoDiemHienCo int           NOT NULL DEFAULT 0,
    CONSTRAINT PK_KHACH_HANG PRIMARY KEY (MaKhachHang),
    CONSTRAINT UQ_KHACH_HANG_SoDienThoai UNIQUE (SoDienThoai)
);
ALTER TABLE dbo.KHACH_HANG WITH CHECK
    ADD CONSTRAINT CK_KH_DIEM CHECK (SoDiemHienCo >= 0);
```

Tập thuộc tính:

$$R = \{ \text{MaKhachHang}, \text{HoTen}, \text{SoDienThoai}, \text{NgayDangKy}, \text{SoDiemHienCo} \}$$

Viết tắt cho gọn khi trình bày: $A = \text{MaKhachHang}$, $B = \text{HoTen}$, $C = \text{SoDienThoai}$, $D = \text{NgayDangKy}$, $E = \text{SoDiemHienCo}$.  
Vậy $R = \{A, B, C, D, E\}$.

### Tổng hợp ràng buộc PK / FK / UNIQUE / CHECK của `dbo.KHACH_HANG`

| Loại | Tên ràng buộc | Cột / Tham chiếu | Ghi chú |
|---|---|---|---|
| **PK** | `PK_KHACH_HANG` | `MaKhachHang` | Khóa chính nhân tạo, bất biến toàn chuỗi |
| **UNIQUE** | `UQ_KHACH_HANG_SoDienThoai` | `SoDienThoai` | Khóa ứng viên thứ hai (`BR-29` / `POL-18`) |
| **CHECK** | `CK_KH_DIEM` | `SoDiemHienCo >= 0` | Chặn số dư điểm âm |
| **FK đi ra** | *(không có)* | — | `KHACH_HANG` là bảng danh mục gốc, không phụ thuộc bảng cha |
| **FK đi vào (tham chiếu tới `KHACH_HANG`)** | `FK_HD_KHACHHANG` | `dbo.HOA_DON(MaKhachHang)` → `KHACH_HANG(MaKhachHang)` | Nullable (cho phép khách vãng lai), `NO_ACTION` |
| **FK đi vào (tham chiếu tới `KHACH_HANG`)** | `FK_LSD_KHACHHANG` | `dbo.LICH_SU_DIEM(MaKhachHang)` → `KHACH_HANG(MaKhachHang)` | `NOT NULL`, `NO_ACTION` |

*(Ghi chú đối chiếu Core `021`: bảng `KHACH_HANG` không thay đổi cột giữa `001_foundation.sql` và `021_loyalty_normalization.sql`; chỉ bảng con `LICH_SU_DIEM` bỏ cột `LoaiBienDong` và `CK_LSD_LOAI` ở migration `021`.)*

---

## 2. Bước 1 — Giả định nghiệp vụ & xác định phụ thuộc hàm (FD)

Trúc tự kiểm tra và xác nhận từng giả định nghiệp vụ sau:

1. **Định danh khách hàng:** Mỗi khách hàng thành viên có một `MaKhachHang` duy nhất toàn chuỗi (`PK_KHACH_HANG`).
2. **Số điện thoại duy nhất:** Theo `BR-29` / `POL-18` và ràng buộc `UQ_KHACH_HANG_SoDienThoai`, mỗi số điện thoại tại một thời điểm gắn với **tối đa một** hồ sơ khách hàng thành viên (và mỗi hồ sơ khách chỉ lưu **một** số điện thoại).
3. **Họ tên & ngày đăng ký:** Mỗi hồ sơ khách có một giá trị `HoTen` (không tách họ/tên, giả sử nguyên tử ở phạm vi đồ án) và một `NgayDangKy` (ngày tạo hồ sơ). Hai khách khác nhau vẫn có thể **trùng** `HoTen` hoặc **trùng** `NgayDangKy`.
4. **Điểm thưởng hiện có (`SoDiemHienCo`):** Mỗi khách có một giá trị số dư điểm hiện tại (`int >= 0`).
   - **Điểm cần nêu rõ khi vấn đáp:** `SoDiemHienCo` là thuộc tính **dẫn xuất/snapshot có chủ đích** được đồng bộ cùng giao dịch với `LICH_SU_DIEM` (tích điểm bằng Trigger, đối soát bằng `Q19`) để tra cứu nhanh số dư (`UC-28` / `CORE-16`) mà không phải `SUM` lại toàn bộ lịch sử mỗi lần bán hàng. Bản thân nó **không** vi phạm 3NF về mặt FD nội tại của bảng `KHACH_HANG`, nhưng cần thừa nhận rõ đây là **phi chuẩn hóa có kiểm soát giữa các bảng** (*controlled cross-table redundancy*).
5. **Không lưu thuộc tính thừa ngoài phạm vi:** Theo `11-data-requirements.md`, không lưu email, địa chỉ hay ngày sinh khách hàng; cũng không nhét thông tin hóa đơn hay lịch sử điểm vào `KHACH_HANG`.

Tập phụ thuộc hàm dự kiến (Trúc tự đối chiếu từng FD):

$$F = \begin{cases} f_1: A \rightarrow B, C, D, E \\ f_2: C \rightarrow A \end{cases}$$

*(Từ $f_2$ và $f_1$, theo tính bắc cầu suy ra $C \rightarrow B, D, E$.)*

### Tự kiểm tra các FD không đúng (điền phản ví dụ cụ thể)
- `HoTen` $\not\rightarrow$ `MaKhachHang` vì: `________________________________` *(gợi ý: hai khách hàng khác mã có thể trùng tên, ví dụ cùng tên Nguyễn Văn An)*.
- `NgayDangKy` $\not\rightarrow$ `MaKhachHang` vì: `________________________________` *(gợi ý: nhiều khách đăng ký cùng ngày)*.
- `SoDiemHienCo` $\not\rightarrow$ `MaKhachHang` vì: `________________________________` *(gợi ý: trong `Q05.txt`, `KH0001`..`KH0020` đều cùng có `180` điểm)*.
- `HoTen` $\not\rightarrow$ `SoDienThoai` vì: `________________________________`.

### Phủ tối thiểu (Canonical Cover $F_c$)
Tách vế phải đơn và kiểm tra thuộc tính dư thừa:
- $A \rightarrow B$, $A \rightarrow C$, $A \rightarrow D$, $A \rightarrow E$
- $C \rightarrow A$

*(Trúc tự kiểm tra: có thể bỏ $C \rightarrow A$ không? Không, vì không có đường nào từ $C$ suy ra $A$. Có thể bỏ $A \rightarrow C$ không? Không, vì từ $A$ không suy ra $C$ nếu bỏ $A \rightarrow C$.)*

---

## 3. Bước 2 — Tính bao đóng & tìm tất cả khóa ứng viên

Trúc tự điền kết quả kiểm tra từng bao đóng trên $F$:

- $\{A\}^+ = \{\text{MaKhachHang}\}^+ = \underline{\hspace{5cm}}$ *(kiểm chứng có bằng $R$ không)*
- $\{C\}^+ = \{\text{SoDienThoai}\}^+ = \underline{\hspace{5cm}}$ *(kiểm chứng: từ $C \xrightarrow{f_2} A \xrightarrow{f_1} B, D, E$ → bằng $R$ không?)*
- $\{B\}^+ = \{\text{HoTen}\}^+ = \underline{\hspace{5cm}}$
- $\{D\}^+ = \{\text{NgayDangKy}\}^+ = \underline{\hspace{5cm}}$
- $\{E\}^+ = \{\text{SoDiemHienCo}\}^+ = \underline{\hspace{5cm}}$
- $\{B, D, E\}^+ = \underline{\hspace{5cm}}$

### Phân loại thuộc tính
- **Thuộc tính nguồn (chỉ xuất hiện vế trái hoặc không vế phải):** kiểm tra $A, C$ xuất hiện cả hai vế.
- **Thuộc tính đích thuần túy (chỉ vế phải):** $B, D, E$.
- **Khóa ứng viên (Candidate Keys):**
  - $K_1 = \{A\} = \{\text{MaKhachHang}\}$ (được chọn làm **Khóa chính** — `PK_KHACH_HANG`)
  - $K_2 = \{C\} = \{\text{SoDienThoai}\}$ (ràng buộc **UNIQUE** — `UQ_KHACH_HANG_SoDienThoai`)
- **Thuộc tính khóa (Prime attributes):** $A, C$ (`MaKhachHang`, `SoDienThoai`).
- **Thuộc tính không khóa (Non-prime attributes):** $B, D, E$ (`HoTen`, `NgayDangKy`, `SoDiemHienCo`).

> **Gợi ý câu hỏi vấn đáp:** *"Vì sao chọn `MaKhachHang` làm khóa chính thay vì `SoDienThoai`?"*  
> → Trúc tự chuẩn bị ý: `MaKhachHang` là khóa nhân tạo ổn định, bất biến; số điện thoại trong thực tế có thể đổi (nếu làm PK sẽ kéo theo cập nhật khóa ngoại ở `HOA_DON` và `LICH_SU_DIEM`).

---

## 4. Bước 3 — Kiểm tra từng dạng chuẩn (1NF → 2NF → 3NF → BCNF)

| Dạng chuẩn | Điều kiện kiểm tra | Kết luận dự kiến (Trúc tự xác nhận) |
|---|---|---|
| **1NF** | Mọi thuộc tính đều nhận giá trị nguyên tử, không có thuộc tính đa trị hay nhóm lặp (lịch sử mua nằm ở `HOA_DON`, lịch sử điểm ở `LICH_SU_DIEM`). | `Đạt / Không đạt: ______` · Lý do: `____________` *(lưu ý giả định `HoTen` là đơn trị)*. |
| **2NF** | Đạt 1NF và **không** có phụ thuộc hàm bộ phận từ một tập con thực sự của bất kỳ khóa ứng viên nào vào thuộc tính không khóa. | `Đạt / Không đạt: ______` · Lý do: vì mọi khóa ứng viên ($K_1 = \{A\}$, $K_2 = \{C\}$) đều là **khóa đơn** (chỉ 1 thuộc tính), không tồn tại tập con thực sự khác rỗng → tự động không có phụ thuộc bộ phận. |
| **3NF** | Đạt 2NF và với **mọi** FD không tầm thường $X \rightarrow Y$ trong $F^+$, phải có: (1) $X$ là **siêu khóa**, HOẶC (2) $Y$ là **thuộc tính khóa**. | Kiểm tra trên phủ tối thiểu: <br>• $A \rightarrow B, C, D, E$: $A$ là siêu khóa ✓ <br>• $C \rightarrow A$: $C$ là siêu khóa (và $A$ cũng là thuộc tính khóa) ✓ <br>→ Kết luận: `Đạt / Không đạt: ______` |
| **BCNF (kiểm tra thêm)** | Với mọi FD không tầm thường $X \rightarrow Y$, $X$ là siêu khóa. | Trúc tự kiểm tra lại $A$ và $C$: cả hai đều là khóa ứng viên (siêu khóa) → `Đạt / Không đạt: ______`. |

---

## 5. Phân tích dị thường (Anomaly) & câu hỏi vấn đáp dự kiến

1. **Có dị thường chèn / sửa / xóa trong bảng `KHACH_HANG` không?**
   - Chèn: không chèn thừa thông tin hóa đơn hay điểm lẻ; chỉ cần đủ thông tin khách (lưu ý `UQ_KHACH_HANG_SoDienThoai` chặn trùng SĐT).
   - Sửa: đổi `HoTen` hoặc `SoDienThoai` chỉ sửa đúng 1 dòng của khách trong `KHACH_HANG` (không phải sửa lặp ở `HOA_DON`/`LICH_SU_DIEM` vì hai bảng đó chỉ lưu `MaKhachHang`).
   - Xóa: không xóa vật lý khi đã phát sinh giao dịch (`BR-05`, FK từ `HOA_DON` và `LICH_SU_DIEM`).
2. **Nếu khách hàng đổi số điện thoại và hệ thống cần giữ lịch sử số cũ thì sao?**
   - Lúc đó giả định `C -> A` theo thời gian sẽ cần bảng lịch sử hoặc temporal table tương tự `HANG_HOA`. Trong phạm vi hiện tại mỗi hồ sơ giữ 1 SĐT hiện hành.
3. **Nếu bỏ qua ràng buộc `CHECK` / Trigger thì `SoDiemHienCo` có gây lệch dữ liệu không?**
   - Có — đó là lý do tồn tại `Q19` để đối soát `KHACH_HANG.SoDiemHienCo` với `SUM(LICH_SU_DIEM.SoDiemThayDoi)`.
4. **Mục Trúc tự ký xác nhận trước bảo vệ:**
   - [ ] Tôi đã tự tính lại các bao đóng trên giấy và giải thích được vì sao `SoDienThoai` là khóa ứng viên thứ hai.
   - [ ] Tôi đã phân biệt rõ **3NF trong nội bộ bảng `KHACH_HANG`** với **lưu trữ snapshot `SoDiemHienCo` có kiểm soát liên bảng**.
   - [ ] Tôi đã tự điền phần phản ví dụ ở Mục 2 và bảng xác nhận Mục 4.
