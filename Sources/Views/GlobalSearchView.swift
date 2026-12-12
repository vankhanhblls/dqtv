import SwiftUI

struct GlobalSearchView: View {
    @Environment(\.dismiss) var dismiss
    @State private var query = ""
    @State private var results: JSONRecord = [:]
    @State private var isSearching = false

    var body: some View {
        NavigationStack {
            List {
                if isSearching {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                } else {
                    resultSection("Công dân gốc", key: "citizens", titleKey: "ho_ten", subKey: "cccd")
                    resultSection("Dân quân tự vệ", key: "dq", titleKey: "ho_ten", subKey: "loai_dan_quan")
                    resultSection("Nghĩa vụ quân sự", key: "nvqs", titleKey: "ho_ten", subKey: "giai_doan")
                    resultSection("Văn bản đi / đến", key: "van_ban", titleKey: "trich_yeu", subKey: "so_ky_hieu")
                    resultSection("Hộ gia đình", key: "ho_gia_dinh", titleKey: "chu_ho", subKey: "ma_ho")
                    resultSection("Tài liệu", key: "documents", titleKey: "ten_hien_thi", subKey: "loai_tai_lieu")
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $query, prompt: "Tìm họ tên, CCCD, số văn bản, mã hộ...")
            .onSubmit(of: .search) {
                Task { await performSearch() }
            }
            .onChange(of: query) { newValue in
                if newValue.count >= 2 {
                    Task { await performSearch() }
                }
            }
            .navigationTitle("Tìm kiếm toàn hệ thống")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func resultSection(_ title: String, key: String, titleKey: String, subKey: String) -> some View {
        let items = results[key]?.arrayValue?.compactMap { $0.objectValue } ?? []
        if !items.isEmpty {
            Section("\(title) (\(items.count))") {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.str(titleKey))
                            .font(.subheadline.weight(.semibold))
                        Text(item.str(subKey))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }

    private func performSearch() async {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isSearching = true
        defer { isSearching = false }
        if let res = try? await APIClient.shared.requestJSON(
            "/api/search/global",
            queryItems: [URLQueryItem(name: "q", value: trimmed)]
        ) {
            results = res.objectValue ?? [:]
        }
    }
}
