import Foundation

enum FieldKind {
    case text
    case multiline
    case date
    case number
    case toggle
    case picker([String])
}

struct FieldSpec: Identifiable {
    let id: String
    let label: String
    let kind: FieldKind
    var required: Bool = false

    init(_ id: String, _ label: String, _ kind: FieldKind = .text, required: Bool = false) {
        self.id = id
        self.label = label
        self.kind = kind
        self.required = required
    }
}

struct TableSchema: Identifiable {
    let id: String
    let title: String
    let icon: String
    let primaryKey: String
    let secondaryKey: String
    let badgeKey: String?
    let fields: [FieldSpec]
}

struct NVQSStage: Identifiable {
    let id: String
    let shortTitle: String
    let fullTitle: String
}

struct ReportItem: Identifiable {
    let id: String
    let title: String
    let icon: String
}

enum AppSchemas {
    static let nvqsStages: [NVQSStage] = [
        NVQSStage(id: "nguon", shortTitle: "1. Nguồn", fullTitle: "1. Nguồn thanh niên"),
        NVQSStage(id: "dang_ky_17", shortTitle: "2. ĐK 17t", fullTitle: "2. Đăng ký lần đầu (17t)"),
        NVQSStage(id: "so_tuyen", shortTitle: "3. Sơ tuyển", fullTitle: "3. Sơ tuyển / Hoãn miễn"),
        NVQSStage(id: "kham_sk", shortTitle: "4. Khám SK", fullTitle: "4. Khám sức khỏe"),
        NVQSStage(id: "goi_nhap_ngu", shortTitle: "5. Gọi NN", fullTitle: "5. Gọi nhập ngũ"),
        NVQSStage(id: "tai_ngu", shortTitle: "6. Tại ngũ", fullTitle: "6. Quân nhân tại ngũ"),
        NVQSStage(id: "xuat_ngu", shortTitle: "7. Xuất ngũ", fullTitle: "7. Đã xuất ngũ"),
        NVQSStage(id: "du_bi", shortTitle: "8. Dự bị", fullTitle: "8. Quân nhân dự bị")
    ]

    static let reports: [ReportItem] = [
        ReportItem(id: "tong_hop", title: "Báo cáo tổng hợp DQTV & NVQS", icon: "chart.bar.doc.horizontal"),
        ReportItem(id: "cong_dan", title: "Danh sách Hồ sơ Công dân gốc", icon: "person.3"),
        ReportItem(id: "dq_nguon", title: "Danh sách nguồn DQTV", icon: "person.badge.plus"),
        ReportItem(id: "dq_ho_so", title: "Danh sách biên chế DQTV", icon: "shield.checkered"),
        ReportItem(id: "dq_cho_nhap_ngu", title: "DQTV đang chờ nhập ngũ", icon: "arrow.triangle.2.circlepath"),
        ReportItem(id: "dq_huan_luyen", title: "Kết quả huấn luyện DQTV", icon: "figure.run"),
        ReportItem(id: "dq_nhiem_vu", title: "Trực SSCĐ, tuần tra & PCTT", icon: "shield.lefthalf.filled"),
        ReportItem(id: "dq_cham_cong", title: "Bảng chấm công ngày trực", icon: "calendar.badge.clock"),
        ReportItem(id: "dq_che_do", title: "Chế độ & Phụ cấp DQTV", icon: "banknote"),
        ReportItem(id: "quyet_toan_phu_cap", title: "Quyết toán phụ cấp theo kỳ", icon: "doc.text.magnifyingglass"),
        ReportItem(id: "dq_trang_bi", title: "Sổ cấp phát Quân tư trang", icon: "shippingbox"),
        ReportItem(id: "kiem_ke_kho", title: "Biên bản kiểm kê kho", icon: "checklist"),
        ReportItem(id: "khen_thuong_ky_luat", title: "Khen thưởng & Kỷ luật", icon: "rosette"),
        ReportItem(id: "nvqs_ho_so", title: "Danh sách vòng đời NVQS", icon: "star.circle"),
        ReportItem(id: "nvqs_tinh_nguyen", title: "Thanh niên viết đơn tình nguyện", icon: "heart.text.square"),
        ReportItem(id: "nvqs_mien_hoan", title: "Diện tạm hoãn / miễn gọi NN", icon: "hand.raised"),
        ReportItem(id: "lich_cong_tac", title: "Sổ lịch công tác & Giao ban", icon: "calendar"),
        ReportItem(id: "van_ban_di_den", title: "Sổ văn bản đi / đến", icon: "doc.on.doc"),
        ReportItem(id: "so_truc_ban", title: "Sổ trực ban địa bàn", icon: "book.closed"),
        ReportItem(id: "lich_truc_tuan_tra", title: "Lịch phân công trực tuần tra", icon: "figure.walk"),
        ReportItem(id: "ke_hoach_tac_chien", title: "Kế hoạch SSCĐ & PTDS", icon: "map"),
        ReportItem(id: "sinh_hoat_don_vi", title: "Sổ sinh hoạt Thôn đội", icon: "person.2.wave.2"),
        ReportItem(id: "chinh_sach_tham_hoi", title: "Chính sách hậu phương & Thăm hỏi", icon: "gift"),
        ReportItem(id: "ho_gia_dinh", title: "Danh sách Hộ gia đình", icon: "house"),
        ReportItem(id: "dbdv_phuong_tien", title: "Phương tiện kỹ thuật DBĐV", icon: "car.2"),
        ReportItem(id: "giao_duc_qp_an", title: "Tuyên truyền GDQP-AN", icon: "megaphone"),
        ReportItem(id: "phan_anh_an_ninh", title: "Tình hình ANTT & Thiên tai", icon: "exclamationmark.shield"),
        ReportItem(id: "bien_ban_hop_thon", title: "Biên bản họp xét duyệt thôn", icon: "doc.plaintext"),
        ReportItem(id: "bien_dong_cu_tru", title: "Biến động cư trú thanh niên", icon: "airplane.departure")
    ]

