import SwiftUI

struct CitizenProfileView: View {
    let citizenId: Int
    @Environment(\.dismiss) var dismiss
    @State private var profile: JSONRecord = [:]
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Đang tải hồ sơ 360°...")
                } else {
                    let cit = profile["citizen"]?.objectValue ?? [:]
                    List {
                        Section("Thông tin Công dân gốc") {
                            detailRow("Họ và tên", cit.str("ho_ten"))
                            detailRow("Mã công dân", cit.str("ma_cong_dan"))
                            detailRow("Ngày sinh / Giới tính", "\(cit.str("ngay_sinh")) • \(cit.str("gioi_tinh"))")
                            detailRow("Số CCCD", cit.str("cccd"))
                            detailRow("Điện thoại", cit.str("so_dien_thoai"))
                            detailRow("Địa chỉ", cit.str("dia_chi"))
                            detailRow("Tình trạng cư trú", cit.str("tinh_trang_cu_tru"))
                            detailRow("Trình độ / Nghề nghiệp", "\(cit.str("trinh_do")) • \(cit.str("nghe_nghiep"))")
                        }

                        arraySection("Biên chế Dân quân", key: "dq_ho_so", primary: "loai_dan_quan", secondary: "trang_thai")
                        arraySection("Vòng đời NVQS", key: "nvqs_ho_so", primary: "giai_doan", secondary: "don_vi_tai_ngu")
                        arraySection("Huấn luyện DQTV", key: "dq_huan_luyen", primary: "dot_huan_luyen", secondary: "xep_loai")
                        arraySection("Quân tư trang", key: "dq_trang_bi", primary: "ten_trang_bi", secondary: "tinh_trang")
                        arraySection("Lịch sử biến động", key: "bien_dong", primary: "loai_bien_dong", secondary: "noi_dung")
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Hồ sơ Công dân 360°")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                }
            }
            .task {
                isLoading = true
                defer { isLoading = false }
                if let res = try? await APIClient.shared.requestJSON("/api/citizens/\(citizenId)/profile") {
                    profile = res.objectValue ?? [:]
                }
            }
        }
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundColor(.secondary).font(.subheadline)
            Spacer()
            Text(value.isEmpty ? "—" : value).font(.subheadline.weight(.medium)).multilineTextAlignment(.trailing)
        }
    }

    @ViewBuilder
    private func arraySection(_ title: String, key: String, primary: String, secondary: String) -> some View {
        let items = profile[key]?.arrayValue?.compactMap { $0.objectValue } ?? []
        if !items.isEmpty {
            Section("\(title) (\(items.count))") {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.str(primary)).font(.subheadline.weight(.semibold))
                        let sec = item.str(secondary)
                        if !sec.isEmpty {
                            Text(sec).font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
    }
}
