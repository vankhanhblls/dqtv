import SwiftUI

struct NVQSView: View {
    @EnvironmentObject var router: AppRouter
    @State private var selectedStage = "nguon"
    @State private var records: [JSONRecord] = []
    @State private var searchText = ""
    @State private var isLoading = false
    @State private var errorMsg: String?
    @State private var showCreate = false
    @State private var detailRecord: JSONRecord?
    @State private var editingRecord: JSONRecord?
    @State private var printReq: PrintRequest?

    // Action sheets / dialogs
    @State private var communeTargetId: Int?
    @State private var communeNoticeNo = "TB-NVQS"
    @State private var communeNoticeBody = "Đã nhận thông báo chính thức từ Ban CHQS cấp xã"

    @State private var returnTargetId: Int?
    @State private var returnReason = ""

    @State private var transitionTarget: (id: Int, name: String, nextStage: String)?

    private var currentStageMeta: NVQSStage {
        AppSchemas.nvqsStages.first(where: { $0.id == selectedStage }) ?? AppSchemas.nvqsStages[0]
    }

    private var nvqsSchema: TableSchema {
        AppSchemas.schemas["nvqs_ho_so"]!
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                stageSelectorBar

                // Stage Header Banner
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(currentStageMeta.fullTitle)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.primary)
                        Text("Hiển thị \(records.count) hồ sơ trong giai đoạn này")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    StatusBadge(
                        text: "\(records.count) hồ sơ",
                        color: AppTheme.primary,
                        icon: "person.2.fill"
                    )
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(AppTheme.surface)
                .overlay(
                    Divider(), alignment: .bottom
                )

                List {
                    if let err = errorMsg {
                        ErrorBannerView(message: err) {
                            Task { await loadRecords() }
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }

                    if isLoading && records.isEmpty {
                        ForEach(0..<4, id: \.self) { _ in
                            ShimmerBox(height: 110, cornerRadius: 16)
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                        }
                    } else if records.isEmpty {
                        EmptyStateView(
                            icon: "star.circle",
                            title: "Chưa có hồ sơ NVQS",
                            message: "Không có thanh niên nào ở bước \"\(currentStageMeta.fullTitle)\".",
                            color: AppTheme.gold,
                            actionTitle: "Thêm hồ sơ NVQS"
                        ) {
                            showCreate = true
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(Array(records.enumerated()), id: \.offset) { _, rec in
                            nvqsCard(rec)
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button {
                                        editingRecord = rec
                                    } label: {
                                        Label("Sửa", systemImage: "pencil")
                                    }
                                    .tint(AppTheme.info)
                                }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(AppTheme.background)
                .refreshable {
                    await loadRecords()
                }
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Vòng đời NVQS")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Tìm họ tên, CCCD...")
            .onSubmit(of: .search) {
                Task { await loadRecords() }
            }
            .onChange(of: searchText) { newVal in
                if newVal.isEmpty {
                    Task { await loadRecords() }
                }
            }
            .onChange(of: router.pendingNVQSStage) { stage in
                if let stage = stage {
                    selectedStage = stage
                    router.pendingNVQSStage = nil
                    Task { await loadRecords() }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.light()
                        showCreate = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .task {
                if let pending = router.pendingNVQSStage {
                    selectedStage = pending
                    router.pendingNVQSStage = nil
                }
                await loadRecords()
            }
            .sheet(isPresented: $showCreate) {
                DynamicFormView(schema: nvqsSchema, existingRecord: nil) {
                    Task { await loadRecords() }
                }
            }
            .sheet(item: Binding(
                get: { detailRecord.map { IdentifiableRecord(record: $0) } },
                set: { detailRecord = $0?.record }
            )) { item in
                RecordDetailView(schema: nvqsSchema, record: item.record, onEdit: {
                    let rec = item.record
                    detailRecord = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        editingRecord = rec
                    }
                }, onDeleted: {
                    Task { await loadRecords() }
                })
            }
            .sheet(item: Binding(
                get: { editingRecord.map { IdentifiableRecord(record: $0) } },
                set: { editingRecord = $0?.record }
            )) { item in
                DynamicFormView(schema: nvqsSchema, existingRecord: item.record) {
                    Task { await loadRecords() }
                }
            }
            .sheet(item: $printReq) { req in
                PrintFormView(formType: req.formType, recordId: req.recordId)
            }
            .sheet(item: Binding(
                get: { communeTargetId.map { IdentifiableInt(id: $0) } },
                set: { communeTargetId = $0?.id }
            )) { item in
                communeNoticeSheet(recordId: item.id)
            }
            .sheet(item: Binding(
                get: { returnTargetId.map { IdentifiableInt(id: $0) } },
                set: { returnTargetId = $0?.id }
            )) { item in
                returnSourceSheet(recordId: item.id)
            }
            .alert(
                "Chuyển bước NVQS?",
                isPresented: Binding(
                    get: { transitionTarget != nil },
                    set: { if !$0 { transitionTarget = nil } }
                )
            ) {
                Button("Hủy", role: .cancel) { transitionTarget = nil }
                Button("Xác nhận chuyển") {
                    if let t = transitionTarget {
                        transitionTarget = nil
                        Task { await transitionStage(t.id, to: t.nextStage) }
                    }
                }
            } message: {
                if let t = transitionTarget {
                    let nextLabel = AppSchemas.nvqsStages.first(where: { $0.id == t.nextStage })?.fullTitle ?? t.nextStage
                    Text("Chuyển hồ sơ \"\(t.name)\" sang bước: \(nextLabel)?")
                }
            }
        }
    }

    // MARK: - Horizontal 8-Step Selector
    private var stageSelectorBar: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(AppSchemas.nvqsStages.enumerated()), id: \.element.id) { idx, st in
                        let isSelected = selectedStage == st.id
                        Button {
                            Haptics.light()
                            selectedStage = st.id
                            Task { await loadRecords() }
                        } label: {
                            HStack(spacing: 6) {
                                Text("\(idx + 1)")
                                    .font(.caption2.weight(.bold).monospacedDigit())
                                    .frame(width: 20, height: 20)
                                    .background(isSelected ? Color.white.opacity(0.22) : AppTheme.primary.opacity(0.12))
                                    .foregroundColor(isSelected ? .white : AppTheme.primary)
                                    .clipShape(Circle())
                                Text(st.shortTitle.replacingOccurrences(of: "\(idx + 1). ", with: ""))
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.leading, 6)
                            .padding(.trailing, 12)
                            .padding(.vertical, 7)
                            .background(isSelected ? AppTheme.primary : AppTheme.surface)
                            .foregroundColor(isSelected ? .white : .primary)
                            .overlay(
                                Capsule().strokeBorder(isSelected ? Color.clear : AppTheme.border, lineWidth: 1)
                            )
                            .clipShape(Capsule())
                            .shadow(color: isSelected ? AppTheme.primary.opacity(0.24) : .clear, radius: 5, x: 0, y: 2)
                        }
                        .id(st.id)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .background(AppTheme.background)
            .onChange(of: selectedStage) { newStage in
                withAnimation {
                    proxy.scrollTo(newStage, anchor: .center)
                }
            }
        }
    }

