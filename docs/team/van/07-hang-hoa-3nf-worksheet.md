# Phiếu hướng dẫn tự chứng minh 3NF bảng `HANG_HOA` (Issue #4)

> **Lưu ý học thuật:** Tài liệu này là **khung hướng dẫn và phiếu bài tập trống** để **Khánh Vân (`@khvanng206`) tự làm, tự kiểm chứng và tự trình bày khi vấn đáp**. Theo quy định nhóm và nguyên tắc trung thực học thuật, tài liệu **không chứng minh thay** và **không tự xác nhận `HANG_HOA` đạt 3NF**.

Tham khảo thêm: [02-normalization-review-and-guide.md](02-normalization-review-and-guide.md) và minh chứng schema thực tế [evidence/07_erd_vs_catalog_diff.txt](evidence/07_erd_vs_catalog_diff.txt).

---

## 1. Dữ kiện kỹ thuật đã xác minh từ SQL Server 021 (để làm cơ sở)

| Thuộc tính | `column_id` | Kiểu dữ liệu | `NULL`? | Ràng buộc / Ghi chú |
|---|---:|---|---|---|
| `MaHangHoa` | 1 | `varchar(32)` | `NOT NULL` | `PK_HANG_HOA` |
| `TenHangHoa` | 2 | `nvarchar(200)` (`max_length=400`) | `NOT NULL` | Không có `UNIQUE` |
| `MaDanhMuc` | 3 | `varchar(32)` | `NOT NULL` | `FK_HANGHOA_DANHMUC → DANH_MUC(MaDanhMuc)` |
| `DonViTinh` | 4 | `nvarchar(50)` (`max_length=100`) | `NOT NULL` | |
| `GiaBan` | 5 | `decimal(18,0)` | `NOT NULL` | `CK_HANGHOA_GIABAN: [GiaBan] >= (0)` |
| `LoaiQuanLyHSD` | 6 | `varchar(20)` | `NOT NULL` | `CK_HANGHOA_HSD: IN ('CO_HSD', 'KHONG_HSD')` |
| `TrangThai` | 7 | `bit` | `NOT NULL` | `DEFAULT ((1))` |
| `MaVach` | 8 | `varchar(64)` (`max_length=64`) | `NULL` | **Không có `UNIQUE`**; seed hiện tại có **100/100 dòng `NULL`** |
| `SysStartTime` | 9 | `datetime2(7)` | `NOT NULL` | `AS_ROW_START` (`PERIOD FOR SYSTEM_TIME`) |
| `SysEndTime` | 10 | `datetime2(7)` | `NOT NULL` | `AS_ROW_END` (mọi dòng hiện hành = `9999-12-31 23:59:59.9999999`) |

---

## 2. Khung 6 bước để Vân tự điền bài chứng minh

### Bước 1 — Chốt quan hệ $R$ và phạm vi xét
*(Tự viết rõ em đang xét **phép chiếu 8 cột nghiệp vụ** tại một thời điểm snapshot $t$, hay xét **toàn bộ 10 cột vật lý** có `PERIOD FOR SYSTEM_TIME`.)*

- Phạm vi 1 (8 cột nghiệp vụ tại thời điểm $t$):  
  `R_nghiep_vu = { ......................................................... }`
- Phạm vi 2 (10 cột vật lý hiện hành):  
  `R_vat_ly    = { ......................................................... }`

### Bước 2 — Đề xuất tập phụ thuộc hàm $F$ (và phản ví dụ bác bỏ)
*(Với mỗi FD em giữ lại, ghi căn cứ `PK` / quy tắc nghiệp vụ. Với mỗi FD em bác bỏ, tự tạo 2 dòng hợp lệ không vi phạm `CHECK`/`FK` có cùng vế trái nhưng khác vế phải.)*

| FD xét | Giữ hay bác bỏ? | Căn cứ (`PK` / `BR`) hoặc phản ví dụ 2 dòng hợp lệ |
|---|---|---|
| `MaHangHoa → TenHangHoa, MaDanhMuc, DonViTinh, GiaBan, LoaiQuanLyHSD, TrangThai, MaVach` | `[ ] Giữ / [ ] Bác` | `...` |
| `MaVach → MaHangHoa` | `[ ] Giữ / [ ] Bác` | *(Gợi ý: kiểm tra `NULL`, thiếu `UNIQUE`, 100/100 dòng seed NULL)* |
| `TenHangHoa → MaHangHoa` | `[ ] Giữ / [ ] Bác` | *(Gợi ý: 2 mặt hàng trùng tên khác mã/cỡ/quy cách?)* |
| `MaDanhMuc → DonViTinh` | `[ ] Giữ / [ ] Bác` | `...` |
| `MaDanhMuc → GiaBan` | `[ ] Giữ / [ ] Bác` | `...` |
| `MaDanhMuc → LoaiQuanLyHSD` | `[ ] Giữ / [ ] Bác` | `...` |
| `∅ → SysEndTime` *(chỉ xét ở `R_vat_ly`)* | `[ ] Giữ / [ ] Bác` | *(Gợi ý: giá trị cột `SysEndTime` trên mọi dòng hiện hành)* |
| `MaHangHoa → SysStartTime, SysEndTime` *(chỉ xét ở `R_vat_ly`)* | `[ ] Giữ / [ ] Bác` | `...` |

