/* =====================================================================
   Mini MES - 02_seed.sql
   Dữ liệu mẫu nhỏ để thử truy vấn. Chạy SAU 01_create_tables.sql.
   (Dữ liệu lớn cho ScanLog sẽ làm ở Ngày 2.)
   ===================================================================== */

USE MiniMES;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

/* Product */
INSERT INTO dbo.Product (ProductCode, ProductName) VALUES
    ('PCB-A100', N'Bo mạch điều khiển A100'),
    ('PWR-B200', N'Bộ nguồn B200');

/* Station */
INSERT INTO dbo.Station (StationCode, StationName, StationType) VALUES
    ('ASM-01', N'Lắp ráp 1',            'ASSEMBLY'),
    ('FCT-01', N'Kiểm tra chức năng 1', 'TEST'),
    ('VI-01',  N'Kiểm tra ngoại quan',  'INSPECTION'),
    ('PKG-01', N'Đóng gói',             'PACKING');

/* Route + RouteStep */
INSERT INTO dbo.[Route] (RouteCode, RouteName, ProductId)
SELECT 'RT-A100', N'Quy trình A100', ProductId FROM dbo.Product WHERE ProductCode = 'PCB-A100'
UNION ALL
SELECT 'RT-B200', N'Quy trình B200', ProductId FROM dbo.Product WHERE ProductCode = 'PWR-B200';

-- A100: ASM -> FCT -> VI -> PKG ; B200: ASM -> FCT -> PKG
INSERT INTO dbo.RouteStep (RouteId, StepNo, StationId)
SELECT r.RouteId, v.StepNo, s.StationId
FROM (VALUES
        ('RT-A100', 1, 'ASM-01'),
        ('RT-A100', 2, 'FCT-01'),
        ('RT-A100', 3, 'VI-01'),
        ('RT-A100', 4, 'PKG-01'),
        ('RT-B200', 1, 'ASM-01'),
        ('RT-B200', 2, 'FCT-01'),
        ('RT-B200', 3, 'PKG-01')
     ) AS v (RouteCode, StepNo, StationCode)
JOIN dbo.[Route]  r ON r.RouteCode   = v.RouteCode
JOIN dbo.Station  s ON s.StationCode = v.StationCode;

/* WorkOrder */
INSERT INTO dbo.WorkOrder (WorkOrderNo, ProductId, RouteId, PlannedQty, Status, DueDate, ReleasedAt)
SELECT 'WO2412-001', p.ProductId, r.RouteId, 5, 'InProgress', '2026-12-31', SYSUTCDATETIME()
FROM dbo.Product p JOIN dbo.[Route] r ON r.ProductId = p.ProductId
WHERE p.ProductCode = 'PCB-A100'
UNION ALL
SELECT 'WO2412-002', p.ProductId, r.RouteId, 3, 'Created', '2027-01-05', NULL
FROM dbo.Product p JOIN dbo.[Route] r ON r.ProductId = p.ProductId
WHERE p.ProductCode = 'PWR-B200';

/* SerialUnit cho WO2412-001 (đã phát hành) */
INSERT INTO dbo.SerialUnit (SerialNumber, WorkOrderId, LastPassedStepNo, Status, CompletedAt)
SELECT v.SerialNumber, w.WorkOrderId, v.LastPassedStepNo, v.Status,
       CASE WHEN v.Status = 'Completed' THEN SYSUTCDATETIME() END
FROM (VALUES
        ('WO2412-001-0001', 4, 'Completed'),
        ('WO2412-001-0002', 2, 'InProcess'),
        ('WO2412-001-0003', 1, 'Failed'),
        ('WO2412-001-0004', 1, 'InProcess'),
        ('WO2412-001-0005', 0, 'New')
     ) AS v (SerialNumber, LastPassedStepNo, Status)
CROSS JOIN dbo.WorkOrder w
WHERE w.WorkOrderNo = 'WO2412-001';

/* ScanLog: lịch sử quét (thời gian tương đối so với hiện tại) */
DECLARE @now DATETIME2(3) = SYSUTCDATETIME();

INSERT INTO dbo.ScanLog (SerialUnitId, StationId, StepNo, Result, Message, OperatorCode, ScannedAt)
SELECT su.SerialUnitId, st.StationId, v.StepNo, v.Result, v.Message, v.OperatorCode,
       DATEADD(MINUTE, -v.MinutesAgo, @now)
FROM (VALUES
        -- serial 0001: đi hết 4 trạm
        ('WO2412-001-0001', 'ASM-01', 1,    'PASS',     NULL,                         'OP01', 120),
        ('WO2412-001-0001', 'FCT-01', 2,    'PASS',     NULL,                         'OP02', 100),
        ('WO2412-001-0001', 'VI-01',  3,    'PASS',     NULL,                         'OP03',  80),
        ('WO2412-001-0001', 'PKG-01', 4,    'PASS',     NULL,                         'OP04',  60),
        -- serial 0002: qua ASM, FCT
        ('WO2412-001-0002', 'ASM-01', 1,    'PASS',     NULL,                         'OP01', 110),
        ('WO2412-001-0002', 'FCT-01', 2,    'PASS',     NULL,                         'OP02',  90),
        -- serial 0003: qua ASM, lỗi tại FCT
        ('WO2412-001-0003', 'ASM-01', 1,    'PASS',     NULL,                         'OP01', 105),
        ('WO2412-001-0003', 'FCT-01', 2,    'FAIL',     N'Không lên nguồn',           'OP02',  85),
        -- serial 0004: qua ASM, thử quét thẳng VI (bỏ qua FCT) -> bị chặn
        ('WO2412-001-0004', 'ASM-01', 1,    'PASS',     NULL,                         'OP01', 100),
        ('WO2412-001-0004', 'VI-01',  3,    'REJECTED', N'Bỏ qua trạm trước: FCT-01', 'OP03',  70)
     ) AS v (SerialNumber, StationCode, StepNo, Result, Message, OperatorCode, MinutesAgo)
JOIN dbo.SerialUnit su ON su.SerialNumber = v.SerialNumber
JOIN dbo.Station    st ON st.StationCode  = v.StationCode;

/* Defect cho lần FAIL của serial 0003 */
INSERT INTO dbo.Defect (SerialUnitId, ScanLogId, StationId, DefectCode, Description, CreatedAt)
SELECT sl.SerialUnitId, sl.ScanLogId, sl.StationId, 'PWR-NO-BOOT', N'Bo mạch không lên nguồn khi cấp 12V', sl.ScannedAt
FROM dbo.ScanLog sl
JOIN dbo.SerialUnit su ON su.SerialUnitId = sl.SerialUnitId
WHERE su.SerialNumber = 'WO2412-001-0003' AND sl.Result = 'FAIL';

COMMIT TRANSACTION;

PRINT N'MiniMES: nạp dữ liệu mẫu xong.';
GO
