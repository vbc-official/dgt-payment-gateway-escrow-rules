# Quy trình tích hợp trung gian thanh toán và cơ chế giữ tiền hộ người bán

> **Nhóm chuyên môn:** TMĐT, Nền tảng số & Bảo vệ Dữ liệu Cá nhân | **Kho độc lập:** `vbc-official/dgt-payment-gateway-escrow-rules` | **Giấy phép:** MIT

Thiết kế luồng tích hợp Cổng thanh toán / Ví điện tử được Ngân hàng Nhà nước cấp phép và cơ chế tạm giữ tiền hộ người bán (Escrow) cho Sàn TMĐT mà không vi phạm quy định hoạt động trung gian thanh toán trái phép.

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Quy trình tích hợp trung gian thanh toán và cơ chế giữ tiền hộ người bán** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Sàn TMĐT hoặc nền tảng dịch vụ cần tích hợp thanh toán trực tuyến và giữ tiền người mua cho đến khi đơn hàng giao thành công mới giải ngân cho người bán.
- Cần phân định ranh giới pháp lý giữa chức năng sàn TMĐT và dịch vụ Trung gian thanh toán (TGTT) thuộc quản lý của Ngân hàng Nhà nước.
- Thiết kế quy trình đối soát tiền vào/ra, xử lý hoàn tiền (refund), tranh chấp giao dịch (chargeback) và phòng chống rửa tiền.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `dgt-payment-gateway-escrow-rules` để thực hiện: Quy trình tích hợp trung gian thanh toán và cơ chế giữ tiền hộ người bán."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Quy trình tích hợp trung gian thanh toán và cơ chế giữ tiền hộ người bán."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Quy trình tích hợp trung gian thanh toán và cơ chế giữ tiền hộ người bán."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Nghị định 52/2024/NĐ-CP về thanh toán không dùng tiền mặt - quy định chặt chẽ về dịch vụ trung gian thanh toán (Cổng thanh toán, Hỗ trợ thu hộ/chi hộ, Ví điện tử).
- Thông tư hướng dẫn cung ứng dịch vụ trung gian thanh toán của Ngân hàng Nhà nước Việt Nam.
- Luật Phòng, chống rửa tiền 2022 và Luật Thương mại điện tử 2025.

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Mô hình dòng tiền của sàn** | Người mua trả tiền qua thẻ/QR/ví -> tiền vào tài khoản đảm bảo của Ngân hàng/Đơn vị TGTT -> chia tách giải ngân cho Sàn (phí) và Người bán. |
| **Đối tác TGTT được cấp phép** | Danh sách đối tác có Giấy phép hoạt động TGTT của NHNN (VNPay, MoMo, ZaloPay, OnePay, PayOS/Napas, Ngân lượng...). |
| **Quy chế ví người bán (nếu có)** | Cách hiển thị số dư chờ đối soát trên giao diện người bán (chỉ là sổ cái ghi nhận công nợ, không phải ví điện tử nạp/rút tự do). |
| **Quy trình hoàn tiền & đối soát** | Thời gian tạm giữ tiền (T+3, T+7), cơ chế hoàn tiền tự động và đối soát T+1 với đối tác TGTT. |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Mô hình dòng tiền của sàn": "<Người mua trả tiền qua thẻ/QR/ví -> tiền vào tài>",
  "Đối tác TGTT được cấp phép": "<Danh sách đối tác có Giấy phép hoạt động TGTT củ>",
  "Quy chế ví người bán (nếu có)": "<Cách hiển thị số dư chờ đối soát trên giao diện >",
  "Quy trình hoàn tiền & đối soát": "<Thời gian tạm giữ tiền (T+3, T+7), cơ chế hoàn t>"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

### Bước 1: Kiểm tra ranh giới pháp lý để không làm TGTT trái phép
  - Đảm bảo Sàn TMĐT KHÔNG tự mở ví điện tử cho phép người dùng nạp tiền, chuyển tiền ngang hàng (P2P) hoặc thanh toán cho dịch vụ bên ngoài sàn.
  - Ký hợp đồng kết nối với Tổ chức cung ứng dịch vụ TGTT có giấy phép của NHNN hoặc Ngân hàng thương mại để thực hiện thu hộ, giữ hộ và chi hộ.

