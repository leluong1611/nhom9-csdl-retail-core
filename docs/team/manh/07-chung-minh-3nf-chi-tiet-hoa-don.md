# Chứng minh chuẩn hóa 3NF bảng `CHI_TIET_HOA_DON`

> [!NOTE]
> Tài liệu này được biên soạn theo đúng DDL thực tế của đồ án (`database/sqlserver/migrations/001_foundation.sql`) với sự hỗ trợ biên soạn của AI. Mạnh (`@manhmin12`) cần tự đọc lại từng bước, tự kiểm chứng các phản ví dụ và trực tiếp trình bày khi vấn đáp.

---

## 1. Lược đồ quan hệ thực tế

Trích nguyên văn từ `database/sqlserver/migrations/001_foundation.sql`:

```sql
CREATE TABLE dbo.CHI_TIET_HOA_DON (
    MaChiTietHoaDon bigint IDENTITY(1,1) NOT NULL,
    MaHoaDon        varchar(32)          NOT NULL,
    MaHangHoa       varchar(32)          NOT NULL,
    SoLuongBan      int                  NOT NULL,
    DonGiaBan       decimal(18,0)        NOT NULL,
    CONSTRAINT PK_CHI_TIET_HOA_DON PRIMARY KEY (MaChiTietHoaDon),
    CONSTRAINT UQ_CTHD_HANGHOA     UNIQUE (MaHoaDon, MaHangHoa),
    CONSTRAINT FK_CTHD_HANGHOA     FOREIGN KEY (MaHangHoa) REFERENCES dbo.HANG_HOA(MaHangHoa),
    CONSTRAINT FK_CTHD_HOADON      FOREIGN KEY (MaHoaDon)  REFERENCES dbo.HOA_DON(MaHoaDon)
);
ALTER TABLE dbo.CHI_TIET_HOA_DON WITH CHECK ADD CONSTRAINT CK_CTHD_SOLUONG CHECK ([SoLuongBan] > 0);
ALTER TABLE dbo.CHI_TIET_HOA_DON WITH CHECK ADD CONSTRAINT CK_CTHD_DONGIA  CHECK ([DonGiaBan] >= 0);
```

- **Tập thuộc tính**:
  $$R = \{ \text{MaChiTietHoaDon}, \text{MaHoaDon}, \text{MaHangHoa}, \text{SoLuongBan}, \text{DonGiaBan} \}$$
- **Khóa chính (PK)**: `MaChiTietHoaDon` (khóa đại diện `bigint IDENTITY(1,1)`).
- **Ràng buộc duy nhất (UNIQUE)**: `UQ_CTHD_HANGHOA (MaHoaDon, MaHangHoa)` — trong một hóa đơn, mỗi mặt hàng chỉ xuất hiện tối đa **1 dòng**.
- **Khóa ngoại (FK)**: `MaHoaDon` tham chiếu `HOA_DON(MaHoaDon)`, `MaHangHoa` tham chiếu `HANG_HOA(MaHangHoa)`.
- **Miền giá trị**: `SoLuongBan > 0` (`int`), `DonGiaBan >= 0` (`decimal(18,0)`), tất cả 5 cột đều `NOT NULL`.

---

## 2. Xác định phụ thuộc hàm (FD) & giả định nghiệp vụ

### 2.1. Các giả định nghiệp vụ (phải nêu rõ khi bảo vệ)
1. **Một hóa đơn không tách nhiều dòng cho cùng một mặt hàng** (được cưỡng chế cứng bằng `UQ_CTHD_HANGHOA(MaHoaDon, MaHangHoa)`).
2. **`DonGiaBan` là giá chụp tại thời điểm bán (price snapshot)**, được `sp_ThemChiTietHoaDon` sao chép từ `HANG_HOA.GiaBan` lúc thêm dòng vào hóa đơn, **không** bị đổi khi bảng giá `HANG_HOA` cập nhật sau này.
   - *Bằng chứng thực tế trong repo (`docs/report/k75/evidence/price.txt`)*: Mặt hàng `HH001` có giá danh mục đổi từ `4500` → `5500` vào `2026-12-14 08:13:43.9609761`, nhưng `DonGiaBan` trên dòng hóa đơn đã lập trước đó vẫn giữ nguyên `4500`.
