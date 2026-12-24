/* =====================================================================
   Mini MES - 01_create_tables.sql
   Tạo database MiniMES và 8 bảng: Product, Station, [Route], RouteStep,
   WorkOrder, SerialUnit, ScanLog, Defect.
   Chạy trong SSMS (hoặc sqlcmd). Script XÓA và tạo lại database nếu đã có.
   ===================================================================== */

USE master;
GO

IF DB_ID(N'MiniMES') IS NOT NULL
BEGIN
    ALTER DATABASE MiniMES SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE MiniMES;
END
GO

CREATE DATABASE MiniMES;
GO

USE MiniMES;
GO

/* ---------- Product: sản phẩm ---------- */
CREATE TABLE dbo.Product (
    ProductId    INT IDENTITY(1,1) NOT NULL,
    ProductCode  VARCHAR(30)       NOT NULL,
    ProductName  NVARCHAR(200)     NOT NULL,
    IsActive     BIT               NOT NULL CONSTRAINT DF_Product_IsActive  DEFAULT (1),
    CreatedAt    DATETIME2(0)      NOT NULL CONSTRAINT DF_Product_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Product PRIMARY KEY (ProductId),
    CONSTRAINT UQ_Product_ProductCode UNIQUE (ProductCode)
);
GO

/* ---------- Station: trạm sản xuất ---------- */
CREATE TABLE dbo.Station (
    StationId    INT IDENTITY(1,1) NOT NULL,
    StationCode  VARCHAR(30)       NOT NULL,
    StationName  NVARCHAR(100)     NOT NULL,
    StationType  VARCHAR(20)       NOT NULL,
    IsActive     BIT               NOT NULL CONSTRAINT DF_Station_IsActive DEFAULT (1),
    CONSTRAINT PK_Station PRIMARY KEY (StationId),
    CONSTRAINT UQ_Station_StationCode UNIQUE (StationCode),
    CONSTRAINT CK_Station_StationType CHECK (StationType IN ('ASSEMBLY', 'TEST', 'INSPECTION', 'PACKING'))
);
GO

/* ---------- Route: quy trình sản xuất của một sản phẩm ---------- */
CREATE TABLE dbo.[Route] (
    RouteId      INT IDENTITY(1,1) NOT NULL,
    RouteCode    VARCHAR(30)       NOT NULL,
    RouteName    NVARCHAR(100)     NOT NULL,
    ProductId    INT               NOT NULL,
    IsActive     BIT               NOT NULL CONSTRAINT DF_Route_IsActive DEFAULT (1),
    CONSTRAINT PK_Route PRIMARY KEY (RouteId),
    CONSTRAINT UQ_Route_RouteCode UNIQUE (RouteCode),
    -- Cho phép WorkOrder tham chiếu (RouteId, ProductId) để đảm bảo Route đúng sản phẩm
    CONSTRAINT UQ_Route_RouteId_ProductId UNIQUE (RouteId, ProductId),
    CONSTRAINT FK_Route_Product FOREIGN KEY (ProductId) REFERENCES dbo.Product (ProductId)
);
GO

/* ---------- RouteStep: các bước (trạm) của Route theo thứ tự ---------- */
CREATE TABLE dbo.RouteStep (
    RouteStepId  INT IDENTITY(1,1) NOT NULL,
    RouteId      INT               NOT NULL,
    StepNo       INT               NOT NULL,
    StationId    INT               NOT NULL,
    CONSTRAINT PK_RouteStep PRIMARY KEY (RouteStepId),
    CONSTRAINT UQ_RouteStep_Route_StepNo  UNIQUE (RouteId, StepNo),
    CONSTRAINT UQ_RouteStep_Route_Station UNIQUE (RouteId, StationId),
    CONSTRAINT CK_RouteStep_StepNo CHECK (StepNo > 0),
    CONSTRAINT FK_RouteStep_Route   FOREIGN KEY (RouteId)   REFERENCES dbo.[Route] (RouteId) ON DELETE CASCADE,
    CONSTRAINT FK_RouteStep_Station FOREIGN KEY (StationId) REFERENCES dbo.Station (StationId)
);
GO

