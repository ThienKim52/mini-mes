# AI_LOG – Nhật ký sử dụng công cụ AI

Mục đích: ghi lại trung thực AI đã giúp gì, và mình đã **kiểm tra, sửa** những gì trước khi dùng.

| Ngày | Công cụ | Việc AI làm | Mình đã kiểm tra / sửa gì | Bài học |
|---|---|---|---|---|
| 18/12 (Ngày 1) | Claude | Soạn bản nháp README, .gitignore, SCOPE.md, ERD.md và script SQL tạo bảng + dữ liệu mẫu. | Khởi tạo dự án, đọc code AI viết, tìm hiểu quy trình | Cách dùng SSMS |
| 24/12 (rà soát Ngày 1) | Claude Code | Chạy thử `01` + `02` trên database tạm (LocalDB, SQL Server 2025), thử 3 ràng buộc (FK kép, UNIQUE, CHECK), so schema với database `MiniMES`, chạy `04_check` (10/10 OK ở 300 WO). Sửa `02_seed.sql`: lần quét bỏ qua trạm VI-01 có `StepNo` = 3 thay vì NULL, cho khớp ERD. |  |  |

<!--
Gợi ý cách ghi mỗi ngày:
- Việc AI làm: cụ thể (sinh code gì, gợi ý sửa lỗi nào, viết test nào).
- Kiểm tra / sửa: chạy thử ra sao, phát hiện sai gì (logic, bảo mật, hiệu năng), đã sửa thế nào.
- Bài học: một câu.
-->