    // MARK: - Citizen NVQS Card
    @ViewBuilder
    private func nvqsCard(_ rec: JSONRecord) -> some View {
        let recId = rec.int("id")
        let name = rec.str("ho_ten")
        let waitCommune = rec.bool("cho_xa_thong_bao")
        let nextStage = rec["_actions"]?.objectValue?.str("next_nvqs_stage") ?? ""
        let health = rec.str("phan_loai_sk")
        let volunteer = rec.bool("viet_don_tinh_nguyen")

        VStack(alignment: .leading, spacing: 12) {
            Button {
                Haptics.light()
                detailRecord = rec
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    InitialsAvatar(name: name, size: 44, tint: waitCommune ? AppTheme.warning : AppTheme.primary)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(name.isEmpty ? "Hồ sơ #\(recId)" : name)
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.primary)
                            if volunteer {
                                Image(systemName: "heart.fill")
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.danger)
                            }
                        }

                        HStack(spacing: 8) {
                            if !rec.str("ngay_sinh").isEmpty {
                                Label(rec.str("ngay_sinh"), systemImage: "calendar")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            if !rec.str("cccd").isEmpty {
                                Text("• \(rec.str("cccd"))")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundColor(.secondary)
                            }
                        }

                        if !health.isEmpty || !rec.str("don_vi_tai_ngu").isEmpty {
                            HStack(spacing: 6) {
                                if !health.isEmpty {
                                    StatusBadge(text: "SK: \(health)", color: AppTheme.info)
                                }
                                if !rec.str("don_vi_tai_ngu").isEmpty {
                                    StatusBadge(text: rec.str("don_vi_tai_ngu"), color: AppTheme.teal)
                                }
                            }
                            .padding(.top, 2)
                        }
                    }