/* ---------- WorkOrder: lệnh sản xuất ---------- */
CREATE TABLE dbo.WorkOrder (
    WorkOrderId    INT IDENTITY(1,1) NOT NULL,
    WorkOrderNo    VARCHAR(30)       NOT NULL,
    ProductId      INT               NOT NULL,
    RouteId        INT               NOT NULL,
    PlannedQty     INT               NOT NULL,
    Status         VARCHAR(20)       NOT NULL CONSTRAINT DF_WorkOrder_Status DEFAULT ('Created'),
    DueDate        DATE              NULL,
    CreatedAt      DATETIME2(0)      NOT NULL CONSTRAINT DF_WorkOrder_CreatedAt DEFAULT (SYSUTCDATETIME()),
    ReleasedAt     DATETIME2(0)      NULL,
    CompletedAt    DATETIME2(0)      NULL,
    CONSTRAINT PK_WorkOrder PRIMARY KEY (WorkOrderId),
    CONSTRAINT UQ_WorkOrder_WorkOrderNo UNIQUE (WorkOrderNo),
    CONSTRAINT CK_WorkOrder_PlannedQty CHECK (PlannedQty BETWEEN 1 AND 100000),
    CONSTRAINT CK_WorkOrder_Status CHECK (Status IN ('Created', 'Released', 'InProgress', 'Completed', 'Cancelled')),
    CONSTRAINT CK_WorkOrder_CompletedAt CHECK (CompletedAt IS NULL OR CompletedAt >= CreatedAt),
    CONSTRAINT FK_WorkOrder_Product FOREIGN KEY (ProductId) REFERENCES dbo.Product (ProductId),
    -- Khóa ngoại kép: Route được chọn phải thuộc đúng ProductId của WorkOrder
    CONSTRAINT FK_WorkOrder_Route FOREIGN KEY (RouteId, ProductId) REFERENCES dbo.[Route] (RouteId, ProductId)
);
GO

/* ---------- SerialUnit: từng đơn vị sản phẩm có số serial ---------- */
CREATE TABLE dbo.SerialUnit (
    SerialUnitId      INT IDENTITY(1,1) NOT NULL,
    SerialNumber      VARCHAR(50)       NOT NULL,
    WorkOrderId       INT               NOT NULL,
    LastPassedStepNo  INT               NOT NULL CONSTRAINT DF_SerialUnit_LastPassed DEFAULT (0),
    Status            VARCHAR(20)       NOT NULL CONSTRAINT DF_SerialUnit_Status DEFAULT ('New'),
    CreatedAt         DATETIME2(0)      NOT NULL CONSTRAINT DF_SerialUnit_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CompletedAt       DATETIME2(0)      NULL,
    CONSTRAINT PK_SerialUnit PRIMARY KEY (SerialUnitId),
    CONSTRAINT UQ_SerialUnit_SerialNumber UNIQUE (SerialNumber),
    CONSTRAINT CK_SerialUnit_LastPassed CHECK (LastPassedStepNo >= 0),
    CONSTRAINT CK_SerialUnit_Status CHECK (Status IN ('New', 'InProcess', 'Failed', 'Completed', 'Scrapped')),
    CONSTRAINT FK_SerialUnit_WorkOrder FOREIGN KEY (WorkOrderId) REFERENCES dbo.WorkOrder (WorkOrderId)
);
GO

