import SwiftUI

struct DynamicFormView: View {
    let schema: TableSchema
    let existingRecord: JSONRecord?
    let onSaved: () -> Void

    @Environment(\.dismiss) var dismiss
    @State private var values: [String: String] = [:]
    @State private var boolValues: [String: Bool] = [:]
    @State private var isSaving = false
    @State private var errorMsg: String?

    var isEditing: Bool { existingRecord != nil }

    var body: some View {
        NavigationStack {
            Form {
                if let err = errorMsg {
                    Section {
                        Text(err)
                            .foregroundColor(AppTheme.danger)
                            .font(.footnote)
                    }
                }

                Section(schema.title) {
                    ForEach(schema.fields) { field in
                        fieldInput(field)
                    }
                }
            }
            .navigationTitle(isEditing ? "Cập nhật hồ sơ" : "Thêm mới")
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
                            Text("Lưu").fontWeight(.semibold)
                        }
                    }
                    .disabled(isSaving)
                }
            }
            .onAppear {
                loadInitialValues()
            }
        }
    }

    @ViewBuilder
    private func fieldInput(_ field: FieldSpec) -> some View {
        switch field.kind {
        case .text:
            TextField(field.label, text: binding(for: field.id))
        case .number:
            TextField(field.label, text: binding(for: field.id))
                .keyboardType(.decimalPad)
        case .date:
            TextField("\(field.label) (YYYY-MM-DD)", text: binding(for: field.id))
                .keyboardType(.numbersAndPunctuation)
        case .multiline:
            VStack(alignment: .leading, spacing: 4) {
                Text(field.label)
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextEditor(text: binding(for: field.id))
                    .frame(minHeight: 72)
            }
        case .toggle:
            Toggle(field.label, isOn: boolBinding(for: field.id))
        case .picker(let options):
            Picker(field.label, selection: binding(for: field.id)) {
                ForEach(options, id: \.self) { opt in
                    Text(opt.isEmpty ? "— Chọn —" : opt).tag(opt)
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
                errorMsg = "Vui lòng nhập \(field.label)"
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
            } else {
                _ = try await APIClient.shared.requestJSON(
                    "/api/records/\(schema.id)",
                    method: "POST",
                    body: payload
                )
            }
            onSaved()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