### Bước 3 — Tính bao đóng $X^+$ và tìm mọi khóa ứng viên
- Với tập $X = \{\text{MaHangHoa}\}$:  
  $X_0 = \{\text{MaHangHoa}\}$  
  $X_1 = \{ \dots \}$  
  Kết luận $X^+ = \dots$
- Kiểm tra tính tối thiểu: có thể bỏ `MaHangHoa` được không? `∅^+ = ...`
- **Tự kiểm tra:** Ngoài `{MaHangHoa}`, có thuộc tính hoặc tổ hợp nào khác có bao đóng bằng toàn bộ $R$ không? (Nếu nêu `MaVach`, giải thích vì sao **mâu thuẫn hoặc khớp** với DDL thực tế!)
- **Tập khóa ứng viên kết luận:** `CK = { ... }`
- **Thuộc tính nguyên tố:** `...` | **Thuộc tính không nguyên tố:** `...`

### Bước 4 — Kiểm tra tuần tự 1NF → 2NF → 3NF
- **1NF:** Mọi giá trị cột có nguyên tử không? Có nhóm lặp không? Có khóa phân biệt dòng không?  
  *(Bài tự viết của Vân):* `.........................................................`
- **2NF:** Có khóa ứng viên ghép (`≥ 2` cột) nào không? Có phụ thuộc bộ phận nào từ tập con thực sự của khóa đến thuộc tính không nguyên tố không?  
  *(Bài tự viết của Vân):* `.........................................................`
- **3NF:** Liệt kê **từng FD không tầm thường $X \to A$ ($A \notin X$) trong $F$**, kiểm tra 1 trong 2 điều kiện:
  1. $X$ là **siêu khóa** ($X^+ = R$), **hoặc**
  2. $A$ là **thuộc tính nguyên tố**.

  | FD $X \to A$ | $X$ là siêu khóa? | $A$ nguyên tố? | Vi phạm 3NF? |
  |---|---|---|---|
  | `...` | `[ ]` | `[ ]` | `[ ]` |
  | `∅ → SysEndTime` *(ở `R_vat_ly`)* | `[ ]` | `[ ]` | `[ ]` |

### Bước 5 — Ghi rõ giả định nghiệp vụ & bẫy vấn đáp
Tự trả lời ngắn gọn 3 câu hỏi trước khi nộp:
1. Vì sao khi xét giá thay đổi theo thời gian (Q16), **không** được gộp hai thời điểm khác nhau của `HH001` vào cùng bảng hiện hành rồi kết luận `MaHangHoa ↛ GiaBan`?
2. `HANG_HOA_HISTORY` khác `HANG_HOA` thế nào về khóa ứng viên và chuẩn hóa? (Dẫn chứng `04_edge_case_harness.sql` `EC-09` và `05_q01_q06_q07_q16_edge_cases.sql` `Q16-EC2B`.)
3. Nếu tương lai muốn `MaVach` là khóa ứng viên hợp lệ cho hàng có mã vạch, cần thêm ràng buộc DDL gì (gợi ý: filtered unique index `WHERE MaVach IS NOT NULL`) và điều đó ảnh hưởng thế nào đến dữ liệu seed hiện tại?

### Bước 6 — Tự kết luận & minh bạch hỗ trợ AI
- **Kết luận cho `R_nghiep_vu` (8 cột, tại snapshot $t$):** `................................`
- **Kết luận cho `R_vat_ly` (10 cột hiện hành, gồm `PERIOD`):** `................................`
- **Ghi chú sử dụng AI:** Ghi rõ phần nào Vân tự làm (lập $F$, tính bao đóng, chọn phản ví dụ, viết kết luận) và phần nào dùng AI để tra DDL / dựng phiếu kiểm tra chéo.

---

> Khi Vân hoàn thành phiếu trên (có thể điền vào bản sao riêng hoặc trả lời trực tiếp), nhờ **Hương (`@maihuong2056`)** kiểm tra chéo theo `PHAN-CONG.md` và Issue #4.
