# ERD – Mini MES

7 thực thể nghiệp vụ (Product, Route, Station, WorkOrder, SerialUnit, ScanLog, Defect) cộng **1 bảng nối RouteStep**, tổng 8 bảng. Script tương ứng: [`db/01_create_tables.sql`](../db/01_create_tables.sql).

```mermaid
erDiagram
    Product ||--o{ Route : "có"
    Product ||--o{ WorkOrder : "được sản xuất qua"
    Route ||--|{ RouteStep : "gồm các bước"
    Station ||--o{ RouteStep : "nằm trong"
    Route ||--o{ WorkOrder : "được dùng bởi"
    WorkOrder ||--o{ SerialUnit : "sinh ra"
    SerialUnit ||--o{ ScanLog : "được quét"
    Station ||--o{ ScanLog : "ghi nhận"
    SerialUnit ||--o{ Defect : "có"
    ScanLog ||--o| Defect : "phát sinh"
    Station ||--o{ Defect : "phát hiện tại"

    Product {
        int ProductId PK
        varchar ProductCode UK
        nvarchar ProductName
        bit IsActive
        datetime2 CreatedAt
    }
    Station {
        int StationId PK
        varchar StationCode UK
        nvarchar StationName
        varchar StationType "ASSEMBLY | TEST | INSPECTION | PACKING"
        bit IsActive
    }
    Route {
        int RouteId PK
        varchar RouteCode UK
        nvarchar RouteName
        int ProductId FK
        bit IsActive
    }
    RouteStep {
        int RouteStepId PK
        int RouteId FK "UK cùng StepNo; UK cùng StationId"
        int StepNo "lớn hơn 0"
        int StationId FK
    }
    WorkOrder {
        int WorkOrderId PK
        varchar WorkOrderNo UK
        int ProductId FK
        int RouteId FK "FK kép (RouteId, ProductId)"
        int PlannedQty "1 đến 100000"
        varchar Status "Created | Released | InProgress | Completed | Cancelled"
        date DueDate
        datetime2 CreatedAt
        datetime2 ReleasedAt
        datetime2 CompletedAt
    }
    SerialUnit {
        int SerialUnitId PK
        varchar SerialNumber UK
        int WorkOrderId FK
        int LastPassedStepNo "0 = chưa qua trạm nào"
        varchar Status "New | InProcess | Failed | Completed | Scrapped"
        datetime2 CreatedAt
        datetime2 CompletedAt
    }
    ScanLog {
        bigint ScanLogId PK
        int SerialUnitId FK
        int StationId FK
        int StepNo "NULL nếu trạm không thuộc Route"
        varchar Result "PASS | FAIL | REJECTED"
        nvarchar Message
        varchar OperatorCode
        datetime2 ScannedAt
    }
    Defect {
        int DefectId PK
        int SerialUnitId FK
        bigint ScanLogId FK
        int StationId FK
        varchar DefectCode
        nvarchar Description
        varchar Status "Open | Repaired | Scrapped"
        datetime2 CreatedAt
        datetime2 ResolvedAt
    }
```

> Mermaid hiển thị trực tiếp trên GitHub. Ký hiệu: `PK` khóa chính, `FK` khóa ngoại, `UK` duy nhất.
> `||--o{` = một – nhiều (có thể 0), `||--|{` = một – nhiều (ít nhất 1), `||--o|` = một – không hoặc một.

## Giải thích từng bảng

