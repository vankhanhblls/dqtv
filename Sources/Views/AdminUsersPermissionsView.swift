import SwiftUI

struct AdminUsersPermissionsView: View {
    @State private var selectedTab = 0
    @State private var users: [JSONRecord] = []
    @State private var roles: [(key: String, label: String)] = []
    @State private var modules: [(key: String, label: String)] = []
    @State private var matrix: [String: [String: [String: Bool]]] = [:]
    @State private var selectedRole = "thon_doi_pho"
    @State private var isLoading = false
    @State private var statusMsg: String?
    @State private var errorMsg: String?

    @State private var showCreateUser = false
    @State private var newUsername = ""
    @State private var newFullName = ""
    @State private var newPassword = ""
    @State private var newRole = "can_bo"

    @State private var resetUserId: Int?
    @State private var resetNewPassword = ""

    private let roleOptions = [
        ("admin", "Quản trị (Thôn đội trưởng)"),
        ("thon_doi_pho", "Thôn đội phó"),
        ("can_bo", "Cán bộ hỗ trợ"),
        ("viewer", "Chỉ xem & In báo cáo")
    ]

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $selectedTab) {
                Text("Tài khoản").tag(0)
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
        .navigationTitle("Tài khoản & Phân quyền")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if selectedTab == 0 {
                    Button {
                        showCreateUser = true
                    } label: {
                        Image(systemName: "person.badge.plus")
                    }
                } else {
                    Button("Lưu quyền") {
                        Task { await saveMatrix() }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .task {
            await loadAll()
        }
        .sheet(isPresented: $showCreateUser) {
            NavigationStack {
                Form {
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
                .navigationTitle("Tạo tài khoản mới")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Hủy") { showCreateUser = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Tạo") {
                            Task { await createUser() }
                        }
                    }
                }
            }
        }
        .sheet(item: Binding(
            get: { resetUserId.map { IdentifiableInt(id: $0) } },
            set: { resetUserId = $0?.id }
        )) { item in
            NavigationStack {
                Form {
                    SecureField("Mật khẩu mới (tối thiểu 4 ký tự)", text: $resetNewPassword)
                }
                .navigationTitle("Đặt lại mật khẩu")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Hủy") { resetUserId = nil }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Lưu") {
                            Task { await resetPassword(item.id) }
                        }
                    }
                }
            }
        }
    }

    private var usersList: some View {
        List {
            if let msg = statusMsg {
                Text(msg).font(.footnote).foregroundColor(AppTheme.primary)
            }
            if let err = errorMsg {
                Text(err).font(.footnote).foregroundColor(AppTheme.danger)
            }
            ForEach(Array(users.enumerated()), id: \.offset) { _, u in
                let uid = u.int("id")
                let uname = u.str("username")
                let role = u.str("role")
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(u.str("full_name").isEmpty ? uname : u.str("full_name"))
                                .font(.subheadline.weight(.semibold))
                            Text("@\(uname) • Tạo: \(u.str("created_at"))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        StatusBadge(text: role, color: role == "admin" ? AppTheme.primary : AppTheme.info)
                    }
                    HStack(spacing: 10) {
                        Menu {
                            ForEach(roleOptions, id: \.0) { rKey, rLabel in
                                Button(rLabel) {
                                    Task { await updateUserRole(uid, role: rKey) }
                                }
                            }
                        } label: {
                            Label("Đổi vai trò", systemImage: "person.2.badge.gearshape")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(AppTheme.info.opacity(0.12))
                                .foregroundColor(AppTheme.info)
                                .clipShape(Capsule())
                        }
                        Button {
                            resetNewPassword = ""
                            resetUserId = uid
                        } label: {
                            Label("Đặt lại MK", systemImage: "key")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(AppTheme.warning.opacity(0.12))
                                .foregroundColor(AppTheme.warning)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
                .swipeActions {
                    if uname != "admin" {
                        Button(role: .destructive) {
                            Task { await deleteUser(uid) }
                        } label: {
                            Label("Xóa", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable { await loadAll() }
    }

    private var permissionsMatrixView: some View {
        List {
            if let msg = statusMsg {
                Text(msg).font(.footnote).foregroundColor(AppTheme.primary)
            }
            if let err = errorMsg {
                Text(err).font(.footnote).foregroundColor(AppTheme.danger)
            }
            Section("Chọn vai trò cấu hình") {
                Picker("Vai trò", selection: $selectedRole) {
                    ForEach(roles.filter { $0.key != "admin" }, id: \.key) { r in
                        Text(r.label).tag(r.key)
                    }
                }
                .pickerStyle(.menu)
            }
            ForEach(modules, id: \.key) { mod in
                Section(mod.label) {
                    permToggle("Xem dữ liệu", role: selectedRole, mod: mod.key, action: "can_view")
                    permToggle("Thêm mới", role: selectedRole, mod: mod.key, action: "can_create")
                    permToggle("Chỉnh sửa", role: selectedRole, mod: mod.key, action: "can_edit")
                    permToggle("Xóa bản ghi", role: selectedRole, mod: mod.key, action: "can_delete")
                    permToggle("Phê duyệt / Chuyển bước", role: selectedRole, mod: mod.key, action: "can_approve")
                }
            }
        }
        .listStyle(.insetGrouped)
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
            statusMsg = "Đã tạo tài khoản thành công."
            await loadAll()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func updateUserRole(_ uid: Int, role: String) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/users/\(uid)/role",
                method: "PUT",
                body: ["role": role]
            )
            statusMsg = "Đã cập nhật vai trò."
            await loadAll()
        } catch {
            errorMsg = error.localizedDescription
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
            statusMsg = "Đã đặt lại mật khẩu thành công."
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteUser(_ uid: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/users/\(uid)", method: "DELETE")
            statusMsg = "Đã xóa tài khoản."
            await loadAll()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func saveMatrix() async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/permissions/matrix",
                method: "PUT",
                body: ["matrix": matrix]
            )
            statusMsg = "Đã lưu ma trận phân quyền thành công."
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