    static let schemas: [String: TableSchema] = [
        "cong_dan": TableSchema(
            id: "cong_dan", title: "Hồ sơ Công dân gốc", icon: "person.3.fill",
            primaryKey: "ho_ten", secondaryKey: "cccd", badgeKey: "tinh_trang_cu_tru",
            fields: [
                FieldSpec("ho_ten", "Họ và tên", .text, required: true),
                FieldSpec("ngay_sinh", "Ngày sinh", .date),
                FieldSpec("gioi_tinh", "Giới tính", .picker(["Nam", "Nữ"])),
                FieldSpec("cccd", "Số CCCD (9 hoặc 12 số)", .text),
                FieldSpec("so_dien_thoai", "Số điện thoại", .text),
                FieldSpec("dia_chi", "Địa chỉ", .text),
                FieldSpec("dan_toc", "Dân tộc", .text),
                FieldSpec("ton_giao", "Tôn giáo", .text),
                FieldSpec("trinh_do", "Trình độ văn hóa", .text),
                FieldSpec("trinh_do_chuyen_mon", "Trình độ chuyên môn", .text),
                FieldSpec("nghe_nghiep", "Nghề nghiệp", .text),
                FieldSpec("chinh_tri", "Chính trị", .picker(["Quần chúng", "Đoàn viên", "Đảng viên"])),
                FieldSpec("tinh_trang_cu_tru", "Tình trạng cư trú", .picker(["Có mặt tại địa phương", "Đi làm ăn xa", "Đi học xa", "Tạm vắng"])),
                FieldSpec("ma_ho_gia_dinh", "Mã hộ gia đình", .text),
                FieldSpec("ten_bo", "Họ tên bố", .text),
                FieldSpec("ten_me", "Họ tên mẹ", .text),
                FieldSpec("sdt_gia_dinh", "SĐT gia đình", .text),
                FieldSpec("hoan_canh", "Hoàn cảnh gia đình", .text),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "dq_nguon": TableSchema(
            id: "dq_nguon", title: "Nguồn tuyển chọn DQTV", icon: "person.badge.plus",
            primaryKey: "ho_ten", secondaryKey: "ngay_sinh", badgeKey: "trang_thai",
            fields: [
                FieldSpec("ho_ten", "Họ và tên", .text, required: true),
                FieldSpec("ngay_sinh", "Ngày sinh", .date),
                FieldSpec("gioi_tinh", "Giới tính", .picker(["Nam", "Nữ"])),
                FieldSpec("cccd", "Số CCCD", .text),
                FieldSpec("so_dien_thoai", "Số điện thoại", .text),
                FieldSpec("dia_chi", "Địa chỉ", .text),
                FieldSpec("trinh_do", "Trình độ", .text),
                FieldSpec("suc_khoe", "Sức khỏe", .text),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Nguồn rà soát", "Đủ điều kiện", "Không đạt", "Đã kết nạp"])),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "dq_ho_so": TableSchema(
            id: "dq_ho_so", title: "Biên chế Dân quân tự vệ", icon: "shield.checkered",
            primaryKey: "ho_ten", secondaryKey: "loai_dan_quan", badgeKey: "trang_thai",
            fields: [
                FieldSpec("ho_ten", "Họ và tên", .text, required: true),
                FieldSpec("ngay_sinh", "Ngày sinh", .date),
                FieldSpec("gioi_tinh", "Giới tính", .picker(["Nam", "Nữ"])),
                FieldSpec("cccd", "Số CCCD", .text),
                FieldSpec("so_dien_thoai", "Số điện thoại", .text),
                FieldSpec("loai_dan_quan", "Loại dân quân", .picker(["Dân quân tại chỗ", "Dân quân cơ động", "Dân quân thường trực", "Dân quân binh chủng"])),
                FieldSpec("to_chuc", "Tổ chức / Tiểu đội", .text),
                FieldSpec("chuc_vu", "Chức vụ", .picker(["Chiến sĩ", "Tổ trưởng", "Tiểu đội trưởng", "Thôn đội phó", "Thôn đội trưởng"])),
                FieldSpec("so_qd_ket_nap", "Số QĐ kết nạp", .text),
                FieldSpec("ngay_vao", "Ngày vào biên chế", .date),
                FieldSpec("ngay_het_han_phuc_vu", "Ngày hết hạn phục vụ", .date),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Đang phục vụ", "Đã thôi nghĩa vụ"])),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "dq_huan_luyen": TableSchema(
            id: "dq_huan_luyen", title: "Huấn luyện Dân quân", icon: "figure.run",
            primaryKey: "ho_ten", secondaryKey: "dot_huan_luyen", badgeKey: "xep_loai",
            fields: [
                FieldSpec("nam", "Năm huấn luyện", .number, required: true),
                FieldSpec("ho_ten", "Họ và tên", .text, required: true),
                FieldSpec("dot_huan_luyen", "Đợt huấn luyện", .text),
                FieldSpec("noi_dung", "Nội dung", .text),
                FieldSpec("so_ngay", "Số ngày", .number),
                FieldSpec("diem_kiem_tra", "Điểm kiểm tra", .text),
                FieldSpec("xep_loai", "Xếp loại", .picker(["Chưa đánh giá", "Giỏi", "Khá", "Đạt", "Không đạt"])),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Đã gọi huấn luyện", "Đã hoàn thành"])),
                FieldSpec("nhan_xet", "Nhận xét", .multiline)
            ]
        ),
        "dq_nhiem_vu": TableSchema(
            id: "dq_nhiem_vu", title: "Trực SSCĐ, Tuần tra & PCTT", icon: "shield.lefthalf.filled",
            primaryKey: "ten_nhiem_vu", secondaryKey: "loai_nhiem_vu", badgeKey: "trang_thai",
            fields: [
                FieldSpec("loai_nhiem_vu", "Loại nhiệm vụ", .picker(["Trực SSCĐ", "Tuần tra bảo vệ ANTT", "Phòng chống thiên tai", "Cứu hộ cứu nạn", "Khác"])),
                FieldSpec("ten_nhiem_vu", "Tên nhiệm vụ", .text, required: true),
                FieldSpec("ngay_bat_dau", "Ngày bắt đầu", .date),
                FieldSpec("ngay_ket_thuc", "Ngày kết thúc", .date),
                FieldSpec("dia_diem", "Địa điểm", .text),
                FieldSpec("so_quan_so", "Số quân số", .number),
                FieldSpec("luc_luong_tham_gia", "Lực lượng tham gia", .multiline),
                FieldSpec("ket_qua", "Kết quả thực hiện", .multiline),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Đang thực hiện", "Đã hoàn thành"]))
            ]
        ),
        "dq_cham_cong": TableSchema(
            id: "dq_cham_cong", title: "Chấm công ngày trực", icon: "calendar.badge.clock",
            primaryKey: "ho_ten", secondaryKey: "ngay_cong", badgeKey: "loai_cong",
            fields: [
                FieldSpec("ho_ten", "Họ và tên", .text, required: true),
                FieldSpec("ngay_cong", "Ngày công", .date, required: true),
                FieldSpec("loai_cong", "Loại công", .picker(["Trực sẵn sàng chiến đấu", "Tuần tra địa bàn", "Huấn luyện", "Phòng chống thiên tai"])),
                FieldSpec("so_ngay_cong", "Số ngày công", .number),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "dq_che_do": TableSchema(
            id: "dq_che_do", title: "Chế độ & Phụ cấp DQTV", icon: "banknote.fill",
            primaryKey: "ho_ten", secondaryKey: "loai_che_do", badgeKey: "trang_thai",
            fields: [
                FieldSpec("ho_ten", "Họ và tên", .text, required: true),
                FieldSpec("ky_chi_tra", "Kỳ chi trả", .text),
                FieldSpec("loai_che_do", "Loại chế độ", .picker(["Trợ cấp ngày công lao động", "Tiền ăn huấn luyện", "Phụ cấp chức vụ", "Hỗ trợ đột xuất"])),
                FieldSpec("so_tien", "Số tiền (VNĐ)", .number),
                FieldSpec("ngay_chi_tra", "Ngày chi trả", .date),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Chưa chi", "Đã chi"])),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "dq_trang_bi": TableSchema(
            id: "dq_trang_bi", title: "Quân tư trang & Công cụ", icon: "shippingbox.fill",
            primaryKey: "ten_trang_bi", secondaryKey: "ho_ten", badgeKey: "tinh_trang",
            fields: [
                FieldSpec("ho_ten", "Người giữ / Kho", .text),
                FieldSpec("ten_trang_bi", "Tên trang bị", .text, required: true),
                FieldSpec("loai_trang_bi", "Phân loại", .picker(["Quân tư trang", "Công cụ hỗ trợ", "Trang bị phòng chống thiên tai", "Khác"])),
                FieldSpec("so_hieu", "Số hiệu / Cỡ số", .text),
                FieldSpec("so_luong", "Số lượng", .number),
                FieldSpec("don_vi_tinh", "Đơn vị tính", .text),
                FieldSpec("ngay_cap", "Ngày cấp", .date),
                FieldSpec("tinh_trang", "Tình trạng", .picker(["Đang sử dụng", "Đã thu hồi", "Hư hỏng", "Mất"])),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "kiem_ke_kho": TableSchema(
            id: "kiem_ke_kho", title: "Kiểm kê kho Quân tư trang", icon: "checklist",
            primaryKey: "dot_kiem_ke", secondaryKey: "ngay_kiem_ke", badgeKey: nil,
            fields: [
                FieldSpec("ngay_kiem_ke", "Ngày kiểm kê", .date, required: true),
                FieldSpec("dot_kiem_ke", "Đợt kiểm kê", .text, required: true),
                FieldSpec("nguoi_kiem_ke", "Người kiểm kê", .text),
                FieldSpec("tong_so_luong_so_sach", "SL sổ sách", .number),
                FieldSpec("tong_so_luong_thuc_te", "SL thực tế", .number),
                FieldSpec("so_luong_hu_hong", "SL hư hỏng", .number),
                FieldSpec("so_luong_mat", "SL mất", .number),
                FieldSpec("ket_luan", "Kết luận", .multiline),
                FieldSpec("kien_nghi", "Kiến nghị", .multiline)
            ]
        ),
        "khen_thuong_ky_luat": TableSchema(
            id: "khen_thuong_ky_luat", title: "Khen thưởng & Kỷ luật", icon: "rosette",
            primaryKey: "ho_ten", secondaryKey: "hinh_thuc", badgeKey: "loai",
            fields: [
                FieldSpec("ho_ten", "Họ và tên", .text, required: true),
                FieldSpec("loai", "Phân loại", .picker(["Khen thưởng", "Kỷ luật"])),
                FieldSpec("hinh_thuc", "Hình thức", .text, required: true),
                FieldSpec("so_quyet_dinh", "Số quyết định", .text),
                FieldSpec("ngay_quyet_dinh", "Ngày quyết định", .date),
                FieldSpec("cap_quyet_dinh", "Cấp quyết định", .text),
                FieldSpec("ly_do", "Lý do", .multiline)
            ]
        ),
        "nvqs_ho_so": TableSchema(
            id: "nvqs_ho_so", title: "Hồ sơ Nghĩa vụ quân sự", icon: "star.circle.fill",
            primaryKey: "ho_ten", secondaryKey: "cccd", badgeKey: "giai_doan",
            fields: [
                FieldSpec("ho_ten", "Họ và tên", .text, required: true),
                FieldSpec("ngay_sinh", "Ngày sinh", .date),
                FieldSpec("cccd", "Số CCCD", .text),
                FieldSpec("so_dien_thoai", "Số điện thoại", .text),
                FieldSpec("dia_chi", "Địa chỉ", .text),
                FieldSpec("trinh_do", "Trình độ", .text),
                FieldSpec("nghe_nghiep", "Nghề nghiệp", .text),
                FieldSpec("nam_tuyen_quan", "Năm tuyển quân", .number),
                FieldSpec("ket_qua_so_tuyen", "Kết quả sơ tuyển", .picker(["", "Đạt sơ tuyển", "Tạm hoãn", "Miễn gọi nhập ngũ", "Không đạt"])),
                FieldSpec("dien_mien_hoan", "Diện tạm hoãn / miễn", .text),
                FieldSpec("viet_don_tinh_nguyen", "Viết đơn tình nguyện", .toggle),
                FieldSpec("phan_loai_sk", "Phân loại sức khỏe", .picker(["", "Loại 1", "Loại 2", "Loại 3", "Loại 4", "Loại 5", "Loại 6"])),
                FieldSpec("so_qd_nhap_ngu", "Số lệnh gọi nhập ngũ", .text),
                FieldSpec("ngay_nhap_ngu", "Ngày nhập ngũ", .date),
                FieldSpec("don_vi_tai_ngu", "Đơn vị tại ngũ", .text),
                FieldSpec("du_kien_xuat_ngu", "Dự kiến xuất ngũ", .date),
                FieldSpec("hang_du_bi", "Hạng dự bị", .text),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "lich_cong_tac": TableSchema(
            id: "lich_cong_tac", title: "Lịch công tác & Giao ban", icon: "calendar",
            primaryKey: "tieu_de", secondaryKey: "han_hoan_thanh", badgeKey: "trang_thai",
            fields: [
                FieldSpec("tieu_de", "Tiêu đề công việc", .text, required: true),
                FieldSpec("loai_cong_viec", "Loại công việc", .picker(["Giao ban / Hội họp", "Kiểm tra địa bàn", "Tuyển quân", "Huấn luyện", "Báo cáo định kỳ"])),
                FieldSpec("ngay_thuc_hien", "Ngày thực hiện", .date),
                FieldSpec("han_hoan_thanh", "Hạn hoàn thành", .date),
                FieldSpec("muc_do", "Mức độ", .picker(["Bình thường", "Quan trọng", "Khẩn cấp"])),
                FieldSpec("dia_diem", "Địa điểm", .text),
                FieldSpec("nguoi_phu_trach", "Người phụ trách", .text),
                FieldSpec("noi_dung", "Nội dung", .multiline),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Chưa thực hiện", "Đang thực hiện", "Hoàn thành"]))
            ]
        ),
        "van_ban_di_den": TableSchema(
            id: "van_ban_di_den", title: "Văn bản đến & đi", icon: "doc.on.doc.fill",
            primaryKey: "trich_yeu", secondaryKey: "so_ky_hieu", badgeKey: "trang_thai",
            fields: [
                FieldSpec("loai_van_ban", "Loại văn bản", .picker(["Văn bản đến", "Văn bản đi"])),
                FieldSpec("so_ky_hieu", "Số ký hiệu", .text, required: true),
                FieldSpec("ngay_ban_hanh", "Ngày ban hành", .date),
                FieldSpec("co_quan_ban_hanh", "Cơ quan ban hành", .text),
                FieldSpec("trich_yeu", "Trích yếu nội dung", .multiline, required: true),
                FieldSpec("han_xu_ly", "Hạn xử lý", .date),
                FieldSpec("nguoi_xu_ly", "Người xử lý", .text),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Chưa xử lý", "Đang xử lý", "Đã hoàn thành"])),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "so_truc_ban": TableSchema(
            id: "so_truc_ban", title: "Sổ trực ban địa bàn", icon: "book.closed.fill",
            primaryKey: "nguoi_truc_chinh", secondaryKey: "ngay_truc", badgeKey: "ca_truc",
            fields: [
                FieldSpec("ngay_truc", "Ngày trực", .date, required: true),
                FieldSpec("ca_truc", "Ca trực", .picker(["Cả ngày (24/24)", "Ca ngày", "Ca đêm"])),
                FieldSpec("nguoi_truc_chinh", "Người trực chính", .text, required: true),
                FieldSpec("nguoi_phu_truc", "Người phụ trực", .text),
                FieldSpec("tinh_hinh_dia_ban", "Tình hình địa bàn", .multiline),
                FieldSpec("vu_viec_phat_sinh", "Vụ việc phát sinh", .multiline),
                FieldSpec("ban_giao_ca", "Bàn giao ca", .multiline),
                FieldSpec("chi_dao_xu_ly", "Chỉ đạo xử lý", .multiline)
            ]
        ),
        "lich_truc_tuan_tra": TableSchema(
            id: "lich_truc_tuan_tra", title: "Lịch trực & Tuần tra", icon: "figure.walk",
            primaryKey: "to_truong", secondaryKey: "ngay_truc", badgeKey: "trang_thai",
            fields: [
                FieldSpec("ngay_truc", "Ngày trực", .date, required: true),
                FieldSpec("ca_truc", "Ca trực", .text),
                FieldSpec("loai_hinh", "Loại hình", .picker(["Tuần tra địa bàn", "Trực SSCĐ", "Trực bảo vệ lễ tết"])),
                FieldSpec("tuyen_dia_ban", "Tuyến / Khu vực", .text),
                FieldSpec("to_truong", "Tổ trưởng", .text, required: true),
                FieldSpec("thanh_vien", "Thành viên tham gia", .multiline),
                FieldSpec("so_quan_so", "Số quân số", .number),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Đã phân công", "Đã hoàn thành"])),
                FieldSpec("ket_qua", "Kết quả", .multiline)
            ]
        ),
        "ke_hoach_tac_chien": TableSchema(
            id: "ke_hoach_tac_chien", title: "Kế hoạch SSCĐ & PTDS", icon: "map.fill",
            primaryKey: "ten_ke_hoach", secondaryKey: "so_ke_hoach", badgeKey: "trang_thai",
            fields: [
                FieldSpec("nam", "Năm", .number, required: true),
                FieldSpec("loai_ke_hoach", "Loại kế hoạch", .picker(["Kế hoạch SSCĐ", "Kế hoạch PTDS", "Kế hoạch PCTT-TKCN"])),
                FieldSpec("ten_ke_hoach", "Tên kế hoạch", .text, required: true),
                FieldSpec("ngay_ban_hanh", "Ngày ban hành", .date),
                FieldSpec("cap_phe_duyet", "Cấp phê duyệt", .text),
                FieldSpec("noi_dung_chinh", "Nội dung chính", .multiline),
                FieldSpec("luc_luong_du_kien", "Lực lượng dự kiến", .text),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Đang áp dụng", "Đã hết hiệu lực"]))
            ]
        ),
        "sinh_hoat_don_vi": TableSchema(
            id: "sinh_hoat_don_vi", title: "Sổ sinh hoạt Thôn đội", icon: "person.2.wave.2.fill",
            primaryKey: "loai_sinh_hoat", secondaryKey: "ngay_sinh_hoat", badgeKey: nil,
            fields: [
                FieldSpec("ngay_sinh_hoat", "Ngày sinh hoạt", .date, required: true),
                FieldSpec("loai_sinh_hoat", "Loại sinh hoạt", .text),
                FieldSpec("chu_tri", "Chủ trì", .text),
                FieldSpec("dia_diem", "Địa điểm", .text),
                FieldSpec("quan_so_trieu_tap", "Quân số triệu tập", .number),
                FieldSpec("quan_so_co_mat", "Quân số có mặt", .number),
                FieldSpec("noi_dung", "Nội dung", .multiline),
                FieldSpec("ket_luan", "Kết luận", .multiline)
            ]
        ),
        "chinh_sach_tham_hoi": TableSchema(
            id: "chinh_sach_tham_hoi", title: "Chính sách & Thăm hỏi", icon: "gift.fill",
            primaryKey: "ho_ten", secondaryKey: "dip_tham_hoi", badgeKey: "dien_chinh_sach",
            fields: [
                FieldSpec("ho_ten", "Đối tượng / Chủ hộ", .text, required: true),
                FieldSpec("dien_chinh_sach", "Diện chính sách", .picker(["Gia đình quân nhân tại ngũ", "Thương binh / Liệt sĩ", "Dân quân hoàn cảnh khó khăn", "Khác"])),
                FieldSpec("dip_tham_hoi", "Dịp thăm hỏi", .text, required: true),
                FieldSpec("ngay_tham_hoi", "Ngày thăm hỏi", .date),
                FieldSpec("gia_tri_qua", "Giá trị quà (VNĐ)", .number),
                FieldSpec("noi_dung_qua", "Nội dung quà", .text),
                FieldSpec("nguoi_dai_dien", "Người đại diện", .text),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "ho_gia_dinh": TableSchema(
            id: "ho_gia_dinh", title: "Hộ gia đình & Nhân khẩu", icon: "house.fill",
            primaryKey: "chu_ho", secondaryKey: "ma_ho", badgeKey: "dien_gia_dinh",
            fields: [
                FieldSpec("chu_ho", "Họ tên chủ hộ", .text, required: true),
                FieldSpec("xom_khu_vuc", "Xóm / Khu vực", .text),
                FieldSpec("dia_chi", "Địa chỉ", .text),
                FieldSpec("so_dien_thoai", "Số điện thoại", .text),
                FieldSpec("so_nhan_khau", "Số nhân khẩu", .number),
                FieldSpec("so_thanh_nien_trong_do_tuoi", "TN trong độ tuổi", .number),
                FieldSpec("dien_gia_dinh", "Diện gia đình", .picker(["Bình thường", "Gia đình chính sách", "Hộ nghèo / Cận nghèo"])),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        ),
        "dbdv_phuong_tien": TableSchema(
            id: "dbdv_phuong_tien", title: "Phương tiện kỹ thuật DBĐV", icon: "car.2.fill",
            primaryKey: "chu_phuong_tien", secondaryKey: "loai_phuong_tien", badgeKey: "trang_thai_dang_ky",
            fields: [
                FieldSpec("chu_phuong_tien", "Chủ phương tiện", .text, required: true),
                FieldSpec("so_dien_thoai", "Số điện thoại", .text),
                FieldSpec("dia_chi", "Địa chỉ", .text),
                FieldSpec("loai_phuong_tien", "Loại phương tiện", .text, required: true),
                FieldSpec("nhan_hieu", "Nhãn hiệu", .text),
                FieldSpec("bien_kiem_soat", "Biển kiểm soát", .text),
                FieldSpec("cong_suat_tai_trong", "Công suất / Tải trọng", .text),
                FieldSpec("tinh_trang_ky_thuat", "Tình trạng kỹ thuật", .picker(["Tốt", "Trung bình", "Cần sửa chữa"])),
                FieldSpec("trang_thai_dang_ky", "Trạng thái ĐK", .picker(["Đã đăng ký", "Chưa đăng ký", "Đã thanh lý"]))
            ]
        ),
        "giao_duc_qp_an": TableSchema(
            id: "giao_duc_qp_an", title: "Tuyên truyền GDQP-AN", icon: "megaphone.fill",
            primaryKey: "chuyen_de", secondaryKey: "ngay_to_chuc", badgeKey: "hinh_thuc",
            fields: [
                FieldSpec("ngay_to_chuc", "Ngày tổ chức", .date, required: true),
                FieldSpec("chuyen_de", "Chuyên đề tuyên truyền", .text, required: true),
                FieldSpec("hinh_thuc", "Hình thức", .text),
                FieldSpec("dia_diem", "Địa điểm", .text),
                FieldSpec("chu_tri", "Chủ trì", .text),
                FieldSpec("so_nguoi_tham_gia", "Số người tham gia", .number),
                FieldSpec("ket_qua", "Kết quả", .multiline)
            ]
        ),
        "phan_anh_an_ninh": TableSchema(
            id: "phan_anh_an_ninh", title: "Tình hình ANTT & Thiên tai", icon: "exclamationmark.shield.fill",
            primaryKey: "tieu_de", secondaryKey: "ngay_phat_hien", badgeKey: "trang_thai",
            fields: [
                FieldSpec("ngay_phat_hien", "Ngày phát hiện", .date, required: true),
                FieldSpec("loai_vu_viec", "Loại vụ việc", .picker(["An ninh trật tự", "Thiên tai / Bão lũ", "Cháy nổ", "Mâu thuẫn địa bàn", "Khác"])),
                FieldSpec("muc_do", "Mức độ", .picker(["Bình thường", "Nghiêm trọng", "Khẩn cấp"])),
                FieldSpec("vi_tri", "Vị trí / Xóm", .text),
                FieldSpec("tieu_de", "Tiêu đề vụ việc", .text, required: true),
                FieldSpec("dien_bien", "Diễn biến", .multiline),
                FieldSpec("xu_ly_ban_dau", "Xử lý ban đầu", .multiline),
                FieldSpec("da_bao_cao_xa", "Đã báo cáo xã", .toggle),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Đang theo dõi", "Đang xử lý", "Đã giải quyết"]))
            ]
        ),
        "bien_ban_hop_thon": TableSchema(
            id: "bien_ban_hop_thon", title: "Biên bản họp xét duyệt thôn", icon: "doc.plaintext.fill",
            primaryKey: "loai_cuoc_hop", secondaryKey: "so_bien_ban", badgeKey: "trang_thai",
            fields: [
                FieldSpec("ngay_hop", "Ngày họp", .date, required: true),
                FieldSpec("loai_cuoc_hop", "Loại cuộc họp", .picker(["Xét duyệt nguồn NVQS", "Xét duyệt nguồn DQTV", "Họp giao ban Thôn đội", "Khác"])),
                FieldSpec("chu_tri", "Chủ trì", .text),
                FieldSpec("thu_ky", "Thư ký", .text),
                FieldSpec("so_nguoi_du", "Số người dự", .number),
                FieldSpec("thanh_phan_tham_du", "Thành phần tham dự", .multiline),
                FieldSpec("noi_dung_ket_luan", "Nội dung kết luận", .multiline),
                FieldSpec("de_xuat_len_xa", "Đề xuất lên xã", .multiline),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Đang hoàn thiện", "Đã gửi Ban CHQS xã"]))
            ]
        ),
        "bien_dong_cu_tru": TableSchema(
            id: "bien_dong_cu_tru", title: "Biến động cư trú thanh niên", icon: "airplane.departure",
            primaryKey: "ho_ten", secondaryKey: "loai_bien_dong", badgeKey: "trang_thai",
            fields: [
                FieldSpec("ho_ten", "Họ và tên", .text, required: true),
                FieldSpec("ngay_bien_dong", "Ngày biến động", .date, required: true),
                FieldSpec("loai_bien_dong", "Loại biến động", .picker(["Đi làm ăn xa", "Đi học xa", "Tạm vắng", "Chuyển đi nơi khác"])),
                FieldSpec("noi_den_hoac_ly_do", "Nơi đến / Lý do", .text),
                FieldSpec("du_kien_tro_ve", "Dự kiến trở về", .date),
                FieldSpec("nguoi_bao_tin", "Người báo tin", .text),
                FieldSpec("trang_thai", "Trạng thái", .picker(["Đang vắng mặt", "Đã trở về"])),
                FieldSpec("ghi_chu", "Ghi chú", .multiline)
            ]
        )
    ]
}
