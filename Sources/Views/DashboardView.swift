import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var router: AppRouter

    @State private var stats: JSONRecord = [:]
    @State private var alertTotal: Int = 0
    @State private var isLoading = true
    @State private var errorMsg: String?
    @State private var showSearch = false
    @State private var showAlerts = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    commandHeroCard

                    if let err = errorMsg {
                        ErrorBannerView(message: err) {
                            Task { await loadData() }
                        }
                    }

                    if alertTotal > 0 {
                        priorityAlertBanner
                    }

                    quickActionsStrip

                    if isLoading && stats.isEmpty {
                        skeletonGrid
                    } else {
                        kpiGridSection
                        nvqsFunnelSection
                        financeAndLogisticsSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Tổng quan")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.light()
                        showSearch = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.subheadline.weight(.semibold))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.light()
                        showAlerts = true
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: alertTotal > 0 ? "bell.badge.fill" : "bell")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(alertTotal > 0 ? AppTheme.warning : AppTheme.primary)
                        }
                    }
                }
            }
            .refreshable {
                await loadData()
            }
            .task {
                await loadData()
            }
            .sheet(isPresented: $showSearch) {
                GlobalSearchView()
            }
            .sheet(isPresented: $showAlerts) {
                AlertsView()
            }
        }
    }

    // MARK: - Command Hero Card
    private var commandHeroCard: some View {
        ZStack(alignment: .topTrailing) {
            AppTheme.heroGradient

            // Subtle geometric emblem watermark
            Image(systemName: "star.fill")
                .font(.system(size: 110))
                .foregroundColor(AppTheme.goldSoft.opacity(0.08))
                .offset(x: 24, y: -18)

            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.16))
                            .frame(width: 48, height: 48)
                        Image(systemName: "star.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.goldGradient)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(vietnameseTodayString())
                            .font(.caption2.weight(.medium))
                            .foregroundColor(.white.opacity(0.78))
                        Text("Đồng chí \(auth.fullName.isEmpty ? auth.username : auth.fullName)")
                            .font(.headline.weight(.bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }
                    Spacer()
                }

                HStack(spacing: 8) {
                    HStack(spacing: 5) {
                        Image(systemName: auth.isAdmin ? "shield.lefthalf.filled" : "person.fill.checkmark")
                            .font(.caption2)
                        Text(auth.isAdmin ? "Quản trị • Thôn đội trưởng" : "Cán bộ • \(auth.role)")
                            .font(.caption2.weight(.semibold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.16))
                    .foregroundColor(.white)
                    .clipShape(Capsule())

                    HStack(spacing: 5) {
                        Circle()
                            .fill(auth.danCuConnected ? Color.green : AppTheme.goldSoft)
                            .frame(width: 6, height: 6)
                        Text(auth.danCuConnected ? "API Dân cư: Kết nối" : "Đồng bộ trực tuyến")
                            .font(.caption2.weight(.medium))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.18))
                    .foregroundColor(.white.opacity(0.92))
                    .clipShape(Capsule())

                    Spacer()
                }
            }
            .padding(18)
        }
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusLarge, style: .continuous))
        .shadow(color: AppTheme.primaryDeep.opacity(0.24), radius: 14, x: 0, y: 6)
    }

    // MARK: - Priority Alert Banner
    private var priorityAlertBanner: some View {
        Button {
            Haptics.light()
            showAlerts = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(AppTheme.warning.opacity(0.18))
                        .frame(width: 44, height: 44)
                    Image(systemName: "bell.badge.fill")
                        .font(.title3)
                        .foregroundColor(AppTheme.warning)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Cảnh báo cần xử lý")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.primary)
                        Text("\(alertTotal)")
                            .font(.caption2.weight(.bold).monospacedDigit())
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(AppTheme.warning)
                            .foregroundColor(.white)
                            .clipShape(Capsule())
                    }
                    Text("Thanh niên 17t, DQ sắp hết hạn, văn bản & lịch trực quá hạn")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.warning)
            }
            .padding(14)
            .background(AppTheme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous)
                    .strokeBorder(AppTheme.warning.opacity(0.45), lineWidth: 1.2)
            )
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous))
            .shadow(color: AppTheme.warning.opacity(0.12), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Quick Actions Strip
    private var quickActionsStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader(title: "Truy cập nhanh", icon: "bolt.fill", color: AppTheme.gold)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    Button {
                        Haptics.light()
                        showSearch = true
                    } label: {
                        quickActionPill("Tra cứu", icon: "magnifyingglass", color: AppTheme.primary)
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        AIChatView()
                    } label: {
                        quickActionPill("Trợ lý AI", icon: "sparkles", color: AppTheme.indigo)
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        CitizenToolsView()
                    } label: {
                        quickActionPill("Rà soát tuổi", icon: "person.badge.clock.fill", color: AppTheme.info)
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        TrainingOrdersView()
                    } label: {
                        quickActionPill("Lệnh HL", icon: "doc.badge.gearshape.fill", color: AppTheme.teal)
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        ReportsView()
                    } label: {
                        quickActionPill("Xuất Excel", icon: "tablecells.badge.ellipsis", color: AppTheme.gold)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func quickActionPill(_ title: String, icon: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundColor(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.13))
                .clipShape(Circle())
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(.primary)
        }
        .padding(.leading, 8)
        .padding(.trailing, 14)
        .padding(.vertical, 8)
        .background(AppTheme.surface)
        .overlay(
            Capsule().strokeBorder(AppTheme.border, lineWidth: 1)
        )
        .clipShape(Capsule())
        .shadow(color: AppTheme.subtleCardShadow, radius: 5, x: 0, y: 2)
    }

    // MARK: - Interactive KPI Grid
    private var kpiGridSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader(title: "Chỉ số Toàn thôn", icon: "chart.bar.doc.horizontal.fill")

            LazyVGrid(columns: columns, spacing: 12) {
                NavigationLink {
                    DynamicTableView(tableId: "cong_dan")
                } label: {
                    KPICard(
                        title: "Công dân gốc",
                        value: "\(stats.int("tong_cong_dan"))",
                        icon: "person.3.fill",
                        color: AppTheme.primary,
                        showChevron: true
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    DynamicTableView(tableId: "dq_ho_so")
                } label: {
                    KPICard(
                        title: "DQTV đang phục vụ",
                        value: "\(stats.int("dq_dang_phuc_vu"))",
                        icon: "shield.checkered",
                        color: AppTheme.primaryBright,
                        showChevron: true
                    )
                }
                .buttonStyle(.plain)

                Button {
                    Haptics.light()
                    router.selectedTab = .nvqs
                } label: {
                    KPICard(
                        title: "Hồ sơ NVQS",
                        value: "\(stats.int("nvqs_tong"))",
                        icon: "star.circle.fill",
                        color: AppTheme.gold,
                        showChevron: true
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    DynamicTableView(tableId: "van_ban_di_den")
                } label: {
                    KPICard(
                        title: "Văn bản chưa xong",
                        value: "\(stats.int("van_ban_chua_xong"))",
                        icon: "doc.on.doc.fill",
                        color: AppTheme.info,
                        showChevron: true
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    DynamicTableView(tableId: "lich_cong_tac")
                } label: {
                    KPICard(
                        title: "Công việc chưa xong",
                        value: "\(stats.int("cong_viec_chua_xong"))",
                        icon: "calendar.badge.exclamationmark",
                        color: AppTheme.warning,
                        showChevron: true
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    DocumentsView()
                } label: {
                    KPICard(
                        title: "Kho tài liệu",
                        value: "\(stats.int("tong_tai_lieu"))",
                        icon: "folder.fill",
                        color: AppTheme.indigo,
                        showChevron: true
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - NVQS 8-Step Interactive Pipeline
    private var nvqsFunnelSection: some View {
        let stages: [(id: String, step: Int, label: String, count: Int)] = [
            ("nguon", 1, "Nguồn thanh niên", stats.int("nvqs_nguon")),
            ("dang_ky_17", 2, "Đăng ký lần đầu (17t)", stats.int("nvqs_dk17")),
            ("so_tuyen", 3, "Sơ tuyển / Hoãn miễn", stats.int("nvqs_so_tuyen")),
            ("kham_sk", 4, "Khám sức khỏe", stats.int("nvqs_kham_sk")),
            ("goi_nhap_ngu", 5, "Gọi nhập ngũ", stats.int("nvqs_nhap_ngu")),
            ("tai_ngu", 6, "Quân nhân tại ngũ", stats.int("nvqs_tai_ngu")),
            ("xuat_ngu", 7, "Đã xuất ngũ", stats.int("nvqs_xuat_ngu")),
            ("du_bi", 8, "Quân nhân dự bị", stats.int("nvqs_du_bi"))
        ]
        let maxVal = max(stages.map(\.count).max() ?? 1, 1)

        return SectionCard(
            title: "Vòng đời NVQS (8 bước)",
            subtitle: "Chạm vào từng bước để mở danh sách chi tiết",
            icon: "chart.bar.fill",
            accent: AppTheme.primary
        ) {
            VStack(spacing: 11) {
                ForEach(stages, id: \.id) { stage in
                    Button {
                        Haptics.light()
                        router.openNVQS(stage: stage.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 8) {
                                Text("\(stage.step)")
                                    .font(.caption2.weight(.bold).monospacedDigit())
                                    .frame(width: 20, height: 20)
                                    .background(stage.count > 0 ? AppTheme.primary.opacity(0.14) : AppTheme.surfaceSecondary)
                                    .foregroundColor(stage.count > 0 ? AppTheme.primary : .secondary)
                                    .clipShape(Circle())

                                Text(stage.label)
                                    .font(.caption.weight(.medium))
                                    .foregroundColor(.primary)

                                Spacer()

                                Text("\(stage.count)")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundColor(stage.count > 0 ? AppTheme.primary : .secondary)

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.secondary.opacity(0.5))
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(AppTheme.surfaceSecondary)
                                    if stage.count > 0 {
                                        Capsule()
                                            .fill(AppTheme.heroGradient)
                                            .frame(width: max(10, geo.size.width * CGFloat(stage.count) / CGFloat(maxVal)))
                                    }
                                }
                            }
                            .frame(height: 7)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Finance & Logistics Section
    private var financeAndLogisticsSection: some View {
        let daChi = stats.int("tien_da_chi")
        let chuaChi = stats.int("tien_chua_chi")
        let tongChi = max(daChi + chuaChi, 1)
        let paidRatio = CGFloat(daChi) / CGFloat(tongChi)

        return SectionCard(
            title: "Tài chính & Hậu cần Thôn đội",
            subtitle: "Tiến độ chi trả phụ cấp & quân tư trang",
            icon: "banknote.fill",
            accent: AppTheme.gold
        ) {
            VStack(spacing: 14) {
                // Allowance progress bar
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Đã chi trả")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text(formatVND(daChi))
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundColor(AppTheme.primary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("Chưa chi trả")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text(formatVND(chuaChi))
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundColor(AppTheme.warning)
                        }
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(AppTheme.warning.opacity(0.22))
                            Capsule()
                                .fill(AppTheme.primary)
                                .frame(width: daChi > 0 ? max(8, geo.size.width * paidRatio) : 0)
                        }
                    }
                    .frame(height: 10)
                }
                .padding(12)
                .background(AppTheme.surfaceSecondary.opacity(0.65))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                // 2x2 Logistics Tiles
                LazyVGrid(columns: columns, spacing: 10) {
                    miniStatTile(
                        label: "Trang bị đang cấp",
                        value: "\(stats.int("trang_bi_dang_cap")) món",
                        icon: "shippingbox.fill",
                        color: AppTheme.info
                    )
                    miniStatTile(
                        label: "Chấm công chờ tính",
                        value: "\(stats.int("cham_cong_chua_tinh")) lượt",
                        icon: "calendar.badge.clock",
                        color: AppTheme.warning
                    )
                    miniStatTile(
                        label: "Hộ gia đình",
                        value: "\(stats.int("tong_ho_gia_dinh")) hộ",
                        icon: "house.fill",
                        color: AppTheme.teal
                    )
                    miniStatTile(
                        label: "PT kỹ thuật DBĐV",
                        value: "\(stats.int("tong_phuong_tien_dbdv")) PT",
                        icon: "car.2.fill",
                        color: AppTheme.indigo
                    )
                }
            }
        }
    }

    private func miniStatTile(label: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundColor(color)
                .frame(width: 30, height: 30)
                .background(color.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Text(label)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(AppTheme.surfaceSecondary.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Loading Skeleton
    private var skeletonGrid: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(0..<6, id: \.self) { _ in
                    ShimmerBox(height: 112, cornerRadius: AppTheme.radiusMedium)
                }
            }
            ShimmerBox(height: 240, cornerRadius: AppTheme.radiusMedium)
        }
    }

    // MARK: - Data Fetch
    private func loadData() async {
        isLoading = true
        defer { isLoading = false }
        do {
            async let dashReq = APIClient.shared.requestJSON("/api/dashboard")
            async let alertReq = APIClient.shared.requestJSON("/api/alerts")
            let (dashRes, alertRes) = try await (dashReq, alertReq)
            self.stats = dashRes.objectValue ?? [:]
            self.alertTotal = alertRes.objectValue?.int("total") ?? 0
            self.errorMsg = nil
        } catch {
            self.errorMsg = error.localizedDescription
        }
    }
}
