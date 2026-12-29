-- Q14 • Chênh lệch khi chuyển kho
SET NOCOUNT ON;

SELECT
    p.MaPhieuChuyen,
    d.MaHangHoa,
    c.SoLuongKiemDem,
    c.SoLuongThatThoat,
    c.TrangThaiXuLy
FROM dbo.CHENH_LECH_CHUYEN_KHO c
JOIN dbo.CHI_TIET_CHUYEN_KHO d
    ON d.MaChiTietChuyen = c.MaChiTietChuyen
JOIN dbo.PHIEU_CHUYEN_KHO p
    ON p.MaPhieuChuyen = d.MaPhieuChuyen;