3. Hệ thống **không lưu** thuộc tính dẫn xuất (`ThanhTien = SoLuongBan * DonGiaBan`) hay thuộc tính bảng cha (`TenHangHoa`, `MaKhachHang`, `ThoiGianLap`) bên trong `CHI_TIET_HOA_DON`.

### 2.2. Kiểm tra từng cặp phụ thuộc hàm (cả đúng lẫn sai)

| Phụ thuộc hàm xét thử | Kết luận | Giải thích & phản ví dụ từ dữ liệu thực tế |
|---|---|---|
| `MaChiTietHoaDon → MaHoaDon, MaHangHoa, SoLuongBan, DonGiaBan` | **ĐÚNG** | `MaChiTietHoaDon` là PK (`IDENTITY`), duy nhất toàn bảng. |
| `(MaHoaDon, MaHangHoa) → MaChiTietHoaDon, SoLuongBan, DonGiaBan` | **ĐÚNG** | `UQ_CTHD_HANGHOA` đảm bảo mỗi cặp `(MaHoaDon, MaHangHoa)` xác định duy nhất một dòng chi tiết. |
| `MaHoaDon → MaHangHoa` | **SAI** | Một hóa đơn có thể mua nhiều mặt hàng. Ví dụ trong bộ Perf: `HD_P00001` có 10 dòng khác nhau (`HH001` … `HH010`). |
| `MaHoaDon → SoLuongBan` / `DonGiaBan` | **SAI** | Trong cùng hóa đơn `HD_P00001`: dòng `HH001` có `DonGiaBan = 4500`, dòng `HH002` có `DonGiaBan = 6000`. |
| `MaHangHoa → MaHoaDon` | **SAI** | Một mặt hàng được bán trong nhiều hóa đơn (`HH001` xuất hiện ở 1.000 hóa đơn trong bộ Perf). |
| `MaHangHoa → SoLuongBan` | **SAI** | Khách A mua `HH001` với `SoLuongBan = 1`, khách B mua `HH001` với `SoLuongBan = 5`. |
| **`MaHangHoa → DonGiaBan`** *(bẫy hay bị hỏi nhất!)* | **SAI** | Vì `DonGiaBan` là **giá chụp lúc bán**, không phải giá hiện hành của danh mục. Ví dụ: `HD01` bán `HH001` ngày 14/12 sáng với `DonGiaBan = 4500`; sau khi cập nhật `HANG_HOA.GiaBan = 5500`, `HD02` bán `HH001` với `DonGiaBan = 5500`. Cùng `MaHangHoa = 'HH001'` nhưng 2 giá `DonGiaBan` khác nhau! |
| `SoLuongBan → ...` hoặc `DonGiaBan → ...` | **SAI** | Nhiều dòng hóa đơn có cùng `SoLuongBan = 1` hoặc cùng `DonGiaBan = 10000` nhưng khác mã dòng, hóa đơn và mặt hàng (vd: `HH011`, `HH021`, `HH034`, `HH049` đều giá `10000`). |
| `(SoLuongBan, DonGiaBan) → ...` | **SAI** | Hai dòng `HD_P00001` (`HH011`, SL 1, giá 10000) và `HD_P00002` (`HH021`, SL 1, giá 10000) trùng cả cặp nhưng khác dòng/hóa đơn/hàng. |

### 2.3. Tập phụ thuộc hàm tối thiểu (Canonical / Minimal Cover $F_c$)

Tập FD biểu diễn nghiệp vụ:
$$F = \begin{cases} f_1: \text{MaChiTietHoaDon} \rightarrow \text{MaHoaDon}, \text{MaHangHoa}, \text{SoLuongBan}, \text{DonGiaBan} \\ f_2: \{\text{MaHoaDon}, \text{MaHangHoa}\} \rightarrow \text{MaChiTietHoaDon}, \text{SoLuongBan}, \text{DonGiaBan} \end{cases}$$

