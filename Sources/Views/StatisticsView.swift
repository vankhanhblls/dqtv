import SwiftUI

struct StatisticsView: View {
    @State private var overview: JSONRecord = [:]
    @State private var ageStats: JSONRecord = [:]
    @State private var isLoading = true

    var body: some View {
        List {
            if isLoading {
                ProgressView("Đang tải thống kê...")
            } else {
                Section("Thống kê theo Nhóm độ tuổi (Năm \(ageStats.int("nam_thong_ke")))") {
                    statRow("Nam đủ 17 tuổi", "\(ageStats.int("nam_17"))")
                    statRow("Nam 18–25 tuổi", "\(ageStats.int("nam_18_25"))")
                    statRow("Nam 26–27 tuổi (CĐ/ĐH)", "\(ageStats.int("nam_26_27"))")
                    statRow("Nam 28–45 tuổi (DQTV)", "\(ageStats.int("nam_28_45"))")
                    statRow("Nữ 18–40 tuổi (DQTV)", "\(ageStats.int("nu_18_40"))")
                }

                kvSection("Biên chế DQTV theo loại", key: "dq_by_type", lKey: "label", vKey: "value")
                kvSection("Biên chế DQTV theo tổ chức", key: "dq_by_unit", lKey: "label", vKey: "value")
                kvSection("Kết quả xếp loại Huấn luyện", key: "training_ratings", lKey: "label", vKey: "value")
                kvSection("Tình trạng cư trú công dân", key: "residency", lKey: "label", vKey: "value")
                kvSection("Chi trả phụ cấp theo kỳ (VNĐ)", key: "allowance_by_period", lKey: "period", vKey: "amount", isMoney: true)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Thống kê chuyên sâu")
        .task {
            isLoading = true
            defer { isLoading = false }
            if let r1 = try? await APIClient.shared.requestJSON("/api/statistics/overview") {
                overview = r1.objectValue ?? [:]
            }
            if let r2 = try? await APIClient.shared.requestJSON("/api/tools/quick-stats-by-age") {
                ageStats = r2.objectValue ?? [:]
            }
        }
    }

    private func statRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.subheadline)
            Spacer()
            Text(value).font(.subheadline.weight(.bold)).foregroundColor(AppTheme.primary)
        }
    }

    @ViewBuilder
    private func kvSection(_ title: String, key: String, lKey: String, vKey: String, isMoney: Bool = false) -> some View {
        let items = overview[key]?.arrayValue?.compactMap { $0.objectValue } ?? []
        if !items.isEmpty {
            Section(title) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                    let val = isMoney ? formatVND(it.int(vKey)) : "\(it.int(vKey))"
                    statRow(it.str(lKey), val)
                }
            }
        }
    }
}
