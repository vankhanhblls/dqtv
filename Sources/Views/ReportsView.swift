import SwiftUI

struct ReportsView: View {
    @State private var shareURL: URL?
    @State private var errorMsg: String?
    @State private var isExporting = false

    var body: some View {
        List {
            if let err = errorMsg {
                Text(err).font(.footnote).foregroundColor(AppTheme.danger)
            }
            ForEach(AppSchemas.reports) { rep in
                HStack(spacing: 12) {
                    Image(systemName: rep.icon)
                        .foregroundColor(AppTheme.primary)
                        .frame(width: 30)
                    NavigationLink(rep.title) {
                        ReportDetailView(report: rep)
                    }
                    Button {
                        Task { await exportExcel(rep) }
                    } label: {
                        Image(systemName: "arrow.down.doc.fill")
                            .foregroundColor(AppTheme.info)
                    }
                    .buttonStyle(.plain)
                    .disabled(isExporting)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Báo cáo & Xuất Excel")
        .sheet(item: Binding(
            get: { shareURL.map { IdentifiableURL(url: $0) } },
            set: { shareURL = $0?.url }
        )) { item in
            ShareSheet(items: [item.url])
        }
    }

    private func exportExcel(_ rep: ReportItem) async {
        isExporting = true
        defer { isExporting = false }
        do {
            let url = try await APIClient.shared.downloadFile(
                "/api/export-excel/\(rep.id)",
                suggestedName: "BaoCao_\(rep.id).xlsx"
            )
            shareURL = url
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct ReportDetailView: View {
    let report: ReportItem
    @State private var title = ""
    @State private var dateText = ""
    @State private var columns: [(key: String, label: String)] = []
    @State private var rows: [JSONRecord] = []
    @State private var isLoading = true

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Đang tải báo cáo...")
            } else {
                List {
                    Section {
                        Text(title).font(.headline)
                        Text(dateText).font(.caption).foregroundColor(.secondary)
                    }
                    Section("Dữ liệu (\(rows.count) dòng)") {
                        ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(columns.prefix(5), id: \.key) { col in
                                    let val = row.str(col.key)
                                    if !val.isEmpty {
                                        HStack {
                                            Text(col.label).font(.caption).foregroundColor(.secondary)
                                            Spacer()
                                            Text(val).font(.caption.weight(.medium))
                                        }
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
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
    }
}
