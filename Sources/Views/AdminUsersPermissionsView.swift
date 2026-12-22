import SwiftUI

struct AdminUsersPermissionsView: View {
    @EnvironmentObject var router: AppRouter

    @State private var selectedTab = 0
    @State private var users: [JSONRecord] = []
    @State private var roles: [(key: String, label: String)] = []
    @State private var modules: [(key: String, label: String)] = []
    @State private var matrix: [String: [String: [String: Bool]]] = [:]
    @State private var selectedRole = "thon_doi_pho"
    @State private var isLoading = true
    @State private var errorMsg: String?

    @State private var showCreateUser = false
    @State private var newUsername = ""
    @State private var newFullName = ""
    @State private var newPassword = ""
    @State private var newRole = "can_bo"

    @State private var resetUserId: Int?
    @State private var resetNewPassword = ""
    @State private var deleteUserId: Int?

    private let roleOptions = [
        ("admin", "Quản trị (Thôn đội trưởng)"),
        ("thon_doi_pho", "Thôn đội phó"),
        ("can_bo", "Cán bộ hỗ trợ"),
        ("viewer", "Chỉ xem & In báo cáo")
    ]

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $selectedTab) {
                Text("Tài khoản (\(users.count))").tag(0)
                Text("Ma trận phân quyền").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(AppTheme.background)

            if selectedTab == 0 {
                usersList
            } else {
                permissionsMatrixView
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Tài khoản & Phân quyền")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if selectedTab == 0 {
                    Button {
                        Haptics.light()
                        showCreateUser = true
                    } label: {
                        Image(systemName: "person.badge.plus")
                            .font(.headline)
                    }
                } else {
                    Button("Lưu quyền") {
                        Task { await saveMatrix() }
                    }
                    .fontWeight(.bold)
                }
            }
        }
        .task {
            await loadAll()
        }
        .sheet(isPresented: $showCreateUser) {
            NavigationStack {
                Form {
                    Section("Thông tin tài khoản mới") {
                        TextField("Tên đăng nhập", text: $newUsername)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        TextField("Họ và tên", text: $newFullName)
                        SecureField("Mật khẩu (tối thiểu 4 ký tự)", text: $newPassword)
                        Picker("Vai trò", selection: $newRole) {
                            ForEach(roleOptions, id: \.0) { key, label in
                                Text(label).tag(key)
                            }
                        }
                    }
                }
                .navigationTitle("Tạo tài khoản mới")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Hủy") { showCreateUser = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Tạo") {
                            Task { await createUser() }
                        }
                        .fontWeight(.bold)
                        .disabled(newUsername.trimmingCharacters(in: .whitespaces).isEmpty || newPassword.count < 4)
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .sheet(item: Binding(
            get: { resetUserId.map { IdentifiableInt(id: $0) } },
            set: { resetUserId = $0?.id }
        )) { item in
            NavigationStack {
                Form {
                    Section("Đặt mật khẩu mới") {
                        SecureField("Mật khẩu mới (tối thiểu 4 ký tự)", text: $resetNewPassword)
                    }
                }
                .navigationTitle("Đặt lại mật khẩu")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Hủy") { resetUserId = nil }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Lưu") {
                            Task { await resetPassword(item.id) }
                        }
                        .fontWeight(.bold)
                        .disabled(resetNewPassword.count < 4)
                    }
                }
            }
            .presentationDetents([.height(240)])
        }
        .alert(
            "Xóa tài khoản cán bộ?",
            isPresented: Binding(
                get: { deleteUserId != nil },
                set: { if !$0 { deleteUserId = nil } }
            )
        ) {
            Button("Hủy", role: .cancel) { deleteUserId = nil }
            Button("Xóa vĩnh viễn", role: .destructive) {
                if let uid = deleteUserId {
                    deleteUserId = nil
                    Task { await deleteUser(uid) }
                }
            }
        } message: {
            Text("Tài khoản này sẽ không còn quyền đăng nhập vào hệ thống.")
        }
    }

    private var usersList: some View {
        List {
            if let err = errorMsg {
                ErrorBannerView(message: err) { Task { await loadAll() } }
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

            if isLoading && users.isEmpty {
                ForEach(0..<3, id: \.self) { _ in
                    ShimmerBox(height: 100, cornerRadius: 16)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            } else {
                ForEach(Array(users.enumerated()), id: \.offset) { _, u in
                    let uid = u.int("id")
                    let uname = u.str("username")
                    let role = u.str("role")
                    let displayName = u.str("full_name").isEmpty ? uname : u.str("full_name")

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            InitialsAvatar(name: displayName, size: 42, tint: role == "admin" ? AppTheme.primary : AppTheme.info)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(displayName)
                                    .font(.subheadline.weight(.bold))
                                Text("@\(uname) • \(u.str("created_at"))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            StatusBadge(text: role, color: role == "admin" ? AppTheme.primary : AppTheme.info)
                        }

                        Divider()

                        HStack(spacing: 8) {
                            Menu {
                                ForEach(roleOptions, id: \.0) { rKey, rLabel in
                                    Button(rLabel) {
                                        Task { await updateUserRole(uid, role: rKey) }
                                    }
                                }
                            } label: {
                                Label("Đổi vai trò", systemImage: "person.2.badge.gearshape")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(AppTheme.info.opacity(0.12))
                                    .foregroundColor(AppTheme.info)
                                    .clipShape(Capsule())
                            }

                            ActionPillButton(title: "Đặt lại MK", icon: "key.fill", color: AppTheme.warning) {
                                resetNewPassword = ""
                                resetUserId = uid
                            }

                            Spacer()
                        }
                    }
                    .padding(14)
                    .background(AppTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: AppTheme.subtleCardShadow, radius: 6, x: 0, y: 2)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .swipeActions {
                        if uname != "admin" {
                            Button(role: .destructive) {
                                deleteUserId = uid
                            } label: {
                                Label("Xóa", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .refreshable { await loadAll() }
    }

    private var permissionsMatrixView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                if let err = errorMsg {
                    ErrorBannerView(message: err)
                }

                SectionCard(title: "Vai trò đang cấu hình", icon: "person.badge.key.fill") {
                    Picker("Vai trò", selection: $selectedRole) {
                        ForEach(roles.filter { $0.key != "admin" }, id: \.key) { r in
                            Text(r.label).tag(r.key)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                ForEach(modules, id: \.key) { mod in
                    SectionCard(
                        title: mod.label,
                        icon: "square.grid.2x2",
                        trailing: AnyView(
                            Button("Bật hết") {
                                setAllPerms(role: selectedRole, mod: mod.key, enabled: true)
                            }
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.primary)
                        )
                    ) {
                        VStack(spacing: 8) {
                            permToggle("Xem dữ liệu", role: selectedRole, mod: mod.key, action: "can_view")
                            Divider()
                            permToggle("Thêm mới", role: selectedRole, mod: mod.key, action: "can_create")
                            Divider()
                            permToggle("Chỉnh sửa", role: selectedRole, mod: mod.key, action: "can_edit")
                            Divider()
                            permToggle("Xóa bản ghi", role: selectedRole, mod: mod.key, action: "can_delete")
                            Divider()
                            permToggle("Phê duyệt / Chuyển bước", role: selectedRole, mod: mod.key, action: "can_approve")
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    private func setAllPerms(role: String, mod: String, enabled: Bool) {
        Haptics.light()
        var rMap = matrix[role] ?? [:]
        var mMap = rMap[mod] ?? [:]
        for act in ["can_view", "can_create", "can_edit", "can_delete", "can_approve"] {
            mMap[act] = enabled
        }
        rMap[mod] = mMap
        matrix[role] = rMap
    }

    private func permToggle(_ label: String, role: String, mod: String, action: String) -> some View {
        Toggle(label, isOn: Binding(
            get: { matrix[role]?[mod]?[action] ?? false },
            set: { newVal in
                var rMap = matrix[role] ?? [:]
                var mMap = rMap[mod] ?? [:]
                mMap[action] = newVal
                rMap[mod] = mMap
                matrix[role] = rMap
            }
        ))
        .font(.subheadline)
        .tint(AppTheme.primary)
    }

    private func loadAll() async {
        isLoading = true
        defer { isLoading = false }
        do {
            async let uReq = APIClient.shared.requestJSON("/api/users")
            async let pReq = APIClient.shared.requestJSON("/api/permissions/matrix")
            let (uRes, pRes) = try await (uReq, pReq)
            users = uRes.arrayValue?.compactMap { $0.objectValue } ?? []
            if let pObj = pRes.objectValue {
                roles = (pObj["roles"]?.arrayValue ?? []).compactMap {
                    guard let o = $0.objectValue else { return nil }
                    return (o.str("key"), o.str("label"))
                }
                modules = (pObj["modules"]?.arrayValue ?? []).compactMap {
                    guard let o = $0.objectValue else { return nil }
                    return (o.str("key"), o.str("label"))
                }
                if let mObj = pObj["matrix"]?.objectValue {
                    var parsed: [String: [String: [String: Bool]]] = [:]
                    for (rKey, rVal) in mObj {
                        var modDict: [String: [String: Bool]] = [:]
                        if let modsObj = rVal.objectValue {
                            for (mKey, mVal) in modsObj {
                                if let actsObj = mVal.objectValue {
                                    var actDict: [String: Bool] = [:]
                                    for (aKey, aVal) in actsObj {
                                        actDict[aKey] = aVal.boolValue
                                    }
                                    modDict[mKey] = actDict
                                }
                            }
                        }
                        parsed[rKey] = modDict
                    }
                    matrix = parsed
                }
            }
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func createUser() async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/users",
                method: "POST",
                body: [
                    "username": newUsername,
                    "full_name": newFullName,
                    "password": newPassword,
                    "role": newRole
                ]
            )
            newUsername = ""
            newFullName = ""
            newPassword = ""
            showCreateUser = false
            router.showToast("Đã tạo tài khoản cán bộ thành công.", style: .success)
            await loadAll()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func updateUserRole(_ uid: Int, role: String) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/users/\(uid)/role",
                method: "PUT",
                body: ["role": role]
            )
            router.showToast("Đã cập nhật vai trò cán bộ.", style: .success)
            await loadAll()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func resetPassword(_ uid: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/users/\(uid)/reset-password",
                method: "POST",
                body: ["new_password": resetNewPassword]
            )
            resetUserId = nil
            router.showToast("Đã đặt lại mật khẩu thành công.", style: .success)
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func deleteUser(_ uid: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/users/\(uid)", method: "DELETE")
            router.showToast("Đã xóa tài khoản.", style: .info)
            await loadAll()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func saveMatrix() async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/permissions/matrix",
                method: "PUT",
                body: ["matrix": matrix]
            )
            router.showToast("Đã lưu ma trận phân quyền thành công.", style: .success)
            errorMsg = nil
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}
