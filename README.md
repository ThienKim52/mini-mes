# Mini MES – Hệ thống quản lý sản xuất tại xưởng (mini)

> Dự án portfolio cá nhân, xây dựng trong 14 ngày (18/12 – 31/12/2026).
> Trạng thái: **đang phát triển** – Ngày 1/14.

## 1. Mục tiêu

Mô phỏng một hệ thống MES / Shop Floor nhỏ:

- Quản lý **lệnh sản xuất** (Work Order) cho từng **sản phẩm** (Product).
- Mỗi sản phẩm có **số serial** (Serial Unit) đi qua các **trạm** (Station) theo một **quy trình** (Route).
- Công nhân **quét serial** tại trạm; hệ thống **chặn** nếu quét sai trạm hoặc sai thứ tự, ghi **nhật ký quét** (Scan Log) và **lỗi** (Defect).
- Báo cáo **WIP** (hàng đang dở theo trạm), **yield** (tỉ lệ đạt) và **lỗi thường gặp**.

Chi tiết phạm vi: [docs/SCOPE.md](docs/SCOPE.md) · Thiết kế dữ liệu: [docs/ERD.md](docs/ERD.md)

## 2. Công nghệ (dự kiến)

| Thành phần | Công nghệ |
|---|---|
| Cơ sở dữ liệu | Microsoft SQL Server, T-SQL, stored procedure, index |
| Backend API | ASP.NET Core Web API (.NET 8), Entity Framework Core, Swagger |
| Web quản lý | ASP.NET Core MVC (Razor), HTML5, CSS3, Bootstrap |
| Dashboard | JavaScript, jQuery, AJAX |
| Ứng dụng trạm quét | WinForms (.NET 8), HttpClient gọi REST API |
| Kiểm thử | xUnit |
| CI | GitHub Actions (build + test) |
| Công cụ AI | Ghi lại trong [AI_LOG.md](AI_LOG.md) |

## 3. Cấu trúc thư mục (dự kiến)

```
mini-mes/
├── db/                      # Script SQL Server (tạo bảng, dữ liệu mẫu, truy vấn báo cáo)
├── docs/                    # SCOPE.md, ERD.md, sơ đồ, ảnh chụp màn hình
├── src/
│   ├── MiniMes.Api/         # ASP.NET Core Web API
│   ├── MiniMes.Web/         # ASP.NET Core MVC + dashboard jQuery/AJAX
│   ├── MiniMes.Station/     # WinForms – ứng dụng trạm quét
│   └── MiniMes.Core/        # Entity, logic nghiệp vụ (kiểm tra Route...)
├── tests/
│   └── MiniMes.Tests/       # xUnit
├── .github/workflows/       # GitHub Actions
├── AI_LOG.md
└── README.md
```

## 4. Tính năng theo lộ trình

- [x] Ngày 1 – Môi trường, repo, phạm vi, ERD, script tạo bảng SQL Server
- [ ] Ngày 2 – Dữ liệu mẫu lớn cho ScanLog, truy vấn JOIN báo cáo
- [ ] Ngày 3 – Web API + EF Core, CRUD Product / Station / WorkOrder, Swagger
- [ ] Ngày 4 – API quét serial: kiểm tra Route, ghi ScanLog, ghi Defect
- [ ] Ngày 5 – MVC: quản lý Work Order
- [ ] Ngày 6 – Dashboard jQuery + AJAX (WIP, yield, lỗi mới)
- [ ] Ngày 7 – Ngày bù, dọn code
- [ ] Ngày 8 – WinForms trạm quét
- [ ] Ngày 9 – Tối ưu SQL (Execution Plan, index, stored procedure)
- [ ] Ngày 10 – xUnit test, debug
- [ ] Ngày 11 – Review bảo mật, Pull Request, GitHub Actions
- [ ] Ngày 12 – Hoàn thiện tài liệu
- [ ] Ngày 13–14 – Cập nhật CV, chuẩn bị phỏng vấn

## 5. Cách chạy

### Cơ sở dữ liệu
1. Mở SSMS, kết nối tới SQL Server trên máy.
2. Chạy `db/01_create_tables.sql` rồi `db/02_seed.sql`.

### API / Web / WinForms
TODO – sẽ bổ sung khi có code.

## 6. Kết quả & bài học

TODO – chỉ ghi những gì đã làm và đo được thật.

## 7. Sử dụng AI

Xem [AI_LOG.md](AI_LOG.md): AI đã giúp gì, và mình đã kiểm tra, sửa lại những gì.
