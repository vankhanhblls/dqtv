import SwiftUI

struct OperationsHubView: View {
    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Featured Tools Banner
                    VStack(spacing: 12) {
                        NavigationLink {
                            CitizenToolsView()
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Color.white.opacity(0.18))
                                        .frame(width: 48, height: 48)
                                    Image(systemName: "person.badge.clock.fill")
                                        .font(.title3)
                                        .foregroundColor(AppTheme.goldSoft)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Rà soát tuổi, API Dân cư & Excel")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(.white)
                                    Text("Tự động lọc 17t, 18–27t, đồng bộ API Dân cư & nhập danh sách")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.84))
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

                        HStack(spacing: 12) {
                            NavigationLink {
                                DocumentsView()
                            } label: {
                                quickHubCard(
                                    title: "Kho tài liệu",
                                    subtitle: "Số hóa PDF / ảnh",
                                    icon: "folder.fill",
                                    color: AppTheme.primary
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                ReportsView()
                            } label: {
                                quickHubCard(
                                    title: "Báo cáo Excel",
                                    subtitle: "29 biểu mẫu VN",
                                    icon: "chart.bar.doc.horizontal.fill",
                                    color: AppTheme.info
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Group 1: Công dân & Cư trú
                    moduleGroup(
                        title: "Công dân & Nhân khẩu",
                        icon: "person.3.fill",
                        color: AppTheme.primary,
                        items: [
                            ("cong_dan", "Hồ sơ Công dân gốc", "Hồ sơ 360°, CCCD & liên thông", "person.3.fill", AppTheme.primary),
                            ("bien_dong_cu_tru", "Biến động cư trú", "Làm ăn xa, học xa, tạm vắng", "airplane.departure", AppTheme.warning),
                            ("ho_gia_dinh", "Hộ gia đình", "Nhân khẩu, hộ chính sách", "house.fill", AppTheme.primaryBright)
                        ]
                    )

                    // Group 2: Điều hành, Văn bản & Trực ban
                    moduleGroup(
                        title: "Điều hành, Văn bản & Trực ban",
                        icon: "building.columns.fill",
                        color: AppTheme.info,
                        items: [
                            ("lich_cong_tac", "Lịch công tác", "Giao ban, nhiệm vụ & hạn", "calendar", AppTheme.info),
                            ("van_ban_di_den", "Văn bản đi / đến", "Số ký hiệu, xử lý & theo dõi", "doc.on.doc.fill", AppTheme.indigo),
                            ("so_truc_ban", "Sổ trực ban", "Tình hình địa bàn & bàn giao ca", "book.closed.fill", AppTheme.primary),
                            ("lich_truc_tuan_tra", "Lịch trực tuần tra", "Phân công tổ tuần tra địa bàn", "figure.walk", AppTheme.teal),
                            ("ke_hoach_tac_chien", "Kế hoạch SSCĐ", "Kế hoạch SSCĐ, PTDS & PCTT", "map.fill", Color(red: 146/255, green: 64/255, blue: 14/255)),
                            ("sinh_hoat_don_vi", "Sổ sinh hoạt", "Sinh hoạt định kỳ Thôn đội", "person.2.wave.2.fill", AppTheme.indigo)
                        ]
                    )

                    // Group 3: Địa bàn, DBĐV & Chính sách
                    moduleGroup(
                        title: "Địa bàn, DBĐV & Chính sách",
                        icon: "shield.lefthalf.filled",
                        color: AppTheme.gold,
                        items: [
                            ("dbdv_phuong_tien", "Phương tiện DBĐV", "Phương tiện kỹ thuật dự bị", "car.2.fill", AppTheme.info),
                            ("giao_duc_qp_an", "Tuyên truyền QP-AN", "Giáo dục quốc phòng an ninh", "megaphone.fill", AppTheme.warning),
                            ("phan_anh_an_ninh", "ANTT & Thiên tai", "Phản ánh vụ việc, bão lũ", "exclamationmark.shield.fill", AppTheme.danger),
                            ("bien_ban_hop_thon", "Biên bản họp thôn", "Họp xét duyệt NVQS, DQTV", "doc.plaintext.fill", .secondary),
                            ("chinh_sach_tham_hoi", "Chính sách hậu phương", "Thăm hỏi, tặng quà gia đình", "gift.fill", AppTheme.gold)
                        ]
                    )
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Nghiệp vụ")
        }
    }

    private func quickHubCard(title: String, subtitle: String, icon: String, color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundColor(color)
                .frame(width: 38, height: 38)
                .background(color.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .shadow(color: AppTheme.subtleCardShadow, radius: 6, x: 0, y: 2)
    }

    private func moduleGroup(
        title: String,
        icon: String,
        color: Color,
        items: [(id: String, title: String, subtitle: String, icon: String, color: Color)]
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader(title: title, icon: icon, color: color)

            LazyVGrid(columns: gridColumns, spacing: 12) {
                ForEach(items, id: \.id) { mod in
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
