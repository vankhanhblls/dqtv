import SwiftUI

struct DQTVHubView: View {
    @State private var toastMsg: String?
    @State private var errorMsg: String?

    private let dqModules: [(id: String, title: String, subtitle: String, icon: String, color: Color)] = [
        ("dq_nguon", "Nguồn tuyển chọn DQTV", "Rà soát nguồn, nhận TB xã & kết nạp", "person.badge.plus", AppTheme.primary),
        ("dq_ho_so", "Biên chế Dân quân tự vệ", "Quản lý chiến sĩ đang phục vụ & thôi NV", "shield.checkered", AppTheme.primaryLight),
        ("dq_huan_luyen", "Huấn luyện & Kiểm tra", "Theo dõi đợt huấn luyện, điểm, xếp loại", "figure.run", AppTheme.info),
        ("dq_nhiem_vu", "Trực SSCĐ, Tuần tra & PCTT", "Ghi nhận nhiệm vụ trực, tuần tra, thiên tai", "shield.lefthalf.filled", .indigo),
        ("dq_cham_cong", "Chấm công ngày trực", "Quản lý ngày công & tổng hợp phụ cấp", "calendar.badge.clock", .orange),
        ("dq_che_do", "Chế độ & Phụ cấp", "Theo dõi và chốt chi trả phụ cấp DQTV", "banknote.fill", AppTheme.gold),
        ("dq_trang_bi", "Quân tư trang & Công cụ", "Cấp phát, theo dõi và thu hồi trang bị", "shippingbox.fill", .brown),
        ("kiem_ke_kho", "Kiểm kê kho Thôn đội", "Biên bản kiểm kê sổ sách và thực tế", "checklist", .teal),
        ("khen_thuong_ky_luat", "Khen thưởng & Kỷ luật", "Ghi nhận thi đua, khen thưởng, kỷ luật", "rosette", .purple)
    ]

    var body: some View {
        NavigationStack {
            List {
                if let toast = toastMsg {
                    Text(toast).font(.footnote.weight(.medium)).foregroundColor(AppTheme.primary)
                }
                if let err = errorMsg {
                    Text(err).font(.footnote).foregroundColor(AppTheme.danger)
                }

                Section("Thao tác hàng loạt & Lệnh triệu tập") {
                    NavigationLink {
                        TrainingOrdersView()
                    } label: {
                        Label("Lệnh gọi huấn luyện & Chấm công hàng loạt", systemImage: "doc.badge.gearshape.fill")
                            .foregroundColor(AppTheme.primary)
                    }
                    Button {
                        Task { await generateAllowance() }
                    } label: {
                        Label("Tổng hợp phụ cấp từ Chấm công", systemImage: "wand.and.stars")
                            .foregroundColor(AppTheme.gold)
                    }
                }

                Section("Phân hệ Dân quân tự vệ") {
                    ForEach(dqModules, id: \.id) { mod in
                        NavigationLink {
                            DynamicTableView(tableId: mod.id)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: mod.icon)
                                    .font(.headline)
                                    .foregroundColor(mod.color)
                                    .frame(width: 38, height: 38)
                                    .background(mod.color.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mod.title)
                                        .font(.subheadline.weight(.semibold))
                                    Text(mod.subtitle)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Dân quân tự vệ")
        }
    }

    private func generateAllowance() async {
        do {
            let res = try await APIClient.shared.requestJSON("/api/cham-cong/generate-allowance", method: "POST", body: [:])
            let created = res.objectValue?.int("created") ?? 0
            toastMsg = "Đã tổng hợp thành công \(created) phiếu phụ cấp mới."
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