### Bước 2: Thiết kế kiến trúc tài khoản đảm bảo thanh toán (Escrow Flow)
  - Cấu hình dòng tiền người mua thanh toán chảy trực tiếp vào tài khoản chuyên thu/tài khoản đảm bảo mở tại Ngân hàng hoặc qua hệ thống của đối tác TGTT.
  - Sổ cái trên hệ thống Sàn chỉ đóng vai trò theo dõi trạng thái đơn hàng (Chờ giao / Đã giao / Đang khiếu nại) và gửi lệnh chi trả (payout instruction) sang Ngân hàng/TGTT.

### Bước 3: Xây dựng quy tắc tạm giữ, giải ngân và khấu trừ thuế/phí
  - Thiết lập điều kiện giải ngân tự động: Đơn hàng giao thành công + Hết thời gian khiếu nại/đổi trả (ví dụ T+3 hoặc T+7).
  - Tự động tách phần phí sàn, phí vận chuyển và số thuế khấu trừ nộp thay trước khi gửi lệnh chi hộ phần ròng về tài khoản ngân hàng chính chủ của người bán.

### Bước 4: Thiết lập quy trình xử lý hoàn tiền (Refund) và Chargeback
  - Khi đơn hủy hoặc khiếu nại thắng, hoàn tiền đúng về nguồn thanh toán ban đầu của người mua qua API đối tác TGTT (không hoàn bằng tiền mặt/tài khoản khác để chống rửa tiền).
  - Thiết lập quy trình cung cấp bằng chứng giao hàng cho Ngân hàng phát hành thẻ khi phát sinh tra soát Chargeback.

### Bước 5: Đối soát tài chính hằng ngày và kiểm soát rủi ro
  - Thực hiện đối soát 3 bên (Sàn - Đối tác TGTT - Ngân hàng) hằng ngày (T+1) để phát hiện sai lệch giao dịch.
  - Áp dụng cảnh báo giao dịch bất thường (tách nhỏ đơn hàng, tự mua tự bán để rút tiền mặt từ thẻ tín dụng).

## 6. Công thức, Định mức & Quy tắc kiểm soát

- Nguyên tắc Không tự giữ tiền mặt/ví đa năng: Nếu không có giấy phép TGTT của NHNN, Sàn không được cung cấp ví lưu trữ giá trị tiền tệ để giao dịch ngoài phạm vi đơn hàng trên sàn.
- Công thức giải ngân ròng: Tiền giải ngân cho Người bán = Giá trị đơn hàng thành công - Phí hoa hồng sàn - Phí dịch vụ/vận chuyển - Thuế khấu trừ thay.
- Quy tắc hoàn tiền khép kín: Tiền hoàn trả (Refund) phải quay về đúng tài khoản/thẻ đã dùng để thanh toán ban đầu.

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] Thiết kế tính năng Ví người dùng trên app cho phép nạp tiền vào ví rồi chuyển tiền cho bạn bè hoặc rút ra ngân hàng khác -> vi phạm cung ứng dịch vụ TGTT không phép.
- [!] Cho phép người bán tự tạo đơn ảo và dùng thẻ tín dụng tự quẹt để rút tiền mặt (khống giao dịch) qua sàn.
- [!] Hạch toán toàn bộ tiền thu hộ của người bán vào doanh thu của sàn dẫn đến tính sai thuế TNDN/GTGT.

### Checklist đầu ra bắt buộc
- [ ] Sơ đồ kiến trúc dòng tiền (Money Flow) và phân định vai trò giữa Sàn - Đối tác TGTT - Ngân hàng.
- [ ] Đặc tả quy tắc Escrow (tạm giữ, đóng băng khi khiếu nại, giải ngân T+N, hoàn tiền khép kín).
- [ ] Quy trình đối soát T+1 và xử lý tra soát/Chargeback với cổng thanh toán.
- [ ] Bộ quy tắc kiểm soát gian lận thanh toán và phòng chống rửa tiền trên sàn.

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/dgt-payment-gateway-escrow-rules.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\dgt-payment-gateway-escrow-rules` (Windows) hoặc `~/.gemini/config/plugins/dgt-payment-gateway-escrow-rules` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/dgt-payment-gateway-escrow-rules/` vào `.agents/skills/dgt-payment-gateway-escrow-rules` hoặc `.claude/skills/dgt-payment-gateway-escrow-rules`.

### Cấu trúc tệp trong Repository
```text
dgt-payment-gateway-escrow-rules/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/dgt-payment-gateway-escrow-rules/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