Rút gọn về **phủ tối thiểu $F_c$** (tách vế phải thành 1 thuộc tính, loại thuộc tính thừa vế trái và loại FD dư thừa):
$$F_c = \begin{cases} \text{MaChiTietHoaDon} \rightarrow \text{MaHoaDon} \\ \text{MaChiTietHoaDon} \rightarrow \text{MaHangHoa} \\ \text{MaChiTietHoaDon} \rightarrow \text{SoLuongBan} \\ \text{MaChiTietHoaDon} \rightarrow \text{DonGiaBan} \\ \{\text{MaHoaDon}, \text{MaHangHoa}\} \rightarrow \text{MaChiTietHoaDon} \end{cases}$$

*(Lưu ý: $\{\text{MaHoaDon}, \text{MaHangHoa}\} \rightarrow \text{SoLuongBan}$ và $\rightarrow \text{DonGiaBan}$ được suy ra bằng tính bắc cầu qua `MaChiTietHoaDon`, nên không cần lặp lại trong $F_c$.)*

---

## 3. Tính bao đóng & tìm toàn bộ khóa ứng viên

Ký hiệu ngắn:
- $A = \text{MaChiTietHoaDon}$
- $B = \text{MaHoaDon}$
- $C = \text{MaHangHoa}$
- $D = \text{SoLuongBan}$
- $E = \text{DonGiaBan}$

Quy tắc phân loại thuộc tính theo vị trí trong $F_c$:
- **L** (chỉ xuất hiện vế trái): $\emptyset$
- **R** (chỉ xuất hiện vế phải): $\{D, E\}$ (`SoLuongBan`, `DonGiaBan`) → không bao giờ nằm trong khóa ứng viên tối tiểu.
- **LR** (xuất hiện cả hai vế): $\{A, B, C\}$ → chỉ cần xét các tập con của $\{A, B, C\}$.

| Tập thuộc tính $X$ | Bao đóng $X^+$ trên $F_c$ | Có bằng $R$? | Kết luận |
|---|---|---:|---|
| $\{A\}$ | $\{A, B, C, D, E\} = R$ | **Có** | Siêu khóa & tối tiểu ⇒ **Khóa ứng viên $K_1$** |
| $\{B\}$ | $\{B\}$ | Không | Không là khóa |
| $\{C\}$ | $\{C\}$ | Không | Không là khóa |
| $\{D\}$ | $\{D\}$ | Không | Không là khóa |
| $\{E\}$ | $\{E\}$ | Không | Không là khóa |
| $\{B, C\}$ | $\{B, C\} \xrightarrow{B,C \to A} \{A, B, C\} \xrightarrow{A \to B,C,D,E} \{A, B, C, D, E\} = R$ | **Có** | Cả $\{B\}$ và $\{C\}$ đều không phủ $R$ ⇒ **Khóa ứng viên $K_2$** |
| Mọi tập chứa $A$ (vd $\{A,B\}$) | $R$ | Có | Chứa $K_1$ nên chỉ là siêu khóa, **không tối tiểu** |
| Mọi tập chứa $\{B,C\}$ (vd $\{B,C,D\}$) | $R$ | Có | Chứa $K_2$ nên chỉ là siêu khóa, **không tối tiểu** |

### Kết luận khóa:
- **2 khóa ứng viên (Candidate Keys)**:
  - $K_1 = \{\text{MaChiTietHoaDon}\}$ (khóa chính đại diện / surrogate key)
  - $K_2 = \{\text{MaHoaDon}, \text{MaHangHoa}\}$ (khóa tự nhiên ghép / alternate key)
- **Thuộc tính khóa (Prime attributes)**: $\{\text{MaChiTietHoaDon}, \text{MaHoaDon}, \text{MaHangHoa}\}$
- **Thuộc tính không khóa (Non-prime attributes)**: $\{\text{SoLuongBan}, \text{DonGiaBan}\}$

