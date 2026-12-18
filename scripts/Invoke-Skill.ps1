<#
.SYNOPSIS
PowerShell runner for standalone skill repository dgt-payment-gateway-escrow-rules.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/dgt-payment-gateway-escrow-rules'
)

$ErrorActionPreference = 'Stop'
$SkillId = '095'
$SkillSlug = 'dgt-payment-gateway-escrow-rules'
$RepoUrl = 'https://github.com/vbc-official/dgt-payment-gateway-escrow-rules.git'

$RequiredInputs = @(
    @{ Field = 'Mô hình dòng tiền của sàn'; Detail = 'Người mua trả tiền qua thẻ/QR/ví -> tiền vào tài khoản đảm bảo của Ngân hàng/Đơn vị TGTT -> chia tách giải ngân cho Sàn (phí) và Người bán.' },
    @{ Field = 'Đối tác TGTT được cấp phép'; Detail = 'Danh sách đối tác có Giấy phép hoạt động TGTT của NHNN (VNPay, MoMo, ZaloPay, OnePay, PayOS/Napas, Ngân lượng...).' },
    @{ Field = 'Quy chế ví người bán (nếu có)'; Detail = 'Cách hiển thị số dư chờ đối soát trên giao diện người bán (chỉ là sổ cái ghi nhận công nợ, không phải ví điện tử nạp/rút tự do).' },
    @{ Field = 'Quy trình hoàn tiền & đối soát'; Detail = 'Thời gian tạm giữ tiền (T+3, T+7), cơ chế hoàn tiền tự động và đối soát T+1 với đối tác TGTT.' }
)
$Checklist = @(
    'Sơ đồ kiến trúc dòng tiền (Money Flow) và phân định vai trò giữa Sàn - Đối tác TGTT - Ngân hàng.',
    'Đặc tả quy tắc Escrow (tạm giữ, đóng băng khi khiếu nại, giải ngân T+N, hoàn tiền khép kín).',
    'Quy trình đối soát T+1 và xử lý tra soát/Chargeback với cổng thanh toán.',
    'Bộ quy tắc kiểm soát gian lận thanh toán và phòng chống rửa tiền trên sàn.'
)

$WorkflowSteps = @(
    @{ Step = 'Kiểm tra ranh giới pháp lý để không làm TGTT trái phép'; Actions = @('Đảm bảo Sàn TMĐT KHÔNG tự mở ví điện tử cho phép người dùng nạp tiền, chuyển tiền ngang hàng (P2P) hoặc thanh toán cho dịch vụ bên ngoài sàn.', 'Ký hợp đồng kết nối với Tổ chức cung ứng dịch vụ TGTT có giấy phép của NHNN hoặc Ngân hàng thương mại để thực hiện thu hộ, giữ hộ và chi hộ.') },
    @{ Step = 'Thiết kế kiến trúc tài khoản đảm bảo thanh toán (Escrow Flow)'; Actions = @('Cấu hình dòng tiền người mua thanh toán chảy trực tiếp vào tài khoản chuyên thu/tài khoản đảm bảo mở tại Ngân hàng hoặc qua hệ thống của đối tác TGTT.', 'Sổ cái trên hệ thống Sàn chỉ đóng vai trò theo dõi trạng thái đơn hàng (Chờ giao / Đã giao / Đang khiếu nại) và gửi lệnh chi trả (payout instruction) sang Ngân hàng/TGTT.') },
    @{ Step = 'Xây dựng quy tắc tạm giữ, giải ngân và khấu trừ thuế/phí'; Actions = @('Thiết lập điều kiện giải ngân tự động: Đơn hàng giao thành công + Hết thời gian khiếu nại/đổi trả (ví dụ T+3 hoặc T+7).', 'Tự động tách phần phí sàn, phí vận chuyển và số thuế khấu trừ nộp thay trước khi gửi lệnh chi hộ phần ròng về tài khoản ngân hàng chính chủ của người bán.') },
    @{ Step = 'Thiết lập quy trình xử lý hoàn tiền (Refund) và Chargeback'; Actions = @('Khi đơn hủy hoặc khiếu nại thắng, hoàn tiền đúng về nguồn thanh toán ban đầu của người mua qua API đối tác TGTT (không hoàn bằng tiền mặt/tài khoản khác để chống rửa tiền).', 'Thiết lập quy trình cung cấp bằng chứng giao hàng cho Ngân hàng phát hành thẻ khi phát sinh tra soát Chargeback.') },
    @{ Step = 'Đối soát tài chính hằng ngày và kiểm soát rủi ro'; Actions = @('Thực hiện đối soát 3 bên (Sàn - Đối tác TGTT - Ngân hàng) hằng ngày (T+1) để phát hiện sai lệch giao dịch.', 'Áp dụng cảnh báo giao dịch bất thường (tách nhỏ đơn hàng, tự mua tự bán để rút tiền mặt từ thẻ tín dụng).') }
)
$Rules = @(
    'Nguyên tắc Không tự giữ tiền mặt/ví đa năng: Nếu không có giấy phép TGTT của NHNN, Sàn không được cung cấp ví lưu trữ giá trị tiền tệ để giao dịch ngoài phạm vi đơn hàng trên sàn.',
    'Công thức giải ngân ròng: Tiền giải ngân cho Người bán = Giá trị đơn hàng thành công - Phí hoa hồng sàn - Phí dịch vụ/vận chuyển - Thuế khấu trừ thay.',
    'Quy tắc hoàn tiền khép kín: Tiền hoàn trả (Refund) phải quay về đúng tài khoản/thẻ đã dùng để thanh toán ban đầu.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Quy trình tích hợp trung gian thanh toán và cơ chế giữ tiền hộ người bán'
            Category = 'TMĐT, Nền tảng số & Bảo vệ Dữ liệu Cá nhân'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
