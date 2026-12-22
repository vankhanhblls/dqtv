import SwiftUI
import UIKit

struct RecordDetailView: View {
    let schema: TableSchema
    let record: JSONRecord
    let onEdit: () -> Void
    let onDeleted: () -> Void

    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var router: AppRouter
    @State private var showConfirmDelete = false
    @State private var isDeleting = false

    private var recordId: Int { record.int("id") }
    private var primaryTitle: String {
        let val = record.str(schema.primaryKey)
        return val.isEmpty ? "Bản ghi #\(recordId)" : val
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Header Dossier Card
                    VStack(spacing: 12) {
                        HStack(spacing: 14) {
                            InitialsAvatar(name: primaryTitle, size: 54)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(primaryTitle)
                                    .font(.headline.weight(.bold))
                                    .foregroundColor(.primary)
                                if !record.str(schema.secondaryKey).isEmpty {
                                    Text(record.str(schema.secondaryKey))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                if let badgeKey = schema.badgeKey, !record.str(badgeKey).isEmpty {
                                    StatusBadge(text: record.str(badgeKey), color: AppTheme.primary)
                                }
                            }
                            Spacer()
                        }

                        // Quick Call / Copy Actions if phone or CCCD exists
                        let phone = record.str("so_dien_thoai")
                        let cccd = record.str("cccd")
                        if !phone.isEmpty || !cccd.isEmpty {
                            Divider()
                            HStack(spacing: 10) {
                                if !phone.isEmpty, let telURL = URL(string: "tel://\(phone.filter { $0.isNumber })") {
                                    Link(destination: telURL) {
                                        Label("Gọi \(phone)", systemImage: "phone.fill")
                                            .font(.caption.weight(.semibold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 9)
                                            .background(AppTheme.primary.opacity(0.12))
                                            .foregroundColor(AppTheme.primary)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    }
                                }
                                if !cccd.isEmpty {
                                    Button {
                                        UIPasteboard.general.string = cccd
                                        router.showToast("Đã sao chép số CCCD: \(cccd)", style: .info)
                                    } label: {
                                        Label("Chép CCCD", systemImage: "doc.on.doc")
                                            .font(.caption.weight(.semibold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 9)
                                            .background(AppTheme.info.opacity(0.12))
                                            .foregroundColor(AppTheme.info)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(AppTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous))

                    // All Schema Fields
                    SectionCard(title: "Chi tiết \(schema.title)", icon: schema.icon) {
                        VStack(spacing: 0) {
                            ForEach(Array(schema.fields.enumerated()), id: \.element.id) { idx, field in
                                if idx > 0 { Divider().padding(.vertical, 8) }
                                fieldRow(field)
                            }
                        }
                    }

                    // Action Buttons
                    HStack(spacing: 12) {
                        Button {
                            Haptics.light()
                            onEdit()
                        } label: {
                            Label("Chỉnh sửa", systemImage: "pencil")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(AppTheme.heroGradient)
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        Button(role: .destructive) {
                            Haptics.warning()
                            showConfirmDelete = true
                        } label: {
                            Label(isDeleting ? "Đang xóa..." : "Xóa", systemImage: "trash")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 13)
                                .background(AppTheme.danger.opacity(0.12))
                                .foregroundColor(AppTheme.danger)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .disabled(isDeleting)
                    }
                }
                .padding(16)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Chi tiết hồ sơ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                }
            }
            .alert("Xóa bản ghi này?", isPresented: $showConfirmDelete) {
                Button("Hủy", role: .cancel) {}
                Button("Xóa vĩnh viễn", role: .destructive) {
                    Task { await performDelete() }
                }
            } message: {
                Text("Bản ghi \"\(primaryTitle)\" sẽ bị xóa khỏi hệ thống.")
            }
        }
    }

    @ViewBuilder
    private func fieldRow(_ field: FieldSpec) -> some View {
        let rawVal: String = {
            if case .toggle = field.kind {
                return record.bool(field.id) ? "Có" : "Không"
            }
            if (field.id == "so_tien" || field.id == "gia_tri_qua"), record.int(field.id) > 0 {
                return formatVND(record.int(field.id))
            }
            return record.str(field.id)
        }()

        if case .multiline = field.kind {
            VStack(alignment: .leading, spacing: 4) {
                Text(field.label)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(rawVal.isEmpty ? "—" : rawVal)
                    .font(.subheadline)
                    .foregroundColor(rawVal.isEmpty ? .secondary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            HStack(alignment: .top, spacing: 12) {
                Text(field.label)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text(rawVal.isEmpty ? "—" : rawVal)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(rawVal.isEmpty ? .secondary : .primary)
                    .multilineTextAlignment(.trailing)
            }
        }
    }

    private func performDelete() async {
        isDeleting = true
        defer { isDeleting = false }
        do {
            _ = try await APIClient.shared.requestJSON("/api/records/\(schema.id)/\(recordId)", method: "DELETE")
            router.showToast("Đã xóa bản ghi thành công.", style: .info)
            onDeleted()
            dismiss()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}
