#!/usr/bin/env python3
"""Python runner and input validator for dgt-payment-gateway-escrow-rules."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "095",
  "slug": "dgt-payment-gateway-escrow-rules",
  "title": "Quy trình tích hợp trung gian thanh toán và cơ chế giữ tiền hộ người bán",
  "description": "Thiết kế luồng tích hợp Cổng thanh toán / Ví điện tử được Ngân hàng Nhà nước cấp phép và cơ chế tạm giữ tiền hộ người bán (Escrow) cho Sàn TMĐT mà không vi phạm quy định hoạt động trung gian thanh toán trái phép.",
  "category": "TMĐT, Nền tảng số & Bảo vệ Dữ liệu Cá nhân",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Mô hình dòng tiền của sàn",
      "detail": "Người mua trả tiền qua thẻ/QR/ví -> tiền vào tài khoản đảm bảo của Ngân hàng/Đơn vị TGTT -> chia tách giải ngân cho Sàn (phí) và Người bán."
    },
    {
      "field": "Đối tác TGTT được cấp phép",
      "detail": "Danh sách đối tác có Giấy phép hoạt động TGTT của NHNN (VNPay, MoMo, ZaloPay, OnePay, PayOS/Napas, Ngân lượng...)."
    },
    {
      "field": "Quy chế ví người bán (nếu có)",
      "detail": "Cách hiển thị số dư chờ đối soát trên giao diện người bán (chỉ là sổ cái ghi nhận công nợ, không phải ví điện tử nạp/rút tự do)."
    },
    {
      "field": "Quy trình hoàn tiền & đối soát",
      "detail": "Thời gian tạm giữ tiền (T+3, T+7), cơ chế hoàn tiền tự động và đối soát T+1 với đối tác TGTT."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Kiểm tra ranh giới pháp lý để không làm TGTT trái phép",
      "actions": [
        "Đảm bảo Sàn TMĐT KHÔNG tự mở ví điện tử cho phép người dùng nạp tiền, chuyển tiền ngang hàng (P2P) hoặc thanh toán cho dịch vụ bên ngoài sàn.",
        "Ký hợp đồng kết nối với Tổ chức cung ứng dịch vụ TGTT có giấy phép của NHNN hoặc Ngân hàng thương mại để thực hiện thu hộ, giữ hộ và chi hộ."
      ]
    },
    {
      "stepTitle": "Thiết kế kiến trúc tài khoản đảm bảo thanh toán (Escrow Flow)",
      "actions": [
        "Cấu hình dòng tiền người mua thanh toán chảy trực tiếp vào tài khoản chuyên thu/tài khoản đảm bảo mở tại Ngân hàng hoặc qua hệ thống của đối tác TGTT.",
        "Sổ cái trên hệ thống Sàn chỉ đóng vai trò theo dõi trạng thái đơn hàng (Chờ giao / Đã giao / Đang khiếu nại) và gửi lệnh chi trả (payout instruction) sang Ngân hàng/TGTT."
      ]
    },
    {
      "stepTitle": "Xây dựng quy tắc tạm giữ, giải ngân và khấu trừ thuế/phí",
      "actions": [
        "Thiết lập điều kiện giải ngân tự động: Đơn hàng giao thành công + Hết thời gian khiếu nại/đổi trả (ví dụ T+3 hoặc T+7).",
        "Tự động tách phần phí sàn, phí vận chuyển và số thuế khấu trừ nộp thay trước khi gửi lệnh chi hộ phần ròng về tài khoản ngân hàng chính chủ của người bán."
      ]
    },
    {
      "stepTitle": "Thiết lập quy trình xử lý hoàn tiền (Refund) và Chargeback",
      "actions": [
        "Khi đơn hủy hoặc khiếu nại thắng, hoàn tiền đúng về nguồn thanh toán ban đầu của người mua qua API đối tác TGTT (không hoàn bằng tiền mặt/tài khoản khác để chống rửa tiền).",
        "Thiết lập quy trình cung cấp bằng chứng giao hàng cho Ngân hàng phát hành thẻ khi phát sinh tra soát Chargeback."
      ]
    },
    {
      "stepTitle": "Đối soát tài chính hằng ngày và kiểm soát rủi ro",
      "actions": [
        "Thực hiện đối soát 3 bên (Sàn - Đối tác TGTT - Ngân hàng) hằng ngày (T+1) để phát hiện sai lệch giao dịch.",
        "Áp dụng cảnh báo giao dịch bất thường (tách nhỏ đơn hàng, tự mua tự bán để rút tiền mặt từ thẻ tín dụng)."
      ]
    }
  ],
  "rules": [
    "Nguyên tắc Không tự giữ tiền mặt/ví đa năng: Nếu không có giấy phép TGTT của NHNN, Sàn không được cung cấp ví lưu trữ giá trị tiền tệ để giao dịch ngoài phạm vi đơn hàng trên sàn.",
    "Công thức giải ngân ròng: Tiền giải ngân cho Người bán = Giá trị đơn hàng thành công - Phí hoa hồng sàn - Phí dịch vụ/vận chuyển - Thuế khấu trừ thay.",
    "Quy tắc hoàn tiền khép kín: Tiền hoàn trả (Refund) phải quay về đúng tài khoản/thẻ đã dùng để thanh toán ban đầu."
  ],
  "pitfalls": [
    "Thiết kế tính năng Ví người dùng trên app cho phép nạp tiền vào ví rồi chuyển tiền cho bạn bè hoặc rút ra ngân hàng khác -> vi phạm cung ứng dịch vụ TGTT không phép.",
    "Cho phép người bán tự tạo đơn ảo và dùng thẻ tín dụng tự quẹt để rút tiền mặt (khống giao dịch) qua sàn.",
    "Hạch toán toàn bộ tiền thu hộ của người bán vào doanh thu của sàn dẫn đến tính sai thuế TNDN/GTGT."
  ],
  "checklist": [
    "Sơ đồ kiến trúc dòng tiền (Money Flow) và phân định vai trò giữa Sàn - Đối tác TGTT - Ngân hàng.",
    "Đặc tả quy tắc Escrow (tạm giữ, đóng băng khi khiếu nại, giải ngân T+N, hoàn tiền khép kín).",
    "Quy trình đối soát T+1 và xử lý tra soát/Chargeback với cổng thanh toán.",
    "Bộ quy tắc kiểm soát gian lận thanh toán và phòng chống rửa tiền trên sàn."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
