import SwiftUI
import Charts

private struct ChartDatum: Identifiable {
    let id = UUID()
    let label: String
    let value: Int
}

struct StatisticsView: View {
    @State private var overview: JSONRecord = [:]
    @State private var ageStats: JSONRecord = [:]
    @State private var isLoading = true

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                if isLoading {
                    ShimmerBox(height: 220, cornerRadius: 18)
                    ShimmerBox(height: 190, cornerRadius: 18)
                    ShimmerBox(height: 190, cornerRadius: 18)
                } else {
                    ageDistributionCard

                    barBreakdownCard(
                        title: "Biên chế DQTV theo loại",
                        icon: "shield.checkered",
                        color: AppTheme.primary,
                        items: parseSeries(key: "dq_by_type", lKey: "label", vKey: "value")
                    )

                    barBreakdownCard(
                        title: "Biên chế DQTV theo tổ chức",
                        icon: "person.3.sequence.fill",
                        color: AppTheme.teal,
                        items: parseSeries(key: "dq_by_unit", lKey: "label", vKey: "value")
                    )

                    barBreakdownCard(
                        title: "Kết quả xếp loại Huấn luyện",
                        icon: "figure.run",
                        color: AppTheme.info,
                        items: parseSeries(key: "training_ratings", lKey: "label", vKey: "value")
                    )

                    barBreakdownCard(
                        title: "Tình trạng cư trú công dân",
                        icon: "house.fill",
                        color: AppTheme.indigo,
                        items: parseSeries(key: "residency", lKey: "label", vKey: "value")
                    )

                    allowanceChartCard
                }
            }
            .padding(16)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Thống kê chuyên sâu")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await loadStats() }
        .task { await loadStats() }
    }

    // MARK: - Age Group Bar Chart (Swift Charts iOS 16+)
    private var ageDistributionCard: some View {
        let data: [ChartDatum] = [
            ChartDatum(label: "Nam 17t", value: ageStats.int("nam_17")),
            ChartDatum(label: "Nam 18-25", value: ageStats.int("nam_18_25")),
            ChartDatum(label: "Nam 26-27", value: ageStats.int("nam_26_27")),
            ChartDatum(label: "Nam 28-45", value: ageStats.int("nam_28_45")),
            ChartDatum(label: "Nữ 18-40", value: ageStats.int("nu_18_40"))
        ]
        let year = ageStats.int("nam_thong_ke")

        return SectionCard(
            title: "Phân bố Nhóm độ tuổi\(year > 0 ? " (Năm \(year))" : "")",
            subtitle: "Tổng hợp nguồn NVQS & DQTV theo Luật hiện hành",
            icon: "chart.bar.xaxis",
            accent: AppTheme.primary
        ) {
            VStack(spacing: 14) {
                Chart(data) { item in
                    BarMark(
                        x: .value("Nhóm", item.label),
                        y: .value("Số lượng", item.value)
                    )
                    .foregroundStyle(AppTheme.heroGradient)
                    .cornerRadius(6)
                    .annotation(position: .top) {
                        if item.value > 0 {
                            Text("\(item.value)")
                                .font(.caption2.weight(.bold).monospacedDigit())
                                .foregroundColor(AppTheme.primary)
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .frame(height: 190)

                Divider()

                VStack(spacing: 8) {
                    ForEach(data) { d in
                        HStack {
                            Text(d.label)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(d.value) công dân")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundColor(.primary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Allowance Chart
    @ViewBuilder
    private var allowanceChartCard: some View {
        let items = parseSeries(key: "allowance_by_period", lKey: "period", vKey: "amount")
        if !items.isEmpty {
            SectionCard(
                title: "Chi trả phụ cấp theo kỳ (VNĐ)",
                subtitle: "Biến động tổng chi trả phụ cấp DQTV",
                icon: "banknote.fill",
                accent: AppTheme.gold
            ) {
                VStack(spacing: 14) {
                    Chart(items) { item in
                        BarMark(
                            x: .value("Kỳ", item.label),
                            y: .value("Số tiền", item.value)
                        )
                        .foregroundStyle(AppTheme.goldGradient)
                        .cornerRadius(6)
                    }
                    .frame(height: 170)

                    Divider()

                    VStack(spacing: 8) {
                        ForEach(items) { item in
                            HStack {
                                Text(item.label)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(formatVND(item.value))
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundColor(AppTheme.gold)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Reusable Horizontal Proportional Bar Card
    @ViewBuilder
    private func barBreakdownCard(title: String, icon: String, color: Color, items: [ChartDatum]) -> some View {
        if !items.isEmpty {
            let total = max(items.reduce(0) { $0 + $1.value }, 1)
            let maxVal = max(items.map(\.value).max() ?? 1, 1)

            SectionCard(title: title, subtitle: "Tổng: \(total)", icon: icon, accent: color) {
                VStack(spacing: 11) {
                    ForEach(items) { item in
                        let pct = Int(round(Double(item.value) * 100.0 / Double(total)))
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(item.label.isEmpty ? "Chưa phân loại" : item.label)
                                    .font(.caption.weight(.medium))
                                    .foregroundColor(.primary)
                                Spacer()
                                Text("\(item.value) (\(pct)%)")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundColor(color)
                            }
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(AppTheme.surfaceSecondary)
                                    Capsule()
                                        .fill(color)
                                        .frame(width: item.value > 0 ? max(8, geo.size.width * CGFloat(item.value) / CGFloat(maxVal)) : 0)
                                }
                            }
                            .frame(height: 8)
                        }
                    }
                }
            }
        }
    }

    private func parseSeries(key: String, lKey: String, vKey: String) -> [ChartDatum] {
        (overview[key]?.arrayValue ?? []).compactMap { val in
            guard let o = val.objectValue else { return nil }
            return ChartDatum(label: o.str(lKey), value: o.int(vKey))
        }
    }

    private func loadStats() async {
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
