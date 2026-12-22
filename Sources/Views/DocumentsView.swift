import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct DocumentsView: View {
    @EnvironmentObject var router: AppRouter

    @State private var docs: [JSONRecord] = []
    @State private var searchText = ""
    @State private var isLoading = true
    @State private var isUploading = false
    @State private var downloadingId: Int?
    @State private var showImporter = false
    @State private var deleteDocId: Int?
    @State private var errorMsg: String?
    @State private var shareURL: URL?

    var body: some View {
        List {
            if let err = errorMsg {
                ErrorBannerView(message: err) { Task { await loadDocs() } }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

            if isUploading {
                HStack(spacing: 12) {
                    ProgressView()
                    Text("Đang tải tài liệu lên máy chủ...")
                        .font(.subheadline.weight(.medium))
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.primary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            if isLoading && docs.isEmpty {
                ForEach(0..<4, id: \.self) { _ in
                    ShimmerBox(height: 76, cornerRadius: 15)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            } else if docs.isEmpty {
                EmptyStateView(
                    icon: "folder.badge.plus",
                    title: "Kho tài liệu trống",
                    message: "Tải lên PDF, ảnh chụp công văn hoặc bảng biểu để lưu trữ số hóa cho Thôn đội.",
                    actionTitle: "Tải tài liệu lên"
                ) {
                    showImporter = true
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            } else {
                ForEach(Array(docs.enumerated()), id: \.offset) { _, doc in
                    let docId = doc.int("id")
                    let name = doc.str("ten_hien_thi")
                    let meta = fileStyle(for: name)

                    HStack(spacing: 12) {
                        Image(systemName: meta.icon)
                            .font(.title3.weight(.semibold))
                            .foregroundColor(meta.color)
                            .frame(width: 44, height: 44)
                            .background(meta.color.opacity(0.13))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        VStack(alignment: .leading, spacing: 3) {
                            Text(name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.primary)
                                .lineLimit(2)
                            HStack(spacing: 6) {
                                StatusBadge(text: doc.str("loai_tai_lieu").isEmpty ? "Tài liệu" : doc.str("loai_tai_lieu"), color: meta.color)
                                if !doc.str("ngay_tai_len").isEmpty {
                                    Text(doc.str("ngay_tai_len"))
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }

                        Spacer()

                        Button {
                            Task { await downloadDoc(docId, name: name) }
                        } label: {
                            if downloadingId == docId {
                                ProgressView()
                                    .frame(width: 34, height: 34)
                            } else {
                                Image(systemName: "arrow.down.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(AppTheme.info)
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(downloadingId != nil)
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
                        Button(role: .destructive) {
                            deleteDocId = docId
                        } label: {
                            Label("Xóa", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Kho tài liệu")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Tìm tên tài liệu...")
        .onSubmit(of: .search) { Task { await loadDocs() } }
        .onChange(of: searchText) { val in
            if val.isEmpty { Task { await loadDocs() } }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.light()
                    showImporter = true
                } label: {
                    Image(systemName: "square.and.arrow.up.circle.fill")
                        .font(.title3)
                }
            }
        }
        .refreshable { await loadDocs() }
        .task { await loadDocs() }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.pdf, .image, .data]) { result in
            if case .success(let url) = result {
                Task { await uploadFile(url) }
            }
        }
        .sheet(item: Binding(
            get: { shareURL.map { IdentifiableURL(url: $0) } },
            set: { shareURL = $0?.url }
        )) { item in
            ShareSheet(items: [item.url])
        }
        .alert(
            "Xóa tài liệu này?",
            isPresented: Binding(
                get: { deleteDocId != nil },
                set: { if !$0 { deleteDocId = nil } }
            )
        ) {
            Button("Hủy", role: .cancel) { deleteDocId = nil }
            Button("Xóa", role: .destructive) {
                if let id = deleteDocId {
                    deleteDocId = nil
                    Task { await deleteDoc(id) }
                }
            }
        } message: {
            Text("Tài liệu sẽ bị xóa khỏi kho lưu trữ máy chủ.")
        }
    }

    private func fileStyle(for name: String) -> (icon: String, color: Color) {
        let low = name.lowercased()
        if low.hasSuffix(".pdf") { return ("doc.richtext.fill", AppTheme.danger) }
        if low.hasSuffix(".xlsx") || low.hasSuffix(".xls") || low.hasSuffix(".csv") { return ("tablecells.fill", AppTheme.success) }
        if low.hasSuffix(".doc") || low.hasSuffix(".docx") { return ("doc.text.fill", AppTheme.info) }
        if low.hasSuffix(".png") || low.hasSuffix(".jpg") || low.hasSuffix(".jpeg") { return ("photo.fill", AppTheme.indigo) }
        return ("doc.fill", AppTheme.primary)
    }

    private func loadDocs() async {
        isLoading = true
        defer { isLoading = false }
        var q: [URLQueryItem] = []
        if !searchText.isEmpty { q.append(URLQueryItem(name: "q", value: searchText)) }
        do {
            let res = try await APIClient.shared.requestJSON("/api/documents", queryItems: q)
            docs = res.arrayValue?.compactMap { $0.objectValue } ?? []
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func uploadFile(_ url: URL) async {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        isUploading = true
        defer { isUploading = false }
        do {
            let data = try Data(contentsOf: url)
            _ = try await APIClient.shared.uploadMultipart(
                "/api/documents",
                fileData: data,
                fileName: url.lastPathComponent,
                mimeType: "application/octet-stream",
                fields: ["ten_hien_thi": url.lastPathComponent, "loai_tai_lieu": "Tài liệu chung"]
            )
            router.showToast("Đã tải lên \"\(url.lastPathComponent)\".", style: .success)
            await loadDocs()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func downloadDoc(_ id: Int, name: String) async {
        downloadingId = id
        defer { downloadingId = nil }
        do {
            let safeName = name.isEmpty ? "tailieu_\(id)" : name
            let localURL = try await APIClient.shared.downloadFile("/api/documents/\(id)/download", suggestedName: safeName)
            shareURL = localURL
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func deleteDoc(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/documents/\(id)", method: "DELETE")
            router.showToast("Đã xóa tài liệu.", style: .info)
            await loadDocs()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}

struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
