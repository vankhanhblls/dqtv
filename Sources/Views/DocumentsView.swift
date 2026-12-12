import SwiftUI
import UniformTypeIdentifiers

struct DocumentsView: View {
    @State private var docs: [JSONRecord] = []
    @State private var searchText = ""
    @State private var isLoading = false
    @State private var showImporter = false
    @State private var errorMsg: String?
    @State private var shareURL: URL?

    var body: some View {
        List {
            if let err = errorMsg {
                Text(err).font(.footnote).foregroundColor(AppTheme.danger)
            }
            if docs.isEmpty && !isLoading {
                Text("Chưa có tài liệu nào")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 32)
            } else {
                ForEach(Array(docs.enumerated()), id: \.offset) { _, doc in
                    let docId = doc.int("id")
                    HStack {
                        Image(systemName: "doc.fill")
                            .foregroundColor(AppTheme.primary)
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(doc.str("ten_hien_thi"))
                                .font(.subheadline.weight(.semibold))
                            Text("\(doc.str("loai_tai_lieu")) • \(doc.str("ngay_tai_len"))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button {
                            Task { await downloadDoc(docId, name: doc.str("ten_hien_thi")) }
                        } label: {
                            Image(systemName: "arrow.down.circle.fill")
                                .font(.title3)
                                .foregroundColor(AppTheme.info)
                        }
                        .buttonStyle(.plain)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            Task { await deleteDoc(docId) }
                        } label: {
                            Label("Xóa", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Kho tài liệu")
        .searchable(text: $searchText, prompt: "Tìm tên tài liệu...")
        .onSubmit(of: .search) { Task { await loadDocs() } }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showImporter = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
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
        do {
            let data = try Data(contentsOf: url)
            _ = try await APIClient.shared.uploadMultipart(
                "/api/documents",
                fileData: data,
                fileName: url.lastPathComponent,
                mimeType: "application/octet-stream",
                fields: ["ten_hien_thi": url.lastPathComponent, "loai_tai_lieu": "Tài liệu chung"]
            )
            await loadDocs()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func downloadDoc(_ id: Int, name: String) async {
        do {
            let safeName = name.isEmpty ? "tailieu_\(id)" : name
            let localURL = try await APIClient.shared.downloadFile("/api/documents/\(id)/download", suggestedName: safeName)
            shareURL = localURL
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteDoc(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/documents/\(id)", method: "DELETE")
            await loadDocs()
        } catch {
            errorMsg = error.localizedDescription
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
