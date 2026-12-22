import SwiftUI

struct GlobalSearchView: View {
    @Environment(\.dismiss) var dismiss
    @State private var query = ""
    @State private var results: JSONRecord = [:]
    @State private var isSearching = false
    @State private var hasSearched = false
    @State private var searchTask: Task<Void, Never>?
    @State private var selectedCitizenId: Int?

    private var totalMatches: Int {
        ["citizens", "dq", "nvqs", "van_ban", "ho_gia_dinh", "documents"]
            .reduce(0) { $0 + (results[$1]?.arrayValue?.count ?? 0) }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    if isSearching {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Đang tra cứu toàn hệ thống...")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 32)
                    } else if !hasSearched {
                        EmptyStateView(
                            icon: "magnifyingglass.circle.fill",
                            title: "Tra cứu nhanh toàn thôn",
                            message: "Nhập tối thiểu 2 ký tự: họ tên, số CCCD, số hiệu văn bản, mã hộ gia đình hoặc tên tài liệu."
                        )
                    } else if totalMatches == 0 {
                        EmptyStateView(
                            icon: "doc.text.magnifyingglass",
                            title: "Không tìm thấy kết quả",
                            message: "Không có dữ liệu nào khớp với từ khóa \"\(query)\".",
                            color: AppTheme.warning
                        )
                    } else {
                        resultCard("Công dân gốc", icon: "person.3.fill", color: AppTheme.primary, key: "citizens", titleKey: "ho_ten", subKey: "cccd", opensCitizen: true)
                        resultCard("Dân quân tự vệ", icon: "shield.checkered", color: AppTheme.primaryBright, key: "dq", titleKey: "ho_ten", subKey: "loai_dan_quan")
                        resultCard("Nghĩa vụ quân sự", icon: "star.circle.fill", color: AppTheme.gold, key: "nvqs", titleKey: "ho_ten", subKey: "giai_doan")
                        resultCard("Văn bản đi / đến", icon: "doc.on.doc.fill", color: AppTheme.info, key: "van_ban", titleKey: "trich_yeu", subKey: "so_ky_hieu")
                        resultCard("Hộ gia đình", icon: "house.fill", color: AppTheme.teal, key: "ho_gia_dinh", titleKey: "chu_ho", subKey: "ma_ho")
                        resultCard("Kho tài liệu", icon: "folder.fill", color: AppTheme.indigo, key: "documents", titleKey: "ten_hien_thi", subKey: "loai_tai_lieu")
                    }
                }
                .padding(16)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .searchable(text: $query, prompt: "Tìm họ tên, CCCD, số văn bản, mã hộ...")
            .onSubmit(of: .search) {
                triggerSearch(immediate: true)
            }
            .onChange(of: query) { newValue in
                if newValue.trimmingCharacters(in: .whitespaces).count >= 2 {
                    triggerSearch(immediate: false)
                } else if newValue.isEmpty {
                    searchTask?.cancel()
                    results = [:]
                    hasSearched = false
                }
            }
            .navigationTitle("Tìm kiếm toàn hệ thống")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .sheet(item: Binding(
                get: { selectedCitizenId.map { IdentifiableInt(id: $0) } },
                set: { selectedCitizenId = $0?.id }
            )) { item in
                CitizenProfileView(citizenId: item.id)
            }
        }
    }

    @ViewBuilder
    private func resultCard(
        _ title: String,
        icon: String,
        color: Color,
        key: String,
        titleKey: String,
        subKey: String,
        opensCitizen: Bool = false
    ) -> some View {
        let items = results[key]?.arrayValue?.compactMap { $0.objectValue } ?? []
        if !items.isEmpty {
            SectionCard(title: "\(title) (\(items.count))", icon: icon, accent: color) {
                VStack(spacing: 10) {
                    ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                        if idx > 0 { Divider() }
                        Button {
                            if opensCitizen {
                                Haptics.light()
                                selectedCitizenId = item.int("id")
                            }
                        } label: {
                            HStack(spacing: 12) {
                                InitialsAvatar(name: item.str(titleKey), size: 36, tint: color)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.str(titleKey))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.primary)
                                        .multilineTextAlignment(.leading)
                                    if !item.str(subKey).isEmpty {
                                        Text(item.str(subKey))
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                Spacer()
                                if opensCitizen {
                                    StatusBadge(text: "360°", color: AppTheme.primary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func triggerSearch(immediate: Bool) {
        searchTask?.cancel()
        searchTask = Task {
            if !immediate {
                try? await Task.sleep(nanoseconds: 320_000_000)
                guard !Task.isCancelled else { return }
            }
            await performSearch()
        }
    }

    private func performSearch() async {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isSearching = true
        defer {
            isSearching = false
            hasSearched = true
        }
        if let res = try? await APIClient.shared.requestJSON(
            "/api/search/global",
            queryItems: [URLQueryItem(name: "q", value: trimmed)]
        ) {
            results = res.objectValue ?? [:]
        }
    }
}
