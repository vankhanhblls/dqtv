import SwiftUI

struct NVQSView: View {
    @State private var selectedStage = "nguon"
    @State private var records: [JSONRecord] = []
    @State private var searchText = ""
    @State private var isLoading = false
    @State private var errorMsg: String?
    @State private var toastMsg: String?
    @State private var showCreate = false
    @State private var printReq: PrintRequest?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AppSchemas.nvqsStages) { st in
                            Button {
                                selectedStage = st.id
                                Task { await loadRecords() }
                            } label: {
                                Text(st.shortTitle)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(selectedStage == st.id ? AppTheme.primary : AppTheme.surface)
                                    .foregroundColor(selectedStage == st.id ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
                .background(AppTheme.background)

                List {
                    if let err = errorMsg {
                        Text(err).font(.footnote).foregroundColor(AppTheme.danger)
                    }
                    if let toast = toastMsg {
                        Text(toast).font(.footnote.weight(.medium)).foregroundColor(AppTheme.primary)
                    }
                    if records.isEmpty && !isLoading {
                        Text("Không có hồ sơ ở giai đoạn này")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 32)
                            .listRowBackground(Color.clear)
                    } else {
                        ForEach(Array(records.enumerated()), id: \.offset) { _, rec in
                            nvqsRow(rec)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await loadRecords()
                }
            }
            .navigationTitle("Vòng đời NVQS")
            .searchable(text: $searchText, prompt: "Tìm họ tên, CCCD...")
            .onSubmit(of: .search) {
                Task { await loadRecords() }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCreate = true
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title3)
                    }
                }
            }
            .task {
                await loadRecords()
            }
            .sheet(isPresented: $showCreate) {
                if let schema = AppSchemas.schemas["nvqs_ho_so"] {
                    DynamicFormView(schema: schema, existingRecord: nil) {
                        Task { await loadRecords() }
                    }
                }
            }
            .sheet(item: $printReq) { req in
                PrintFormView(formType: req.formType, recordId: req.recordId)
            }
        }
    }

    @ViewBuilder
    private func nvqsRow(_ rec: JSONRecord) -> some View {
        let recId = rec.int("id")
        let waitCommune = rec.bool("cho_xa_thong_bao")
        let nextStage = rec["_actions"]?.objectValue?.str("next_nvqs_stage") ?? ""

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(rec.str("ho_ten"))
                        .font(.subheadline.weight(.semibold))
                    Text("NS: \(rec.str("ngay_sinh")) • CCCD: \(rec.str("cccd"))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                StatusBadge(
                    text: waitCommune ? "Chờ TB xã" : "Đã mở khóa",
                    color: waitCommune ? AppTheme.warning : AppTheme.primary
                )
            }

            HStack(spacing: 8) {
                if waitCommune && selectedStage != "du_bi" {
                    chipButton("Nhận TB xã", icon: "envelope.badge", color: AppTheme.warning) {
                        Task { await receiveCommuneNotice(recId) }
                    }
                }
                if !waitCommune && !nextStage.isEmpty {
                    chipButton("Chuyển bước", icon: "arrow.right.circle", color: AppTheme.primary) {
                        Task { await transitionStage(recId, to: nextStage) }
                    }
                }
                if selectedStage != "nguon" && selectedStage != "du_bi" {
                    chipButton("Trả về nguồn", icon: "arrow.uturn.backward", color: .orange) {
                        Task { await returnSource(recId) }
                    }
                }
                if let forms = rec["_actions"]?.objectValue?["print_forms"]?.arrayValue?.first?.objectValue {
                    chipButton(forms.str("label"), icon: "printer", color: AppTheme.info) {
                        printReq = PrintRequest(formType: forms.str("type"), recordId: recId)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func chipButton(_ title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(color.opacity(0.12))
                .foregroundColor(color)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func loadRecords() async {
        isLoading = true
        defer { isLoading = false }
        var q: [URLQueryItem] = [
            URLQueryItem(name: "filter_col", value: "giai_doan"),
            URLQueryItem(name: "filter_val", value: selectedStage)
        ]
        if !searchText.isEmpty {
            q.append(URLQueryItem(name: "q", value: searchText))
        }
        do {
            let res = try await APIClient.shared.requestJSON("/api/records/nvqs_ho_so", queryItems: q)
            records = res.arrayValue?.compactMap { $0.objectValue } ?? []
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func receiveCommuneNotice(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/workflow/commune-notify/nvqs_ho_so/\(id)",
                method: "POST",
                body: ["so_tb_xa": "TB-NVQS-IOS", "noi_dung_tb_xa": "Xác nhận thông báo cấp xã"]
            )
            toastMsg = "Đã nhận Thông báo cấp xã"
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func transitionStage(_ id: Int, to stage: String) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/nvqs/transition/\(id)",
                method: "POST",
                body: ["target_stage": stage]
            )
            toastMsg = "Đã chuyển bước NVQS thành công"
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func returnSource(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/nvqs/return-source/\(id)",
                method: "POST",
                body: ["ly_do": "Trả về nguồn chờ từ ứng dụng iOS"]
            )
            toastMsg = "Đã trả hồ sơ về nguồn chờ"
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