---

## 4. Chứng minh từng dạng chuẩn (1NF → 2NF → 3NF → BCNF)

### 4.1. Chứng minh đạt **1NF (Dạng chuẩn 1)**
- Mọi thuộc tính trong `CHI_TIET_HOA_DON` đều có miền giá trị **nguyên tố (atomic)**:
  - `MaChiTietHoaDon`: `bigint` (một số nguyên đơn)
  - `MaHoaDon`: `varchar(32)` (một mã chuỗi đơn)
  - `MaHangHoa`: `varchar(32)` (một mã chuỗi đơn)
  - `SoLuongBan`: `int` (một số nguyên dương đơn)
  - `DonGiaBan`: `decimal(18,0)` (một giá trị số đơn)
- Không có nhóm lặp (repeating groups), không có mảng/JSON/tập hợp giá trị lồng trong một ô.
- Mỗi dòng được định danh duy nhất nhờ khóa chính `PK_CHI_TIET_HOA_DON`.
- ⇒ **Kết luận: `CHI_TIET_HOA_DON` đạt 1NF.**

### 4.2. Chứng minh đạt **2NF (Dạng chuẩn 2)**
> **Định nghĩa**: Lược đồ đạt 2NF khi đạt 1NF và **không tồn tại** phụ thuộc hàm bộ phận $X \rightarrow Y$ nào mà $X$ là **tập con thật sự** của một khóa ứng viên ($X \subsetneq K$) và $Y$ là **thuộc tính không khóa**.

Phải kiểm tra với **CẢ HAI** khóa ứng viên:
1. **Xét $K_1 = \{\text{MaChiTietHoaDon}\}$**: Khóa đơn (chỉ 1 thuộc tính) ⇒ không có tập con thật sự khác rỗng ⇒ không thể có phụ thuộc bộ phận vào $K_1$.
2. **Xét $K_2 = \{\text{MaHoaDon}, \text{MaHangHoa}\}$**: Các tập con thật sự khác rỗng là $\{\text{MaHoaDon}\}$ và $\{\text{MaHangHoa}\}$.
   - $\{\text{MaHoaDon}\}^+ = \{\text{MaHoaDon}\}$ → không chứa thuộc tính không khóa `SoLuongBan` hay `DonGiaBan`.
   - $\{\text{MaHangHoa}\}^+ = \{\text{MaHangHoa}\}$ → không chứa `SoLuongBan` hay `DonGiaBan` (như đã chứng minh bằng phản ví dụ giá chụp tại thời điểm bán ở mục 2.2).
- ⇒ Không tồn tại bất kỳ phụ thuộc bộ phận nào từ tập con thật sự của $K_1$ hay $K_2$ tới `{SoLuongBan, DonGiaBan}`.
- ⇒ **Kết luận: `CHI_TIET_HOA_DON` đạt 2NF.**

### 4.3. Chứng minh đạt **3NF (Dạng chuẩn 3)**
> **Định nghĩa**: Lược đồ đạt 3NF khi đạt 2NF và với **mọi** phụ thuộc hàm không tầm thường $X \rightarrow Y$ trong $F^+$, phải thỏa **ít nhất một** trong hai điều kiện:
> 1. $X$ là **siêu khóa** của $R$, hoặc
> 2. $Y$ là **thuộc tính khóa** (prime attribute).

Kiểm tra toàn bộ 5 phụ thuộc hàm trong phủ tối thiểu $F_c$:

| FD trong $F_c$ | Vế trái $X$ | $X$ có là siêu khóa? | Điều kiện thỏa |
|---|---|---|---|
| `MaChiTietHoaDon → MaHoaDon` | $\{A\}$ | **Có** (chứa $K_1$) | Thỏa ĐK (1) *(và ĐK (2))* |
| `MaChiTietHoaDon → MaHangHoa` | $\{A\}$ | **Có** (chứa $K_1$) | Thỏa ĐK (1) *(và ĐK (2))* |
| `MaChiTietHoaDon → SoLuongBan` | $\{A\}$ | **Có** (chứa $K_1$) | Thỏa ĐK (1) |
| `MaChiTietHoaDon → DonGiaBan` | $\{A\}$ | **Có** (chứa $K_1$) | Thỏa ĐK (1) |
| `{MaHoaDon, MaHangHoa} → MaChiTietHoaDon` | $\{B, C\}$ | **Có** (chứa $K_2$) | Thỏa ĐK (1) *(và ĐK (2))* |

**Kiểm tra phụ thuộc bắc cầu giữa các thuộc tính không khóa**:
- Chỉ có 2 thuộc tính không khóa là `SoLuongBan` và `DonGiaBan`.
- `SoLuongBan` **không** xác định `DonGiaBan` (mua 1 gói mì giá `4500` khác mua 1 chai dầu gội giá `45000`).
- `DonGiaBan` **không** xác định `SoLuongBan` (cùng giá `10000` có thể mua số lượng `1`, `2`, `5`).
- Do đó **không tồn tại** chuỗi bắc cầu $K \rightarrow Y \rightarrow Z$ với $Y$ không phải siêu khóa và $Z$ là thuộc tính không khóa.
- ⇒ **Kết luận: `CHI_TIET_HOA_DON` đạt 3NF.**

### 4.4. Kiểm tra mở rộng **BCNF**
- Theo bảng kiểm tra trên, **100%** vế trái của các FD không tầm thường trong $F_c$ (`{MaChiTietHoaDon}` và `{MaHoaDon, MaHangHoa}`) đều là **siêu khóa** của $R$.
- ⇒ **Kết luận mở rộng: `CHI_TIET_HOA_DON` thậm chí đạt BCNF.**

---

## 5. Ví dụ thiết kế SAI để dễ hình dung khi vấn đáp

| Nếu thêm cột sau vào `CHI_TIET_HOA_DON` | FD mới phát sinh | Dạng chuẩn bị vi phạm | Hệ quả (dị thường) |
|---|---|---|---|
| `TenHangHoa` | `MaHangHoa → TenHangHoa` | **Vi phạm 2NF** (phụ thuộc bộ phận vào 1 phần của $K_2$) | Lặp tên hàng trên 1.000 dòng; đổi tên hàng phải sửa cả 1.000 dòng (update anomaly). |
| `MaKhachHang` | `MaHoaDon → MaKhachHang` | **Vi phạm 2NF** (phụ thuộc bộ phận vào `MaHoaDon` $\subsetneq K_2$) | Cùng hóa đơn lặp mã khách trên 10 dòng; có thể phát sinh 2 mã khách khác nhau trong cùng 1 hóa đơn. |
| `MaDanhMuc` + `TenDanhMuc` | `MaHangHoa → MaDanhMuc → TenDanhMuc` | **Vi phạm 2NF và 3NF** (bắc cầu qua thuộc tính không khóa `MaDanhMuc`) | Phải tách `DANH_MUC` và `HANG_HOA` như thiết kế hiện tại. |
| `ThanhTien` (lưu cứng) | `{SoLuongBan, DonGiaBan} → ThanhTien` | **Dư thừa / phụ thuộc bắc cầu** | Sửa `SoLuongBan` quên sửa `ThanhTien` sẽ gây sai lệch số liệu; đúng thiết kế là tính bằng `fn_TongTienHoaDon` hoặc `SUM(SoLuongBan * DonGiaBan)`. |

---

## 6. Ghi nhận nguồn & phần hỗ trợ AI
- Lược đồ và ràng buộc lấy trực tiếp từ `database/sqlserver/migrations/001_foundation.sql`.
- Phản ví dụ biến động giá `HH001` (`4500 → 5500`) trích từ `docs/report/k75/evidence/price.txt`.
- Phần trình bày/định dạng có sự hỗ trợ của AI; sinh viên **tự kiểm chứng lại các bước và tự bảo vệ trước giảng viên**.