                    Spacer(minLength: 4)

                    StatusBadge(
                        text: waitCommune ? "Chờ TB xã" : "Đã mở khóa",
                        color: waitCommune ? AppTheme.warning : AppTheme.success,
                        icon: waitCommune ? "lock.fill" : "lock.open.fill"
                    )
                }
            }
            .buttonStyle(.plain)

            Divider()

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if waitCommune && selectedStage != "du_bi" {
                        ActionPillButton(title: "Nhận TB xã", icon: "envelope.badge.fill", color: AppTheme.warning, isFilled: true) {
                            communeNoticeNo = "TB-NVQS-\(recId)"
                            communeNoticeBody = "Xác nhận đã nhận thông báo cấp xã"
                            communeTargetId = recId
                        }
                    }
                    if !waitCommune && !nextStage.isEmpty {
                        ActionPillButton(title: "Chuyển bước", icon: "arrow.right.circle.fill", color: AppTheme.primary, isFilled: true) {
                            transitionTarget = (recId, name, nextStage)
                        }
                    }
                    if selectedStage != "nguon" && selectedStage != "du_bi" {
                        ActionPillButton(title: "Trả về nguồn", icon: "arrow.uturn.backward", color: AppTheme.warning) {
                            returnReason = ""
                            returnTargetId = recId
                        }
                    }
                    if let forms = rec["_actions"]?.objectValue?["print_forms"]?.arrayValue?.first?.objectValue {
                        ActionPillButton(title: forms.str("label"), icon: "printer.fill", color: AppTheme.info) {
                            printReq = PrintRequest(formType: forms.str("type"), recordId: recId)
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous))
        .shadow(color: AppTheme.subtleCardShadow, radius: 7, x: 0, y: 2)
    }

    // MARK: - Action Sheets
    private func communeNoticeSheet(recordId: Int) -> some View {
        NavigationStack {
            Form {
                Section("Thông tin Thông báo cấp xã") {
                    TextField("Số thông báo xã", text: $communeNoticeNo)
                    TextField("Nội dung thông báo", text: $communeNoticeBody, axis: .vertical)
                        .lineLimit(3...5)
                }
            }
            .navigationTitle("Nhận Thông báo cấp xã")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { communeTargetId = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") {
                        communeTargetId = nil
                        Task { await receiveCommuneNotice(recordId) }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func returnSourceSheet(recordId: Int) -> some View {
        NavigationStack {
            Form {
                Section("Lý do trả hồ sơ về nguồn chờ") {
                    TextField("Nhập lý do (VD: Tạm hoãn, không đạt SK...)", text: $returnReason, axis: .vertical)
                        .lineLimit(3...5)
                }
            }
            .navigationTitle("Trả về nguồn chờ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { returnTargetId = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") {
                        returnTargetId = nil
                        Task { await returnSource(recordId) }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Networking
    private func loadRecords() async {
        isLoading = true
        defer { isLoading = false }
        var q: [URLQueryItem] = [
            URLQueryItem(name: "filter_col", value: "giai_doan"),
            URLQueryItem(name: "filter_val", value: selectedStage)
        ]
        if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            q.append(URLQueryItem(name: "q", value: searchText.trimmingCharacters(in: .whitespaces)))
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
                body: [
                    "so_tb_xa": communeNoticeNo.isEmpty ? "TB-NVQS-IOS" : communeNoticeNo,
                    "noi_dung_tb_xa": communeNoticeBody.isEmpty ? "Xác nhận thông báo cấp xã" : communeNoticeBody
                ]
            )
            router.showToast("Đã mở khóa hồ sơ sau khi nhận TB cấp xã.", style: .success)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func transitionStage(_ id: Int, to stage: String) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/nvqs/transition/\(id)",
                method: "POST",
                body: ["target_stage": stage]
            )
            router.showToast("Đã chuyển bước NVQS thành công.", style: .success)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func returnSource(_ id: Int) async {
        do {
            let reason = returnReason.trimmingCharacters(in: .whitespacesAndNewlines)
            _ = try await APIClient.shared.requestJSON(
                "/api/nvqs/return-source/\(id)",
                method: "POST",
                body: ["ly_do": reason.isEmpty ? "Trả về nguồn chờ từ ứng dụng iOS" : reason]
            )
            router.showToast("Đã trả hồ sơ về nguồn chờ.", style: .info)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}
