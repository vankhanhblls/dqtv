import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var router: AppRouter

    @State private var searchText = ""
    @State private var selectedCategory = "Tất cả"
    @State private var shareURL: URL?
    @State private var exportingId: String?

    private let categories = ["Tất cả", "DQTV", "NVQS", "Điều hành"]

    private var filteredReports: [ReportItem] {
        AppSchemas.reports.filter { rep in
            let matchesCat: Bool = {
                switch selectedCategory {
                case "DQTV": return rep.id.hasPrefix("dq_") || rep.id == "quyet_toan_phu_cap" || rep.id == "kiem_ke_kho" || rep.id == "khen_thuong_ky_luat"
                case "NVQS": return rep.id.hasPrefix("nvqs_") || rep.id == "cong_dan" || rep.id == "bien_dong_cu_tru"
                case "Điều hành": return !rep.id.hasPrefix("dq_") && !rep.id.hasPrefix("nvqs_") && rep.id != "cong_dan"
                default: return true
                }
            }()
            let q = searchText.trimmingCharacters(in: .whitespaces).lowercased()
            let matchesSearch = q.isEmpty || rep.title.lowercased().contains(q)
            return matchesCat && matchesSearch
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories, id: \.self) { cat in
                        let isSel = selectedCategory == cat
                        Button {
                            Haptics.light()
                            selectedCategory = cat
                        } label: {
                            Text(cat)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 14)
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
                LazyVStack(spacing: 10) {
                    ForEach(filteredReports) { rep in
                        HStack(spacing: 12) {
                            NavigationLink {
                                ReportDetailView(report: rep)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: rep.icon)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(AppTheme.primary)
                                        .frame(width: 40, height: 40)
                                        .background(AppTheme.primary.opacity(0.11))
                                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(rep.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundColor(.primary)
                                            .multilineTextAlignment(.leading)
                                        Text("Xem trước & xuất .xlsx chuẩn VN")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                Task { await exportExcel(rep) }
                            } label: {
                                if exportingId == rep.id {
                                    ProgressView()
                                        .frame(width: 36, height: 36)
                                } else {
                                    Image(systemName: "arrow.down.doc.fill")
                                        .font(.headline)
                                        .foregroundColor(AppTheme.info)
                                        .frame(width: 36, height: 36)
                                        .background(AppTheme.info.opacity(0.12))
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                            }
                            .buttonStyle(.plain)
                            .disabled(exportingId != nil)
                        }
                        .padding(12)
                        .background(AppTheme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .shadow(color: AppTheme.subtleCardShadow, radius: 5, x: 0, y: 2)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Báo cáo & Xuất Excel")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Tìm tên biểu mẫu báo cáo...")
        .sheet(item: Binding(
            get: { shareURL.map { IdentifiableURL(url: $0) } },
            set: { shareURL = $0?.url }
        )) { item in
            ShareSheet(items: [item.url])
        }
    }

    private func exportExcel(_ rep: ReportItem) async {
        exportingId = rep.id
        defer { exportingId = nil }
        do {
            let url = try await APIClient.shared.downloadFile(
                "/api/export-excel/\(rep.id)",
                suggestedName: "BaoCao_\(rep.id).xlsx"
            )
            Haptics.success()
            shareURL = url
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}

struct ReportDetailView: View {
    let report: ReportItem
    @EnvironmentObject var router: AppRouter

    @State private var title = ""
    @State private var dateText = ""
    @State private var columns: [(key: String, label: String)] = []
    @State private var rows: [JSONRecord] = []
    @State private var isLoading = true
    @State private var isExporting = false
    @State private var shareURL: URL?

    var body: some View {
        ScrollView(showsIndicators: false) {
            if isLoading {
                VStack(spacing: 12) {
                    ShimmerBox(height: 80, cornerRadius: 16)
                    ShimmerBox(height: 110, cornerRadius: 16)
                    ShimmerBox(height: 110, cornerRadius: 16)
                }
                .padding(16)
            } else {
                VStack(spacing: 14) {
                    SectionCard(title: title.isEmpty ? report.title : title, subtitle: dateText, icon: report.icon) {
                        HStack {
                            StatusBadge(text: "\(rows.count) dòng dữ liệu", color: AppTheme.primary, icon: "tablecells")
                            Spacer()
                            Button {
                                Task { await exportExcel() }
                            } label: {
                                Label(isExporting ? "Đang xuất..." : "Xuất Excel", systemImage: "arrow.down.doc.fill")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(AppTheme.info)
                                    .foregroundColor(.white)
                                    .clipShape(Capsule())
                            }
                            .disabled(isExporting)
                        }
                    }

                    if rows.isEmpty {
                        EmptyStateView(
                            icon: report.icon,
                            title: "Chưa có dòng dữ liệu",
                            message: "Báo cáo này hiện chưa ghi nhận bản ghi nào."
                        )
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text("#\(idx + 1)")
                                            .font(.caption2.weight(.bold).monospacedDigit())
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(AppTheme.primary.opacity(0.12))
                                            .foregroundColor(AppTheme.primary)
                                            .clipShape(Capsule())
                                        Spacer()
                                    }
                                    ForEach(columns.prefix(6), id: \.key) { col in
                                        let val = row.str(col.key)
                                        if !val.isEmpty {
                                            HStack(alignment: .top) {
                                                Text(col.label)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                Spacer()
                                                Text(val)
                                                    .font(.caption.weight(.semibold))
                                                    .foregroundColor(.primary)
                                                    .multilineTextAlignment(.trailing)
                                            }
                                        }
                                    }
                                }
                                .padding(14)
                                .background(AppTheme.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(AppTheme.border, lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(report.title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            isLoading = true
            defer { isLoading = false }
            if let res = try? await APIClient.shared.requestJSON("/api/reports/data/\(report.id)"),
               let obj = res.objectValue {
                title = obj.str("title")
                dateText = obj.str("date_text")
                columns = (obj["columns"]?.arrayValue ?? []).compactMap { c in
                    guard let o = c.objectValue else { return nil }
                    return (o.str("key"), o.str("label"))
                }
                rows = (obj["rows"]?.arrayValue ?? []).compactMap { $0.objectValue }
            }
        }
        .sheet(item: Binding(
            get: { shareURL.map { IdentifiableURL(url: $0) } },
            set: { shareURL = $0?.url }
        )) { item in
            ShareSheet(items: [item.url])
        }
    }

    private func exportExcel() async {
        isExporting = true
        defer { isExporting = false }
        do {
            shareURL = try await APIClient.shared.downloadFile(
                "/api/export-excel/\(report.id)",
                suggestedName: "BaoCao_\(report.id).xlsx"
            )
            Haptics.success()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}
