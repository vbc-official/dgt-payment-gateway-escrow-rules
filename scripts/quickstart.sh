#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="095"
SKILL_SLUG="dgt-payment-gateway-escrow-rules"
REPO_URL="https://github.com/vbc-official/dgt-payment-gateway-escrow-rules.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Mô hình dòng tiền của sàn" "Người mua trả tiền qua thẻ/QR/ví -> tiền vào tài khoản đảm bảo của Ngân hàng/Đơn vị TGTT -> chia tách giải ngân cho Sàn (phí) và Người bán."
  printf '  - %s: %s\n' "Đối tác TGTT được cấp phép" "Danh sách đối tác có Giấy phép hoạt động TGTT của NHNN (VNPay, MoMo, ZaloPay, OnePay, PayOS/Napas, Ngân lượng...)."
  printf '  - %s: %s\n' "Quy chế ví người bán (nếu có)" "Cách hiển thị số dư chờ đối soát trên giao diện người bán (chỉ là sổ cái ghi nhận công nợ, không phải ví điện tử nạp/rút tự do)."
  printf '  - %s: %s\n' "Quy trình hoàn tiền & đối soát" "Thời gian tạm giữ tiền (T+3, T+7), cơ chế hoàn tiền tự động và đối soát T+1 với đối tác TGTT."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Sơ đồ kiến trúc dòng tiền (Money Flow) và phân định vai trò giữa Sàn - Đối tác TGTT - Ngân hàng."
  printf '%s\n' "2. [ ] Đặc tả quy tắc Escrow (tạm giữ, đóng băng khi khiếu nại, giải ngân T+N, hoàn tiền khép kín)."
  printf '%s\n' "3. [ ] Quy trình đối soát T+1 và xử lý tra soát/Chargeback với cổng thanh toán."
  printf '%s\n' "4. [ ] Bộ quy tắc kiểm soát gian lận thanh toán và phòng chống rửa tiền trên sàn."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
