# Checklist phát hành

> **Mốc lịch sử Core 020.** Các số liệu 18 migration và cổng 5121 bên dưới thuộc lần kiểm tra cũ. [Biên bản Core 021](../report/k75/evidence/integration-021.txt) ngày 21/12/2026 dùng cổng 5122. Bản tích hợp có 11 migration nền và 8 migration Web. Chưa chạy lại trên bản gộp ngày 30/12/2026.

| Hạng mục | Kết quả | Đối chiếu |
|---|---|---|
| Git và xung đột hiện tại | PASS | 01, main là merge-base |
| Cấu hình mẫu, ignore và bí mật | PASS | 02, chỉ tập dự kiến commit |
| README, SQL, Docker, script demo và bộ test | PASS | Có trong tập 350 tệp |
| Cài mới, seed nền, kết nối, đăng nhập và smoke | PASS | 03 |
| Testcontainers | PASS | 28 đạt, 0 lỗi, 0 bỏ qua, cả clean.trx của bản local và Docker5121.trx của clone |
| Seed lại demo, phục hồi, benchmark lớn và chạy lại nghiệm thu cũ | NOT RUN | Ngoài đợt này |
| Duyệt đồng bộ nhánh | PASS | Sáu nhóm và PR nháp có điều kiện |
| Clone 12348b8, Docker Compose và HTTP | PASS | 18 migration, 20 mục HTTP trên 5121 |
| Khôi phục 5114 và 5116 | PASS | SQL và web healthy, 5/5 chỉ số demo khớp |
| PR #9 | PASS | Đã cập nhật kết quả và giữ trạng thái nháp |
| Merge và tag | NOT RUN | Chưa phê duyệt |

Trước khi chốt, kiểm tra git status, diff staged, các nhánh trên origin và kết quả quét lần cuối. Không đưa log, thông tin đăng nhập, backup hay volume vào hồ sơ Git.
