import SwiftUI
import UIKit

struct DynamicFormView: View {
    let schema: TableSchema
    let existingRecord: JSONRecord?
    let onSaved: () -> Void

    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var router: AppRouter

    @State private var values: [String: String] = [:]
    @State private var boolValues: [String: Bool] = [:]
    @State private var isSaving = false
    @State private var errorMsg: String?

    var isEditing: Bool { existingRecord != nil }

    private var requiredFields: [FieldSpec] {
        schema.fields.filter { $0.required }
    }

    private var optionalFields: [FieldSpec] {
        schema.fields.filter { !$0.required }
    }

    var body: some View {
        NavigationStack {
            Form {
                if let err = errorMsg {
                    Section {
                        ErrorBannerView(message: err)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                }

                if !requiredFields.isEmpty {
                    Section {
                        ForEach(requiredFields) { field in
                            fieldInput(field)
                        }
                    } header: {
                        Label("Thông tin bắt buộc", systemImage: "asterisk.circle.fill")
                            .foregroundColor(AppTheme.primary)
                    }
                }

                if !optionalFields.isEmpty {
                    Section {
                        ForEach(optionalFields) { field in
                            fieldInput(field)
                        }
                    } header: {
                        Label("Thông tin chi tiết", systemImage: "list.bullet.rectangle")
                    }
                }
            }
            .navigationTitle(isEditing ? "Cập nhật hồ sơ" : "Thêm mới • \(schema.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text(isEditing ? "Cập nhật" : "Lưu mới")
                                .fontWeight(.bold)
                        }
                    }
                    .disabled(isSaving)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Xong") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                loadInitialValues()
            }
        }
    }

    @ViewBuilder
    private func fieldInput(_ field: FieldSpec) -> some View {
        let displayLabel = field.required ? "\(field.label) *" : field.label
        switch field.kind {
        case .text:
            VStack(alignment: .leading, spacing: 4) {
                Text(displayLabel)
                    .font(.caption.weight(.medium))
                    .foregroundColor(field.required ? AppTheme.primary : .secondary)
                TextField("Nhập \(field.label.lowercased())...", text: binding(for: field.id))
            }
            .padding(.vertical, 2)

        case .number:
            VStack(alignment: .leading, spacing: 4) {
                Text(displayLabel)
                    .font(.caption.weight(.medium))
                    .foregroundColor(field.required ? AppTheme.primary : .secondary)
                TextField("0", text: binding(for: field.id))
                    .keyboardType(.decimalPad)
                    .monospacedDigit()
            }
            .padding(.vertical, 2)

        case .date:
            OptionalDatePickerField(label: displayLabel, dateString: binding(for: field.id))
                .padding(.vertical, 2)

        case .multiline:
            VStack(alignment: .leading, spacing: 6) {
                Text(displayLabel)
                    .font(.caption.weight(.medium))
                    .foregroundColor(field.required ? AppTheme.primary : .secondary)
                TextEditor(text: binding(for: field.id))
                    .frame(minHeight: 84)
                    .padding(6)
                    .background(AppTheme.surfaceSecondary.opacity(0.6))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .padding(.vertical, 2)

        case .toggle:
            Toggle(displayLabel, isOn: boolBinding(for: field.id))
                .tint(AppTheme.primary)

        case .picker(let options):
            Picker(displayLabel, selection: binding(for: field.id)) {
                ForEach(options, id: \.self) { opt in
                    Text(opt.isEmpty ? "— Chưa chọn —" : opt).tag(opt)
                }
            }
        }
    }

    private func binding(for key: String) -> Binding<String> {
        Binding(
            get: { values[key] ?? "" },
            set: { values[key] = $0 }
        )
    }

    private func boolBinding(for key: String) -> Binding<Bool> {
        Binding(
            get: { boolValues[key] ?? false },
            set: { boolValues[key] = $0 }
        )
    }

    private func loadInitialValues() {
        for field in schema.fields {
            if let rec = existingRecord {
                if case .toggle = field.kind {
                    boolValues[field.id] = rec.bool(field.id)
                } else {
                    values[field.id] = rec.str(field.id)
                }
            } else {
                if case .picker(let opts) = field.kind, let first = opts.first {
                    values[field.id] = first
                } else if case .toggle = field.kind {
                    boolValues[field.id] = false
                } else {
                    values[field.id] = ""
                }
            }
        }
    }

    private func save() async {
        for field in schema.fields where field.required {
            if (values[field.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                errorMsg = "Vui lòng nhập đầy đủ trường bắt buộc: \(field.label)"
                Haptics.warning()
                return
            }
        }
        isSaving = true
        errorMsg = nil
        defer { isSaving = false }

        var payload: [String: Any] = [:]
        for field in schema.fields {
            if case .toggle = field.kind {
                payload[field.id] = boolValues[field.id] ?? false
            } else {
                payload[field.id] = values[field.id] ?? ""
            }
        }

        do {
            if let rec = existingRecord {
                let id = rec.int("id")
                _ = try await APIClient.shared.requestJSON(
                    "/api/records/\(schema.id)/\(id)",
                    method: "PUT",
                    body: payload
                )
                router.showToast("Đã cập nhật hồ sơ thành công.", style: .success)
            } else {
                _ = try await APIClient.shared.requestJSON(
                    "/api/records/\(schema.id)",
                    method: "POST",
                    body: payload
                )
                router.showToast("Đã thêm mới hồ sơ thành công.", style: .success)
            }
            onSaved()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
            Haptics.error()
        }
    }
}