| Bảng | Ý nghĩa | Ghi chú thiết kế |
|---|---|---|
| **Product** | Sản phẩm được sản xuất (ví dụ bo mạch A100). | `ProductCode` duy nhất, dùng làm mã nghiệp vụ; `ProductId` là khóa thay thế. |
| **Station** | Trạm trên dây chuyền (lắp ráp, test, kiểm tra, đóng gói). | `StationType` giới hạn bằng CHECK. Ứng dụng WinForms đăng nhập theo `StationCode`. |
| **Route** | Quy trình sản xuất của một sản phẩm. | Một Product có thể có nhiều Route; trong 14 ngày chỉ dùng một Route đang hoạt động. |
| **RouteStep** | Bảng nối Route – Station kèm **thứ tự** `StepNo`. | Xem lý do bên dưới. |
| **WorkOrder** | Lệnh sản xuất: làm bao nhiêu cái, theo Route nào, hạn khi nào. | Vòng đời qua `Status`. Khóa ngoại kép đảm bảo Route thuộc đúng Product. |
| **SerialUnit** | Từng đơn vị sản phẩm, có số serial duy nhất. | `LastPassedStepNo` cho biết đã qua tới bước nào. |
| **ScanLog** | Mỗi lần quét tại trạm, kể cả lần bị chặn. | Bảng lớn nhất, chỉ thêm mới (append-only), khóa `BIGINT`. |
| **Defect** | Lỗi được ghi khi một lần quét có kết quả FAIL. | Gắn với đúng `ScanLog` gây ra lỗi; `ResolvedAt` bắt buộc khi đã xử lý. |

## Các quyết định thiết kế

**1. Vì sao cần bảng RouteStep?**
Route và Station là quan hệ **nhiều – nhiều**: một Route đi qua nhiều trạm, một trạm (ví dụ FCT-01) nằm trong nhiều Route. Quan hệ này còn có thuộc tính riêng là **thứ tự** (`StepNo`). Vì vậy cần một bảng nối thay vì lưu danh sách trạm dạng chuỗi trong Route. Hai ràng buộc UNIQUE `(RouteId, StepNo)` và `(RouteId, StationId)` đảm bảo mỗi bước có một trạm và mỗi trạm chỉ xuất hiện một lần trong Route.

**2. Vì sao WorkOrder có cả ProductId và RouteId, lại dùng khóa ngoại kép?**
Lưu `ProductId` để lọc, báo cáo nhanh theo sản phẩm mà không cần JOIN qua Route. Nhưng như vậy có nguy cơ chọn Route của sản phẩm khác. Khóa ngoại `(RouteId, ProductId) → Route(RouteId, ProductId)` cho cơ sở dữ liệu tự chặn trường hợp đó.

**3. Vì sao SerialUnit lưu LastPassedStepNo?**
Đây là dữ liệu dư (có thể tính lại từ ScanLog), chấp nhận để mỗi lần quét chỉ cần so sánh `StepNo của trạm = LastPassedStepNo + 1` thay vì đọc lại toàn bộ lịch sử quét. Khi ghi ScanLog PASS và tăng `LastPassedStepNo` phải nằm trong **cùng một transaction**.

**4. Vì sao ghi cả lần quét bị chặn (REJECTED)?**
Để truy vết: biết trạm nào hay quét sai, công nhân nào cần hướng dẫn lại. Yield chỉ tính PASS và FAIL.

**5. Vì sao ScanLog lưu StepNo mà không tham chiếu RouteStepId?**
Route có thể được sửa sau này; lưu lại `StepNo` tại thời điểm quét giữ nguyên lịch sử. Lần quét bị chặn vì trạm không thuộc Route thì `StepNo = NULL`.

**6. Index**
- `ScanLog (SerialUnitId, ScannedAt)`: xem lịch sử một serial.
- `ScanLog (StationId, ScannedAt) INCLUDE (Result)`: yield theo trạm trong khoảng thời gian.
- `SerialUnit (WorkOrderId, Status)`: đếm WIP, xem serial của một lệnh.
- `WorkOrder (Status)`, `Defect (CreatedAt, DefectCode)`, và index cho các khóa ngoại hay JOIN.
Ngày 9 sẽ đo lại bằng Execution Plan trên dữ liệu lớn để quyết định giữ, bỏ hay sửa.

## Câu hỏi để bạn tự xem lại

- Có cần bảng **Operator** (công nhân) thay vì lưu `OperatorCode` dạng text không?
- Serial lỗi sau khi sửa có được quét lại trạm đó không? (Hiện tại: ngoài phạm vi.)
- Thời gian lưu theo UTC (`SYSUTCDATETIME`); giao diện sẽ đổi sang giờ Việt Nam.