/* ---------- ScanLog: nhật ký mỗi lần quét tại trạm ---------- */
CREATE TABLE dbo.ScanLog (
    ScanLogId     BIGINT IDENTITY(1,1) NOT NULL,
    SerialUnitId  INT                  NOT NULL,
    StationId     INT                  NOT NULL,
    StepNo        INT                  NULL,      -- NULL khi trạm không thuộc Route (quét bị chặn)
    Result        VARCHAR(10)          NOT NULL,
    Message       NVARCHAR(300)        NULL,      -- lý do bị chặn, ghi chú
    OperatorCode  VARCHAR(30)          NULL,
    ScannedAt     DATETIME2(3)         NOT NULL CONSTRAINT DF_ScanLog_ScannedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ScanLog PRIMARY KEY (ScanLogId),
    CONSTRAINT CK_ScanLog_Result CHECK (Result IN ('PASS', 'FAIL', 'REJECTED')),
    CONSTRAINT FK_ScanLog_SerialUnit FOREIGN KEY (SerialUnitId) REFERENCES dbo.SerialUnit (SerialUnitId),
    CONSTRAINT FK_ScanLog_Station    FOREIGN KEY (StationId)    REFERENCES dbo.Station (StationId)
);
GO

/* ---------- Defect: lỗi phát hiện tại trạm ---------- */
CREATE TABLE dbo.Defect (
    DefectId      INT IDENTITY(1,1) NOT NULL,
    SerialUnitId  INT               NOT NULL,
    ScanLogId     BIGINT            NOT NULL,
    StationId     INT               NOT NULL,
    DefectCode    VARCHAR(30)       NOT NULL,
    Description   NVARCHAR(300)     NULL,
    Status        VARCHAR(20)       NOT NULL CONSTRAINT DF_Defect_Status DEFAULT ('Open'),
    CreatedAt     DATETIME2(0)      NOT NULL CONSTRAINT DF_Defect_CreatedAt DEFAULT (SYSUTCDATETIME()),
    ResolvedAt    DATETIME2(0)      NULL,
    CONSTRAINT PK_Defect PRIMARY KEY (DefectId),
    CONSTRAINT CK_Defect_Status CHECK (Status IN ('Open', 'Repaired', 'Scrapped')),
    CONSTRAINT CK_Defect_Resolved CHECK (
        (Status = 'Open' AND ResolvedAt IS NULL) OR
        (Status <> 'Open' AND ResolvedAt IS NOT NULL AND ResolvedAt >= CreatedAt)
    ),
    CONSTRAINT FK_Defect_SerialUnit FOREIGN KEY (SerialUnitId) REFERENCES dbo.SerialUnit (SerialUnitId),
    CONSTRAINT FK_Defect_ScanLog    FOREIGN KEY (ScanLogId)    REFERENCES dbo.ScanLog (ScanLogId),
    CONSTRAINT FK_Defect_Station    FOREIGN KEY (StationId)    REFERENCES dbo.Station (StationId)
);
GO

/* ---------- Index cho các truy vấn hay dùng ---------- */

-- Lịch sử quét của một serial (màn hình truy vết)
CREATE NONCLUSTERED INDEX IX_ScanLog_SerialUnit_ScannedAt
    ON dbo.ScanLog (SerialUnitId, ScannedAt);

-- Báo cáo yield theo trạm trong khoảng thời gian
CREATE NONCLUSTERED INDEX IX_ScanLog_Station_ScannedAt
    ON dbo.ScanLog (StationId, ScannedAt)
    INCLUDE (Result);

-- Danh sách serial của một WorkOrder, đếm WIP theo trạng thái
CREATE NONCLUSTERED INDEX IX_SerialUnit_WorkOrder_Status
    ON dbo.SerialUnit (WorkOrderId, Status)
    INCLUDE (LastPassedStepNo);

-- Lọc WorkOrder theo trạng thái trên trang quản lý
CREATE NONCLUSTERED INDEX IX_WorkOrder_Status
    ON dbo.WorkOrder (Status)
    INCLUDE (WorkOrderNo, ProductId, DueDate);

-- Top lỗi theo mã trong khoảng thời gian
CREATE NONCLUSTERED INDEX IX_Defect_CreatedAt_DefectCode
    ON dbo.Defect (CreatedAt, DefectCode);

-- Khóa ngoại hay JOIN
CREATE NONCLUSTERED INDEX IX_Defect_SerialUnit ON dbo.Defect (SerialUnitId);
CREATE NONCLUSTERED INDEX IX_RouteStep_Station ON dbo.RouteStep (StationId);
GO

PRINT N'MiniMES: tạo bảng xong.';
GO
