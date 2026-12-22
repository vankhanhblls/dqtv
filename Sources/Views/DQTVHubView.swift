import SwiftUI

struct DQTVHubView: View {
    @EnvironmentObject var router: AppRouter
    @State private var isGenerating = false
    @State private var showConfirmAllowance = false
    @State private var errorMsg: String?

    private struct ModuleGroup: Identifiable {
        let id: String
        let title: String
        let icon: String
        let color: Color
        let items: [(id: String, title: String, subtitle: String, icon: String, color: Color)]
    }

    private let groups: [ModuleGroup] = [
        ModuleGroup(
            id: "force",
            title: "Quản lý Lực lượng",
            icon: "person.3.sequence.fill",
            color: AppTheme.primary,
            items: [
                ("dq_nguon", "Nguồn tuyển chọn", "Rà soát nguồn, TB xã & kết nạp", "person.badge.plus", AppTheme.primary),
                ("dq_ho_so", "Biên chế DQTV", "Chiến sĩ đang phục vụ & thôi NV", "shield.checkered", AppTheme.primaryBright),
                ("dq_huan_luyen", "Huấn luyện & KT", "Đợt huấn luyện, điểm, xếp loại", "figure.run", AppTheme.info)
            ]
        ),
        ModuleGroup(
            id: "ops",
            title: "Tác chiến & Chế độ",
            icon: "bolt.shield.fill",
            color: AppTheme.gold,
            items: [
                ("dq_nhiem_vu", "Trực SSCĐ & PCTT", "Nhiệm vụ trực, tuần tra, thiên tai", "shield.lefthalf.filled", AppTheme.indigo),
                ("dq_cham_cong", "Chấm công trực", "Ngày công & tổng hợp phụ cấp", "calendar.badge.clock", AppTheme.warning),
                ("dq_che_do", "Chế độ & Phụ cấp", "Theo dõi & chốt chi trả phụ cấp", "banknote.fill", AppTheme.gold)
            ]
        ),
        ModuleGroup(
            id: "logistics",
            title: "Kho bãi & Thi đua",
            icon: "shippingbox.fill",
            color: AppTheme.teal,
            items: [
                ("dq_trang_bi", "Quân tư trang", "Cấp phát, theo dõi & thu hồi", "shippingbox.fill", Color(red: 146/255, green: 64/255, blue: 14/255)),
                ("kiem_ke_kho", "Kiểm kê kho", "Biên bản sổ sách và thực tế", "checklist", AppTheme.teal),
                ("khen_thuong_ky_luat", "Khen thưởng & KL", "Thi đua, khen thưởng, kỷ luật", "rosette", AppTheme.indigo)
            ]
        )
    ]

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    if let err = errorMsg {
                        ErrorBannerView(message: err)
                    }

                    // Featured Batch Action Cards
                    VStack(spacing: 12) {
                        NavigationLink {
                            TrainingOrdersView()
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Color.white.opacity(0.18))
                                        .frame(width: 48, height: 48)
                                    Image(systemName: "doc.badge.gearshape.fill")
                                        .font(.title3)
                                        .foregroundColor(AppTheme.goldSoft)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Lệnh gọi HL & Chấm công hàng loạt")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(.white)
                                    Text("Lập lệnh triệu tập, in danh sách & chấm công nhanh nhiều chiến sĩ")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.82))
                                        .lineLimit(2)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(.white.opacity(0.85))
                            }
                            .padding(16)
                            .background(AppTheme.heroGradient)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous))
                            .shadow(color: AppTheme.primaryDeep.opacity(0.22), radius: 10, x: 0, y: 4)
                        }
                        .buttonStyle(.plain)

                        Button {
                            Haptics.light()
                            showConfirmAllowance = true
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "wand.and.stars")
                                    .font(.title3)
                                    .foregroundColor(AppTheme.gold)
                                    .frame(width: 44, height: 44)
                                    .background(AppTheme.gold.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Tổng hợp phụ cấp từ Chấm công")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.primary)
                                    Text("Tự động tính và tạo phiếu chi trả cho các ngày công chưa chốt")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .lineLimit(2)
                                }

                                Spacer()

                                if isGenerating {
                                    ProgressView()
                                } else {
                                    Text("Chạy")
                                        .font(.caption.weight(.bold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(AppTheme.gold.opacity(0.15))
                                        .foregroundColor(AppTheme.gold)
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(14)
                            .background(AppTheme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous)
                                    .strokeBorder(AppTheme.gold.opacity(0.32), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous))
                            .shadow(color: AppTheme.subtleCardShadow, radius: 7, x: 0, y: 2)
                        }
                        .buttonStyle(.plain)
                        .disabled(isGenerating)
                    }

                    // Module Groups
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 10) {
                            EditorialSectionHeader(title: group.title, icon: group.icon, color: group.color)

                            LazyVGrid(columns: gridColumns, spacing: 12) {
                                ForEach(group.items, id: \.id) { mod in
                                    NavigationLink {
                                        DynamicTableView(tableId: mod.id)
                                    } label: {
                                        ModuleTileCard(
                                            title: mod.title,
                                            subtitle: mod.subtitle,
                                            icon: mod.icon,
                                            color: mod.color
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Dân quân tự vệ")
            .alert("Tổng hợp phụ cấp?", isPresented: $showConfirmAllowance) {
                Button("Hủy", role: .cancel) {}
                Button("Tổng hợp ngay") {
                    Task { await generateAllowance() }
                }
            } message: {
                Text("Hệ thống sẽ quét toàn bộ lượt chấm công chưa tính và tự động lập phiếu chế độ phụ cấp.")
            }
        }
    }

    private func generateAllowance() async {
        isGenerating = true
        defer { isGenerating = false }
        do {
            let res = try await APIClient.shared.requestJSON("/api/cham-cong/generate-allowance", method: "POST", body: [:])
            let created = res.objectValue?.int("created") ?? 0
            errorMsg = nil
            router.showToast("Đã tổng hợp thành công \(created) phiếu phụ cấp mới.", style: .success)
        } catch {
            errorMsg = error.localizedDescription
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}
