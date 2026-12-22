import SwiftUI
import UIKit

struct PrintFormView: View {
    let formType: String
    let recordId: Int
    @Environment(\.dismiss) var dismiss
    @State private var form: JSONRecord = [:]
    @State private var isLoading = true
    @State private var errorMsg: String?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Đang khởi tạo mẫu phiếu hành chính...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let err = errorMsg {
                    VStack {
                        ErrorBannerView(message: err)
                        Spacer()
                    }
                    .padding(16)
                } else {
                    ScrollView(showsIndicators: false) {
                        // Authentic Vietnamese A4 Paper Sheet Preview
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(alignment: .top, spacing: 12) {
                                VStack(spacing: 3) {
                                    Text(form.str("header_left_top"))
                                        .font(.system(size: 10, weight: .medium))
                                        .multilineTextAlignment(.center)
                                    Text(form.str("header_left_bottom"))
                                        .font(.system(size: 10, weight: .bold))
                                        .multilineTextAlignment(.center)
                                    Rectangle()
                                        .fill(Color.black.opacity(0.65))
                                        .frame(width: 56, height: 1)
                                        .padding(.top, 2)
                                }
                                .frame(maxWidth: .infinity)

                                VStack(spacing: 3) {
                                    Text(form.str("header_right_top"))
                                        .font(.system(size: 10, weight: .bold))
                                        .multilineTextAlignment(.center)
                                    Text(form.str("header_right_bottom"))
                                        .font(.system(size: 10, weight: .semibold))
                                        .multilineTextAlignment(.center)
                                    Rectangle()
                                        .fill(Color.black.opacity(0.65))
                                        .frame(width: 82, height: 1)
                                        .padding(.top, 2)
                                }
                                .frame(maxWidth: .infinity)
                            }

                            Text(form.str("date_text"))
                                .font(.system(size: 12).italic())
                                .frame(maxWidth: .infinity, alignment: .trailing)

                            VStack(spacing: 4) {
                                Text(form.str("title"))
                                    .font(.system(size: 16, weight: .bold))
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                if !form.str("subtitle").isEmpty {
                                    Text(form.str("subtitle"))
                                        .font(.system(size: 12).italic())
                                        .foregroundColor(Color.black.opacity(0.65))
                                        .multilineTextAlignment(.center)
                                        .frame(maxWidth: .infinity)
                                }
                            }
                            .padding(.vertical, 4)

                            Divider().background(Color.black.opacity(0.25))

                            if let fields = form["fields"]?.arrayValue {
                                VStack(spacing: 10) {
                                    ForEach(Array(fields.enumerated()), id: \.offset) { _, pair in
                                        if let arr = pair.arrayValue, arr.count >= 2 {
                                            HStack(alignment: .top, spacing: 10) {
                                                Text(arr[0].stringValue + ":")
                                                    .font(.system(size: 13))
                                                    .foregroundColor(Color.black.opacity(0.68))
                                                Spacer()
                                                Text(arr[1].stringValue)
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .multilineTextAlignment(.trailing)
                                            }
                                        }
                                    }
                                }
                            }

                            if let paras = form["body_paragraphs"]?.arrayValue, !paras.isEmpty {
                                Divider().background(Color.black.opacity(0.25))
                                VStack(alignment: .leading, spacing: 8) {
                                    ForEach(Array(paras.enumerated()), id: \.offset) { _, p in
                                        Text(p.stringValue)
                                            .font(.system(size: 13))
                                            .lineSpacing(4)
                                    }
                                }
                            }
                        }
                        .padding(22)
                        .background(Color.white)
                        .foregroundColor(.black)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.black.opacity(0.1), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .shadow(color: Color.black.opacity(0.1), radius: 14, x: 0, y: 6)
                        .padding(16)
                    }
                }
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Xem & In Phiếu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.medium()
                        printViaAirPrint()
                    } label: {
                        Label("In AirPrint", systemImage: "printer.fill")
                            .fontWeight(.semibold)
                    }
                    .disabled(form.isEmpty)
                }
            }
            .task {
                isLoading = true
                defer { isLoading = false }
                do {
                    let res = try await APIClient.shared.requestJSON("/api/forms/print/\(formType)/\(recordId)")
                    form = res.objectValue ?? [:]
                } catch {
                    errorMsg = error.localizedDescription
                }
            }
        }
    }

    private func printViaAirPrint() {
        let controller = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.outputType = .general
        info.jobName = form.str("title")
        controller.printInfo = info

        var html = """
        <html><head><meta charset="utf-8"><style>
        body { font-family: 'Times New Roman', serif; padding: 28px; color: #000; line-height: 1.5; }
        .hdr { width: 100%; border-collapse: collapse; margin-bottom: 14px; }
        .hdr td { width: 50%; text-align: center; vertical-align: top; font-size: 12px; }
        .date { text-align: right; font-style: italic; margin: 10px 0 18px; }
        h2 { text-align: center; margin: 6px 0; font-size: 18px; }
        .sub { text-align: center; font-style: italic; margin-bottom: 16px; }
        .row { margin: 6px 0; font-size: 14px; }
        </style></head><body>
        <table class="hdr"><tr>
          <td>\(form.str("header_left_top"))<br><b>\(form.str("header_left_bottom"))</b></td>
          <td><b>\(form.str("header_right_top"))</b><br><b>\(form.str("header_right_bottom"))</b></td>
        </tr></table>
        <div class="date">\(form.str("date_text"))</div>
        <h2>\(form.str("title"))</h2>
        <div class="sub">\(form.str("subtitle"))</div>
        <hr/>
        """
        if let fields = form["fields"]?.arrayValue {
            for pair in fields {
                if let arr = pair.arrayValue, arr.count >= 2 {
                    html += "<div class='row'><b>\(arr[0].stringValue):</b> \(arr[1].stringValue)</div>"
                }
            }
        }
        if let paras = form["body_paragraphs"]?.arrayValue {
            html += "<hr/>"
            for p in paras {
                html += "<p>\(p.stringValue)</p>"
            }
        }
        html += "</body></html>"
        controller.printFormatter = UIMarkupTextPrintFormatter(markupText: html)
        controller.present(animated: true)
    }
}
