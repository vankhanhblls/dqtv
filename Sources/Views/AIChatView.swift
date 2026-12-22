import SwiftUI
import UIKit

struct ChatMessage: Identifiable {
    let id = UUID()
    let isUser: Bool
    let text: String
    let timestamp = Date()
}

struct AIChatView: View {
    @EnvironmentObject var router: AppRouter
    @State private var messages: [ChatMessage] = [
        ChatMessage(
            isUser: false,
            text: "Xin chào đồng chí! Tôi là **Trợ lý AI Thôn Đội Trưởng**.\n\nBạn có thể hỏi số liệu tổng quan, tra cứu nhanh công dân, kiểm tra cảnh báo khẩn cấp hoặc yêu cầu lập lịch công tác, sổ trực ban."
        )
    ]
    @State private var inputText = ""
    @State private var isSending = false
    @State private var typingPhase = 0

    private let quickPrompts = [
        ("Tổng hợp số liệu toàn thôn hôm nay", "chart.bar.fill"),
        ("Kiểm tra các cảnh báo khẩn cấp", "bell.badge.fill"),
        ("Có bao nhiêu thanh niên 17 tuổi chưa ĐK NVQS?", "person.badge.clock.fill"),
        ("Tóm tắt tình hình phụ cấp chưa chi", "banknote.fill")
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 14) {
                        // AI Capability Banner
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(AppTheme.heroGradient)
                                    .frame(width: 38, height: 38)
                                Image(systemName: "sparkles")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(AppTheme.goldSoft)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Trợ lý AI Gemini • Kết nối dữ liệu thực")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(.primary)
                                Text("Phản hồi dựa trên hồ sơ DQTV & NVQS của thôn")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(AppTheme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        ForEach(messages) { msg in
                            messageBubble(msg)
                                .id(msg.id)
                        }

                        if isSending {
                            HStack(spacing: 8) {
                                Image(systemName: "sparkles")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.primary)
                                Text("Đang phân tích dữ liệu thôn...")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                ProgressView()
                                    .scaleEffect(0.75)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(AppTheme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(AppTheme.border, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id("typing_indicator")
                        }
                    }
                    .padding(16)
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last {
                        withAnimation(.easeOut(duration: 0.25)) {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
                .onChange(of: isSending) { sending in
                    if sending {
                        withAnimation { proxy.scrollTo("typing_indicator", anchor: .bottom) }
                    }
                }
            }

            // Quick Prompt Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickPrompts, id: \.0) { prompt, icon in
                        Button {
                            Haptics.light()
                            inputText = prompt
                            Task { await send() }
                        } label: {
                            Label(prompt, systemImage: icon)
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(AppTheme.surface)
                                .foregroundColor(AppTheme.primary)
                                .overlay(
                                    Capsule().strokeBorder(AppTheme.primary.opacity(0.25), lineWidth: 1)
                                )
                                .clipShape(Capsule())
                        }
                        .disabled(isSending)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
            .background(AppTheme.background)

            // Input Composer
            HStack(alignment: .bottom, spacing: 10) {
                TextField("Nhập yêu cầu cho Trợ lý AI...", text: $inputText, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(AppTheme.surfaceSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                Button {
                    Task { await send() }
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(canSend ? AppTheme.primary : Color.secondary.opacity(0.35))
                        .clipShape(Circle())
                }
                .disabled(!canSend)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(AppTheme.surface)
            .overlay(Divider(), alignment: .top)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Trợ lý AI Gemini")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.light()
                    messages = [messages.first!]
                    router.showToast("Đã làm mới cuộc trò chuyện.", style: .info)
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.subheadline)
                }
                .disabled(messages.count <= 1 || isSending)
            }
        }
    }

    private var canSend: Bool {
        !isSending && !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @ViewBuilder
    private func messageBubble(_ msg: ChatMessage) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            if msg.isUser {
                Spacer(minLength: 44)
            } else {
                Image(systemName: "sparkles")
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.goldSoft)
                    .frame(width: 28, height: 28)
                    .background(AppTheme.heroGradient)
                    .clipShape(Circle())
            }

            VStack(alignment: msg.isUser ? .trailing : .leading, spacing: 4) {
                Group {
                    if let attr = try? AttributedString(
                        markdown: msg.text,
                        options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
                    ) {
                        Text(attr)
                    } else {
                        Text(msg.text)
                    }
                }
                .font(.subheadline)
                .lineSpacing(3)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(msg.isUser ? AppTheme.primary : AppTheme.surface)
                .foregroundColor(msg.isUser ? .white : .primary)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(msg.isUser ? Color.clear : AppTheme.border, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .contextMenu {
                    Button {
                        UIPasteboard.general.string = msg.text
                        router.showToast("Đã sao chép nội dung.", style: .info)
                    } label: {
                        Label("Sao chép", systemImage: "doc.on.doc")
                    }
                }
            }

            if !msg.isUser {
                Spacer(minLength: 36)
            }
        }
    }

    private func send() async {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        Haptics.light()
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
            Haptics.success()
        } catch {
            messages.append(ChatMessage(isUser: false, text: "Lỗi kết nối AI: \(error.localizedDescription)"))
            Haptics.error()
        }
    }
}
