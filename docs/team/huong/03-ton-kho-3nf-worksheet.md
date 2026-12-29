# Phiếu hướng dẫn tự chứng minh 3NF bảng `TON_KHO`

> [!NOTE]
> Đây là **khung hướng dẫn và kiểm tra chéo** có AI hỗ trợ biên soạn. Hương cần tự đọc lại, tự giải thích từng bước và tự xác nhận các giả định nghiệp vụ trước khi bảo vệ. Tệp này **không** thay thế phần tự chứng minh cá nhân hay tự xác nhận kết quả học thuật.

## 1. Lược đồ thực tế (từ `database/sqlserver/migrations/001_foundation.sql`)

```sql
CREATE TABLE dbo.TON_KHO (
    MaKho      varchar(32) NOT NULL,
    MaHangHoa  varchar(32) NOT NULL,
    SoLuongTon int         NOT NULL DEFAULT 0,
    CONSTRAINT PK_TONKHO      PRIMARY KEY (MaKho, MaHangHoa),
    CONSTRAINT FK_TKHO_KHO    FOREIGN KEY (MaKho)     REFERENCES dbo.KHO_HANG(MaKho),
    CONSTRAINT FK_TKHO_HANGHOA FOREIGN KEY (MaHangHoa) REFERENCES dbo.HANG_HOA(MaHangHoa),
    CONSTRAINT CK_TKHO_SOLUONG CHECK (SoLuongTon >= 0)
);
```

Tập thuộc tính: $R = \{ \text{MaKho}, \text{MaHangHoa}, \text{SoLuongTon} \}$.

## 2. Bước 1 — Xác định phụ thuộc hàm (FD) & giả định nghiệp vụ

Hương tự kiểm tra và trả lời:
1. Tại một thời điểm, một cặp `(MaKho, MaHangHoa)` có **duy nhất** một giá trị `SoLuongTon` không? → Xét FD:
   $$f_1: \{ \text{MaKho}, \text{MaHangHoa} \} \rightarrow \text{SoLuongTon}$$
2. Chỉ biết `MaKho` có suy ra được `SoLuongTon` không? (Gợi ý: cùng kho `KH01`, `HH001` và `HH002` có thể có tồn khác nhau.) → Gợi ý phản ví dụ tự ghi: `________________`.
3. Chỉ biết `MaHangHoa` có suy ra được `SoLuongTon` không? (Gợi ý: cùng `HH001`, `KH01` và `KH02` có tồn khác nhau.) → Gợi ý phản ví dụ tự ghi: `________________`.
4. `SoLuongTon` có suy ra được `MaKho` hoặc `MaHangHoa` không? → Gợi ý phản ví dụ tự ghi: `________________`.
5. **Giả định nghiệp vụ cần nêu rõ:**
   - Hệ thống quản lý tồn **tổng theo cặp `(kho, mặt hàng)`**, không tách theo lô/hạn sử dụng/kệ trong bảng `TON_KHO`.
   - `SoLuongTon` là giá trị snapshot hiện tại được duy trì đồng bộ giao dịch với `BIEN_DONG_KHO` (cần ghi chú đây là **dẫn xuất có chủ đích** để tối ưu đọc và kiểm tra tồn nhanh, không phải thuộc tính dư thừa gây dị thường vì có `CHECK` + transaction + đối soát Q18).

Tập phụ thuộc hàm tối thiểu dự kiến:
$$F = \{ \{ \text{MaKho}, \text{MaHangHoa} \} \rightarrow \text{SoLuongTon} \}$$

## 3. Bước 2 — Tính bao đóng & tìm khóa ứng viên

Hương tự điền và kiểm tra từng bao đóng trên $F$:
- $\{\text{MaKho}\}^+ = \underline{\hspace{4cm}}$
- $\{\text{MaHangHoa}\}^+ = \underline{\hspace{4cm}}$
- $\{\text{SoLuongTon}\}^+ = \underline{\hspace{4cm}}$
- $\{\text{MaKho}, \text{MaHangHoa}\}^+ = \underline{\hspace{4cm}}$ (có bằng $R$ không?)

