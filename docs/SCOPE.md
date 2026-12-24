# Phạm vi dự án Mini MES (14 ngày)

## 1. Bài toán

Một xưởng lắp ráp sản xuất theo **lệnh sản xuất** (Work Order). Mỗi đơn vị sản phẩm có một **số serial** duy nhất và phải đi qua các **trạm** theo đúng thứ tự của **quy trình** (Route), ví dụ: Lắp ráp → Kiểm tra chức năng → Kiểm tra ngoại quan → Đóng gói.

Hệ thống cần:
- biết mỗi serial đang ở trạm nào (WIP);
- chặn quét sai trạm, sai thứ tự hoặc quét lại trạm đã qua;
- ghi lại mọi lần quét và mọi lỗi để báo cáo yield và lỗi thường gặp.

## 2. Trong phạm vi (sẽ làm trong 14 ngày)

**Dữ liệu (SQL Server)**
- 8 bảng: Product, Station, Route, RouteStep, WorkOrder, SerialUnit, ScanLog, Defect.
- Khóa chính, khóa ngoại, UNIQUE, CHECK; index cho truy vấn hay dùng.
- Dữ liệu mẫu lớn cho ScanLog để luyện tối ưu truy vấn.
- Truy vấn báo cáo: WIP theo trạm, yield theo ngày/trạm, top lỗi.

**Web API (ASP.NET Core)**
- CRUD: Product, Station, Route (kèm RouteStep), WorkOrder.
- Phát hành Work Order → sinh danh sách SerialUnit.
- API quét serial tại trạm (kết quả PASS/FAIL), có kiểm tra Route.
- Ghi Defect khi FAIL; trả mã HTTP đúng (200, 400, 404, 409).
- Swagger.

**Web quản lý (ASP.NET Core MVC)**
- Danh sách, tạo, sửa Work Order; xem serial của một Work Order.

**Dashboard (jQuery + AJAX)**
- WIP theo trạm, yield, lỗi mới nhất; tự làm mới định kỳ; bộ lọc.

**Ứng dụng trạm (WinForms)**
- Chọn trạm, nhập/quét serial, gọi API, hiện kết quả đạt/lỗi.

**Chất lượng**
- xUnit cho logic kiểm tra Route; vài integration test cho API.
- GitHub Actions chạy build + test; làm việc qua Pull Request.
- README, ERD, AI_LOG.md.

## 3. Ngoài phạm vi (chưa làm)

- Đăng nhập, phân quyền người dùng (chỉ lưu mã công nhân dạng text).
- Sửa chữa (repair) phức tạp: serial lỗi chỉ được đánh dấu Failed, ghi Defect, có thể đánh dấu đã sửa thủ công.
- Nhiều phiên bản Route chạy song song, Route rẽ nhánh hoặc trạm tùy chọn.
- Quản lý vật tư (BOM), tồn kho, kế hoạch sản xuất, ca làm việc.
- Kết nối thiết bị thật (máy quét, PLC); máy quét được giả lập bằng ô nhập.
- Triển khai lên cloud; chạy local là đủ.
- WebForms (chỉ làm nếu còn thời gian, cần .NET Framework trên Windows).

## 4. Luồng nghiệp vụ chính

```mermaid
flowchart LR
    A[Tạo WorkOrder<br/>Status = Created] --> B[Phát hành<br/>Status = Released]
    B --> C[Sinh N SerialUnit<br/>Status = New]
    C --> D[Quét serial tại Station]
    D --> E{Hợp lệ?}
    E -- Không --> F[Ghi ScanLog REJECTED<br/>trả lỗi cho trạm]
    E -- Có, PASS --> G[Ghi ScanLog PASS<br/>tăng LastPassedStepNo]
    E -- Có, FAIL --> H[Ghi ScanLog FAIL<br/>ghi Defect, SerialUnit = Failed]
    G --> I{Trạm cuối?}
    I -- Chưa --> D
    I -- Rồi --> J[SerialUnit = Completed]
    J --> K{Mọi serial xong?}
    K -- Rồi --> L[WorkOrder = Completed]
```

1. **Tạo WorkOrder**: chọn Product và Route của Product đó, nhập số lượng kế hoạch.
2. **Phát hành**: WorkOrder chuyển sang `Released`, hệ thống sinh đúng `PlannedQty` serial (ví dụ `WO2412-0001`).
3. **Quét tại trạm**: trạm gửi `SerialNumber`, `StationCode`, kết quả `PASS/FAIL`, mã công nhân.
4. **Kiểm tra trước khi ghi** (logic trung tâm, sẽ có xUnit test):
   - Serial tồn tại? (không → 404)
   - WorkOrder của serial đang `Released` hoặc `InProgress`? (không → 409)
   - Serial chưa `Completed`, `Failed` hoặc `Scrapped`? (không → 409)
   - Trạm này có trong Route của WorkOrder? (không → 400 *sai trạm*)
   - StepNo của trạm = `LastPassedStepNo + 1`? (nhỏ hơn → 409 *đã qua trạm*; lớn hơn → 409 *bỏ qua trạm trước*)
5. **Ghi kết quả**:
   - Lần quét bị chặn vẫn ghi ScanLog với `Result = REJECTED` để truy vết.
   - `PASS`: ghi ScanLog, tăng `LastPassedStepNo`; nếu là bước cuối → serial `Completed`.
   - `FAIL`: ghi ScanLog, ghi Defect (mã lỗi, mô tả), serial `Failed`.
   - Quét đầu tiên của một WorkOrder chuyển nó sang `InProgress`; khi mọi serial đã `Completed` hoặc `Scrapped` → `Completed`.

## 5. Định nghĩa báo cáo

- **WIP theo trạm**: số serial đang `InProcess` có bước kế tiếp là trạm đó.
- **First-pass yield của một trạm**: số lần PASS / (PASS + FAIL) tại trạm, không tính REJECTED.
- **Top lỗi**: đếm Defect theo `DefectCode` trong khoảng thời gian chọn.

## 6. Tiêu chí hoàn thành

- Chạy được toàn bộ luồng trên máy local: tạo WO → phát hành → quét bằng WinForms → thấy dashboard cập nhật.
- Các quy tắc chặn ở mục 4 đều có test.
- README hướng dẫn cài và chạy được từ đầu.
