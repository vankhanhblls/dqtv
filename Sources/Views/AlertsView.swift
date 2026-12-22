import SwiftUI

struct AlertsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var data: JSONRecord = [:]
    @State private var isLoading = true
    @State private var filterSeverity = "Tất cả"

    private struct AlertCategory: Identifiable {
        let id: String
        let title: String
        let icon: String
        let color: Color
        let severity: String
        let primary: String
        let secondary: String
    }

    private let sections: [AlertCategory] = [
        AlertCategory(id: "nam_17_chua_dk", title: "Nam đủ 17 tuổi chưa ĐK NVQS", icon: "person.badge.clock", color: AppTheme.warning, severity: "Sắp đến hạn", primary: "ho_ten", secondary: "ngay_sinh"),
        AlertCategory(id: "dq_sap_het_han", title: "Dân quân sắp hết hạn phục vụ", icon: "shield.slash", color: AppTheme.danger, severity: "Khẩn cấp", primary: "ho_ten", secondary: "ngay_het_han_phuc_vu"),
        AlertCategory(id: "dq_song_song_nvqs", title: "DQTV đang song song chờ nhập ngũ", icon: "arrow.triangle.2.circlepath", color: AppTheme.info, severity: "Theo dõi", primary: "ho_ten", secondary: "giai_doan"),
        AlertCategory(id: "sap_xuat_ngu", title: "Quân nhân sắp xuất ngũ (60 ngày)", icon: "flag.checkered", color: AppTheme.success, severity: "Sắp đến hạn", primary: "ho_ten", secondary: "du_kien_xuat_ngu"),
        AlertCategory(id: "trang_bi_chua_thu_hoi", title: "Quân tư trang chưa thu hồi", icon: "shippingbox.fill", color: AppTheme.danger, severity: "Khẩn cấp", primary: "ho_ten", secondary: "ten_trang_bi"),
        AlertCategory(id: "van_ban_qua_han", title: "Văn bản quá hạn xử lý", icon: "doc.badge.clock", color: AppTheme.danger, severity: "Khẩn cấp", primary: "trich_yeu", secondary: "han_xu_ly"),
        AlertCategory(id: "cong_viec_qua_han", title: "Lịch công tác quá hạn", icon: "calendar.badge.exclamationmark", color: AppTheme.warning, severity: "Sắp đến hạn", primary: "tieu_de", secondary: "han_hoan_thanh"),
        AlertCategory(id: "vu_viec_antt_mo", title: "Vụ việc ANTT / Thiên tai đang mở", icon: "exclamationmark.shield.fill", color: AppTheme.danger, severity: "Khẩn cấp", primary: "tieu_de", secondary: "trang_thai"),
        AlertCategory(id: "nvqs_qua_tuoi", title: "Hồ sơ NVQS quá độ tuổi gọi", icon: "person.crop.circle.badge.xmark", color: AppTheme.indigo, severity: "Theo dõi", primary: "ho_ten", secondary: "giai_doan"),
        AlertCategory(id: "cu_tru_qua_han", title: "Cư trú vắng mặt quá hạn trở về", icon: "airplane.departure", color: AppTheme.warning, severity: "Sắp đến hạn", primary: "ho_ten", secondary: "du_kien_tro_ve"),
        AlertCategory(id: "lich_truc_qua_han", title: "Lịch trực tuần tra chưa chốt", icon: "figure.walk", color: AppTheme.warning, severity: "Sắp đến hạn", primary: "to_truong", secondary: "ngay_truc")
    ]

    private let filterOptions = ["Tất cả", "Khẩn cấp", "Sắp đến hạn", "Theo dõi"]

    private var visibleSections: [(AlertCategory, [JSONRecord])] {
        sections.compactMap { sec in
            if filterSeverity != "Tất cả" && sec.severity != filterSeverity { return nil }
            let items = data[sec.id]?.arrayValue?.compactMap { $0.objectValue } ?? []
            return items.isEmpty ? nil : (sec, items)
        }
    }

    private var totalCount: Int {
        data.int("total")
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filter bar
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(filterOptions, id: \.self) { opt in
                            let isSel = filterSeverity == opt
                            Button {
                                Haptics.light()
                                filterSeverity = opt
                            } label: {
                                Text(opt)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .background(isSel ? AppTheme.primary : AppTheme.surface)
                                    .foregroundColor(isSel ? .white : .primary)
                                    .overlay(
                                        Capsule().strokeBorder(isSel ? Color.clear : AppTheme.border, lineWidth: 1)
                                    )
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
                .background(AppTheme.background)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        if isLoading {
                            ShimmerBox(height: 110, cornerRadius: 16)
                            ShimmerBox(height: 110, cornerRadius: 16)
                        } else if visibleSections.isEmpty {
                            EmptyStateView(
                                icon: "checkmark.shield.fill",
                                title: totalCount == 0 ? "Mọi chỉ tiêu đều ổn định" : "Không có cảnh báo nhóm này",
                                message: totalCount == 0
                                    ? "Hiện không có hồ sơ, văn bản hay nhiệm vụ nào quá hạn cần xử lý."
                                    : "Chọn \"Tất cả\" để xem toàn bộ \(totalCount) cảnh báo.",
                                color: AppTheme.success
                            )
                        } else {
                            ForEach(visibleSections, id: \.0.id) { sec, items in
                                SectionCard(
                                    title: "\(sec.title) (\(items.count))",
                                    icon: sec.icon,
                                    accent: sec.color
                                ) {
                                    VStack(spacing: 10) {
                                        ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                                            if idx > 0 { Divider() }
                                            HStack(spacing: 10) {
                                                VStack(alignment: .leading, spacing: 3) {
                                                    Text(item.str(sec.primary))
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundColor(.primary)
                                                    if !item.str(sec.secondary).isEmpty {
                                                        Text(item.str(sec.secondary))
                                                            .font(.caption)
                                                            .foregroundColor(.secondary)
                                                    }
                                                }
                                                Spacer()
                                                StatusBadge(text: sec.severity, color: sec.color)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                }
                .refreshable { await load() }
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Trung tâm Cảnh báo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .task {
                await load()
            }
        }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        if let res = try? await APIClient.shared.requestJSON("/api/alerts") {
            data = res.objectValue ?? [:]
        }
    }
}
