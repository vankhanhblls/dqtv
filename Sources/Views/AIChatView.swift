import SwiftUI

struct ChatMessage: Identifiable {
    let id = UUID()
    let isUser: Bool
    let text: String
}

struct AIChatView: View {
    @State private var messages: [ChatMessage] = [
        ChatMessage(isUser: false, text: "Xin chào! Tôi là Trợ lý AI Thôn Đội Trưởng. Bạn có thể hỏi số liệu tổng quan, tra cứu hồ sơ công dân, kiểm tra cảnh báo hoặc yêu cầu tạo nhanh lịch công tác, sổ trực ban...")
    ]
    @State private var inputText = ""
    @State private var isSending = false

    private let quickPrompts = [
        "Tổng hợp số liệu toàn thôn hôm nay",
        "Kiểm tra các cảnh báo khẩn cấp",
        "Có bao nhiêu thanh niên 17 tuổi chưa ĐK NVQS?"
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(messages) { msg in
                            HStack {
                                if msg.isUser { Spacer(minLength: 40) }
                                Text(msg.text)
                                    .font(.subheadline)
                                    .padding(12)
                                    .background(msg.isUser ? AppTheme.primary : AppTheme.surface)
                                    .foregroundColor(msg.isUser ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                if !msg.isUser { Spacer(minLength: 40) }
                            }
                            .id(msg.id)
                        }
                        if isSending {
                            HStack {
                                ProgressView()
                                    .padding(12)
                                    .background(AppTheme.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                Spacer()
                            }
                        }
                    }
                    .padding(16)
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickPrompts, id: \.self) { prompt in
                        Button {
                            inputText = prompt
                            Task { await send() }
                        } label: {
                            Text(prompt)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(AppTheme.primary.opacity(0.1))
                                .foregroundColor(AppTheme.primary)
                                .clipShape(Capsule())
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }

            HStack(spacing: 10) {
                TextField("Nhập yêu cầu cho Trợ lý AI...", text: $inputText)
                    .padding(12)
                    .background(AppTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                Button {
                    Task { await send() }
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(AppTheme.primary)
                        .clipShape(Circle())
                }
                .disabled(isSending || inputText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(12)
            .background(Color(.systemBackground))
        }
        .background(AppTheme.background)
        .navigationTitle("Trợ lý AI Gemini")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func send() async {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        inputText = ""
        messages.append(ChatMessage(isUser: true, text: text))
        isSending = true
        defer { isSending = false }

        let history: [[String: String]] = messages.dropLast().suffix(8).map {
            ["role": $0.isUser ? "user" : "model", "text": $0.text]
        }

        do {
            let res = try await APIClient.shared.requestJSON(
                "/api/ai/chat",
                method: "POST",
                body: ["message": text, "history": history]
            )
            let reply = res.objectValue?.str("reply") ?? "Đã xử lý xong."
            messages.append(ChatMessage(isUser: false, text: reply))
        } catch {
            messages.append(ChatMessage(isUser: false, text: "Lỗi: \(error.localizedDescription)"))
        }
    }
}
