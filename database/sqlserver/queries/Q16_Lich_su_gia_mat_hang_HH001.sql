-- Q16 • Lịch sử giá mặt hàng HH001
SET NOCOUNT ON;

SELECT
    MaHangHoa,
    GiaBan,
    SysStartTime,
    SysEndTime
FROM dbo.HANG_HOA FOR SYSTEM_TIME ALL
WHERE MaHangHoa = 'HH001'
ORDER BY SysStartTime;
