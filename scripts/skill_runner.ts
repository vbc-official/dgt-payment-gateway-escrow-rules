import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
