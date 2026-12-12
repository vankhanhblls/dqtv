import SwiftUI

struct AlertsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var data: JSONRecord = [:]
    @State private var isLoading = true

    private let sections: [(key: String, title: String, icon: String, color: Color, primary: String, secondary: String)] = [
        ("nam_17_chua_dk", "Nam đủ 17 tuổi chưa ĐK NVQS", "person.badge.clock", .orange, "ho_ten", "ngay_sinh"),
        ("dq_sap_het_han", "Dân quân sắp hết hạn phục vụ", "shield.slash", .red, "ho_ten", "ngay_het_han_phuc_vu"),
        ("dq_song_song_nvqs", "DQTV đang song song chờ nhập ngũ", "arrow.triangle.2.circlepath", .blue, "ho_ten", "giai_doan"),
        ("sap_xuat_ngu", "Quân nhân sắp xuất ngũ (60 ngày)", "flag.checkered", .green, "ho_ten", "du_kien_xuat_ngu"),
        ("trang_bi_chua_thu_hoi", "Quân tư trang chưa thu hồi", "shippingbox.fill", .red, "ho_ten", "ten_trang_bi"),
        ("van_ban_qua_han", "Văn bản quá hạn xử lý", "doc.badge.clock", .red, "trich_yeu", "han_xu_ly"),
        ("cong_viec_qua_han", "Lịch công tác quá hạn", "calendar.badge.exclamationmark", .orange, "tieu_de", "han_hoan_thanh"),
        ("vu_viec_antt_mo", "Vụ việc ANTT / Thiên tai đang mở", "exclamationmark.shield.fill", .red, "tieu_de", "trang_thai"),
        ("nvqs_qua_tuoi", "Hồ sơ NVQS quá độ tuổi gọi", "person.crop.circle.badge.xmark", .purple, "ho_ten", "giai_doan"),
        ("cu_tru_qua_han", "Cư trú vắng mặt quá hạn trở về", "airplane.departure", .orange, "ho_ten", "du_kien_tro_ve"),
        ("lich_truc_qua_han", "Lịch trực tuần tra chưa chốt", "figure.walk", .orange, "to_truong", "ngay_truc")
    ]

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Đang tải cảnh báo...")
                } else {
                    List {
                        ForEach(sections, id: \.key) { sec in
                            let items = data[sec.key]?.arrayValue?.compactMap { $0.objectValue } ?? []
                            if !items.isEmpty {
                                Section {
                                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(item.str(sec.primary))
                                                    .font(.subheadline.weight(.semibold))
                                                Text(item.str(sec.secondary))
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            Spacer()
                                            StatusBadge(text: "Cần xử lý", color: sec.color)
                                        }
                                    }
                                } header: {
                                    Label("\(sec.title) (\(items.count))", systemImage: sec.icon)
                                        .foregroundColor(sec.color)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Trung tâm Cảnh báo")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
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
