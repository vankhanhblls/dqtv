import SwiftUI
import UIKit

struct CitizenProfileView: View {
    let citizenId: Int
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var router: AppRouter
    @State private var profile: JSONRecord = [:]
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ScrollView {
                        VStack(spacing: 14) {
                            ShimmerBox(height: 140, cornerRadius: 20)
                            ShimmerBox(height: 220, cornerRadius: 16)
                            ShimmerBox(height: 120, cornerRadius: 16)
                        }
                        .padding(16)
                    }
                } else {
                    let cit = profile["citizen"]?.objectValue ?? [:]
                    let hoTen = cit.str("ho_ten")
                    let phone = cit.str("so_dien_thoai")
                    let cccd = cit.str("cccd")

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            // Executive Dossier Header
                            VStack(spacing: 14) {
                                HStack(spacing: 14) {
                                    InitialsAvatar(name: hoTen, size: 60, tint: AppTheme.goldSoft)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(hoTen.isEmpty ? "Công dân #\(citizenId)" : hoTen)
                                            .font(.title3.weight(.bold))
                                            .foregroundColor(.white)
                                        if !cit.str("ma_cong_dan").isEmpty {
                                            Text("Mã CD: \(cit.str("ma_cong_dan"))")
                                                .font(.caption.monospaced())
                                                .foregroundColor(.white.opacity(0.8))
                                        }
                                        if !cit.str("tinh_trang_cu_tru").isEmpty {
                                            Text(cit.str("tinh_trang_cu_tru"))
                                                .font(.caption2.weight(.semibold))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 4)
                                                .background(Color.white.opacity(0.18))
                                                .foregroundColor(.white)
                                                .clipShape(Capsule())
                                        }
                                    }
                                    Spacer()
                                }

                                if !phone.isEmpty || !cccd.isEmpty {
                                    HStack(spacing: 10) {
                                        if !phone.isEmpty, let telURL = URL(string: "tel://\(phone.filter { $0.isNumber })") {
                                            Link(destination: telURL) {
                                                Label("Gọi \(phone)", systemImage: "phone.fill")
                                                    .font(.caption.weight(.semibold))
                                                    .frame(maxWidth: .infinity)
                                                    .padding(.vertical, 9)
                                                    .background(Color.white.opacity(0.18))
                                                    .foregroundColor(.white)
                                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                            }
                                        }
                                        if !cccd.isEmpty {
                                            Button {
                                                UIPasteboard.general.string = cccd
                                                router.showToast("Đã sao chép số CCCD: \(cccd)", style: .info)
                                            } label: {
                                                Label("Chép CCCD", systemImage: "doc.on.doc.fill")
                                                    .font(.caption.weight(.semibold))
                                                    .frame(maxWidth: .infinity)
                                                    .padding(.vertical, 9)
                                                    .background(Color.white.opacity(0.18))
                                                    .foregroundColor(.white)
                                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                            .padding(18)
                            .background(AppTheme.heroGradient)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusLarge, style: .continuous))
                            .shadow(color: AppTheme.primaryDeep.opacity(0.24), radius: 12, x: 0, y: 5)

                            // Core Citizen Info Card
                            SectionCard(title: "Thông tin Công dân gốc", icon: "person.text.rectangle.fill") {
                                VStack(spacing: 10) {
                                    detailRow("Ngày sinh / Giới tính", "\(cit.str("ngay_sinh")) • \(cit.str("gioi_tinh"))")
                                    Divider()
                                    detailRow("Số CCCD", cccd)
                                    Divider()
                                    detailRow("Điện thoại", phone)
                                    Divider()
                                    detailRow("Địa chỉ", cit.str("dia_chi"))
                                    Divider()
                                    detailRow("Trình độ / Nghề nghiệp", "\(cit.str("trinh_do")) • \(cit.str("nghe_nghiep"))")
                                }
                            }

                            arrayCard("Biên chế Dân quân", icon: "shield.checkered", color: AppTheme.primary, key: "dq_ho_so", primary: "loai_dan_quan", secondary: "trang_thai")
                            arrayCard("Vòng đời NVQS", icon: "star.circle.fill", color: AppTheme.gold, key: "nvqs_ho_so", primary: "giai_doan", secondary: "don_vi_tai_ngu")
                            arrayCard("Huấn luyện DQTV", icon: "figure.run", color: AppTheme.info, key: "dq_huan_luyen", primary: "dot_huan_luyen", secondary: "xep_loai")
                            arrayCard("Quân tư trang", icon: "shippingbox.fill", color: AppTheme.teal, key: "dq_trang_bi", primary: "ten_trang_bi", secondary: "tinh_trang")
                            arrayCard("Lịch sử biến động", icon: "clock.arrow.circlepath", color: AppTheme.warning, key: "bien_dong", primary: "loai_bien_dong", secondary: "noi_dung")
                        }
                        .padding(16)
                    }
                }
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Hồ sơ Công dân 360°")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                        .fontWeight(.semibold)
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
        HStack(alignment: .top, spacing: 12) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || value == " • " ? "—" : value)
                .font(.subheadline.weight(.medium))
                .foregroundColor(.primary)
                .multilineTextAlignment(.trailing)
        }
    }

    @ViewBuilder
    private func arrayCard(_ title: String, icon: String, color: Color, key: String, primary: String, secondary: String) -> some View {
        let items = profile[key]?.arrayValue?.compactMap { $0.objectValue } ?? []
        if !items.isEmpty {
            SectionCard(title: "\(title) (\(items.count))", icon: icon, accent: color) {
                VStack(spacing: 10) {
                    ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                        if idx > 0 { Divider() }
                        HStack(alignment: .center, spacing: 10) {
                            Circle()
                                .fill(color)
                                .frame(width: 8, height: 8)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.str(primary))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.primary)
                                let sec = item.str(secondary)
                                if !sec.isEmpty {
                                    Text(sec)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            Spacer()
                        }
                    }
                }
            }
        }
    }
}