**Kết luận cần tự viết:**
- Khóa ứng viên duy nhất: `K = ________________`
- Thuộc tính khóa (prime): `________________`
- Thuộc tính không khóa (non-prime): `________________`

## 4. Bước 3 — Kiểm tra từng dạng chuẩn

### 1NF (Dạng chuẩn 1)
- Kiểm tra mọi miền giá trị (`varchar(32)`, `int`) có nguyên tố (atomic), không có nhóm lặp/tập hợp/bảng con không?
- Tự kết luận: `________________`

### 2NF (Dạng chuẩn 2)
- Với mọi phụ thuộc hàm không tầm thường từ tập con **thật sự** của khóa ứng viên ($X \subsetneq K$) tới thuộc tính không khóa ($A$): có tồn tại FD phụ thuộc bộ phận nào không?
- Xét cả 2 tập con thật sự của $\{\text{MaKho}, \text{MaHangHoa}\}$ là $\{\text{MaKho}\}$ và $\{\text{MaHangHoa}\}$.
- Tự kết luận: `________________`

### 3NF (Dạng chuẩn 3)
- Theo định nghĩa: với mọi FD không tầm thường $X \rightarrow A$ trong $F^+$, phải thỏa **ít nhất một** trong hai điều kiện:
  1. $X$ là **siêu khóa** của $R$, hoặc
  2. $A$ là **thuộc tính khóa** (prime attribute).
- Đối chiếu với $f_1: \{\text{MaKho}, \text{MaHangHoa}\} \rightarrow \text{SoLuongTon}$ (và lưu ý không có FD bắc cầu $K \rightarrow Y \rightarrow A$ với $Y$ không phải siêu khóa).
- Tự kiểm tra thêm **BCNF**: $X$ có luôn là siêu khóa không?
- Tự kết luận: `________________`

## 5. Bước 4 — Câu hỏi xoáy giảng viên hay hỏi về `TON_KHO`

1. *"Nếu `SoLuongTon` tính được từ `SUM(BIEN_DONG_KHO.SoLuongBienDong)` thì có vi phạm 3NF không?"*
   - Gợi ý trả lời: **3NF chỉ xét FD bên trong một lược đồ quan hệ đơn lẻ**, không xét phụ thuộc suy diễn liên bảng. Tuy nhiên, về mặt **kiến trúc**, đây là *denormalization có kiểm soát* (cache/snapshot tồn hiện tại) → đánh đổi nguy cơ lệch dữ liệu, nên phải bảo vệ bằng giao dịch nguyên tử + khóa `UPDLOCK, HOLDLOCK` + ràng buộc `CK_TKHO_SOLUONG` + truy vấn đối soát **Q18**.
2. *"Nếu sau này bổ sung thêm cột `TenKho` hoặc `GiaBan` vào `TON_KHO` thì vi phạm dạng chuẩn nào?"*
   - Gợi ý trả lời: `MaKho -> TenKho` và `MaHangHoa -> GiaBan` là **phụ thuộc hàm bộ phận** vào một phần khóa chính ghép ⇒ **vi phạm 2NF** (kéo theo dị thường chèn/sửa/xóa).
3. *"Nếu doanh nghiệp cần quản lý hạn sử dụng theo từng lô (`MaLo`), bảng `TON_KHO` phải đổi thế nào?"*
   - Gợi ý trả lời: Khi đó `(MaKho, MaHangHoa)` không còn xác định duy nhất một dòng tồn; cần tách bảng lô/tồn theo lô có khóa `(MaKho, MaHangHoa, MaLo)` hoặc bảng `LO_HANG`.

## 6. Ghi nhận hỗ trợ AI
- Khung phiếu hướng dẫn và phản ví dụ gợi ý được hỗ trợ soạn bởi AI; **Hương cần tự điền phần bao đóng, kiểm chứng kết luận và chịu trách nhiệm khi vấn đáp.**
