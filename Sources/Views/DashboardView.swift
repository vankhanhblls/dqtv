import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var auth: AuthManager
    @State private var stats: JSONRecord = [:]
    @State private var alertTotal: Int = 0
    @State private var isLoading = false
    @State private var errorMsg: String?
    @State private var showSearch = false
    @State private var showAlerts = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    heroHeader

                    if alertTotal > 0 {
                        Button {
                            showAlerts = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "bell.badge.fill")
                                    .font(.title3)
                                    .foregroundColor(.white)
                                    .frame(width: 40, height: 40)
                                    .background(AppTheme.warning)
                                    .clipShape(Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Có \(alertTotal) cảnh báo cần xử lý")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(.primary)
                                    Text("Chạm để xem chi tiết thanh niên 17t, hết hạn DQ, văn bản quá hạn")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .lineLimit(2)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.secondary)
                            }
                            .padding(14)
                            .background(AppTheme.warning.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(AppTheme.warning.opacity(0.3), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }

                    if let err = errorMsg {
                        Text(err)
                            .font(.footnote)
                            .foregroundColor(AppTheme.danger)
                            .padding()
                    }

                    LazyVGrid(columns: columns, spacing: 12) {
                        KPICard(title: "Công dân gốc", value: "\(stats.int("tong_cong_dan"))", icon: "person.3.fill", color: AppTheme.primary)
                        KPICard(title: "DQTV đang phục vụ", value: "\(stats.int("dq_dang_phuc_vu"))", icon: "shield.checkered", color: AppTheme.primaryLight)
                        KPICard(title: "Hồ sơ NVQS", value: "\(stats.int("nvqs_tong"))", icon: "star.circle.fill", color: AppTheme.gold)
                        KPICard(title: "Văn bản chưa xong", value: "\(stats.int("van_ban_chua_xong"))", icon: "doc.on.doc.fill", color: AppTheme.info)
                        KPICard(title: "Công việc chưa xong", value: "\(stats.int("cong_viec_chua_xong"))", icon: "calendar.badge.exclamationmark", color: AppTheme.warning)
                        KPICard(title: "Kho tài liệu", value: "\(stats.int("tong_tai_lieu"))", icon: "folder.fill", color: .purple)
                    }

                    SectionCard(title: "Tiến độ Vòng đời NVQS (8 bước)", icon: "chart.bar.fill") {
                        let stages: [(String, Int)] = [
                            ("1. Nguồn thanh niên", stats.int("nvqs_nguon")),
                            ("2. Đăng ký lần đầu (17t)", stats.int("nvqs_dk17")),
                            ("3. Sơ tuyển / Hoãn miễn", stats.int("nvqs_so_tuyen")),
                            ("4. Khám sức khỏe", stats.int("nvqs_kham_sk")),
                            ("5. Gọi nhập ngũ", stats.int("nvqs_nhap_ngu")),
                            ("6. Quân nhân tại ngũ", stats.int("nvqs_tai_ngu")),
                            ("7. Đã xuất ngũ", stats.int("nvqs_xuat_ngu")),
                            ("8. Quân nhân dự bị", stats.int("nvqs_du_bi"))
                        ]
                        let maxVal = max(stages.map { $0.1 }.max() ?? 1, 1)
                        VStack(spacing: 10) {
                            ForEach(stages, id: \.0) { label, count in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(label)
                                            .font(.caption.weight(.medium))
                                        Spacer()
                                        Text("\(count)")
                                            .font(.caption.weight(.bold))
                                            .foregroundColor(AppTheme.primary)
                                    }
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(Color.gray.opacity(0.15))
                                            Capsule()
                                                .fill(AppTheme.heroGradient)
                                                .frame(width: max(6, geo.size.width * CGFloat(count) / CGFloat(maxVal)))
                                        }
                                    }
                                    .frame(height: 8)
                                }
                            }
                        }
                    }

                    SectionCard(title: "Tài chính & Hậu cần Thôn đội", icon: "banknote.fill") {
                        VStack(spacing: 10) {
                            infoRow("Phụ cấp đã chi trả", formatVND(stats.int("tien_da_chi")), color: AppTheme.primary)
                            Divider()
                            infoRow("Phụ cấp chưa chi", formatVND(stats.int("tien_chua_chi")), color: AppTheme.warning)
                            Divider()
                            infoRow("Quân tư trang đang cấp phát", "\(stats.int("trang_bi_dang_cap")) món", color: AppTheme.info)
                            Divider()
                            infoRow("Chấm công chưa tổng hợp", "\(stats.int("cham_cong_chua_tinh")) lượt", color: .orange)
                            Divider()
                            infoRow("Hộ gia đình / PT DBĐV", "\(stats.int("tong_ho_gia_dinh")) hộ • \(stats.int("tong_phuong_tien_dbdv")) PT", color: .secondary)
                        }
                    }
                }
                .padding(16)
            }
            .background(AppTheme.background)
            .navigationTitle("Tổng quan")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSearch = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAlerts = true
                    } label: {
                        Image(systemName: alertTotal > 0 ? "bell.badge.fill" : "bell")
                            .foregroundColor(alertTotal > 0 ? AppTheme.warning : AppTheme.primary)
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

    private var heroHeader: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 52, height: 52)
                Image(systemName: "star.fill")
                    .font(.title2)
                    .foregroundColor(AppTheme.goldSoft)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Xin chào, \(auth.fullName.isEmpty ? auth.username : auth.fullName)")
                    .font(.headline)
                    .foregroundColor(.white)
                Text(auth.isAdmin ? "Quản trị viên (Thôn đội trưởng)" : "Cán bộ (\(auth.role))")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.85))
            }
            Spacer()
        }
        .padding(18)
        .background(AppTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: AppTheme.primary.opacity(0.25), radius: 10, x: 0, y: 4)
    }

    private func infoRow(_ label: String, _ value: String, color: Color) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(color)
        }
    }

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
