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
                    ProgressView("Đang tạo phiếu hành chính...")
                } else if let err = errorMsg {
                    Text(err).foregroundColor(AppTheme.danger).padding()
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(alignment: .top) {
                                VStack(spacing: 2) {
                                    Text(form.str("header_left_top")).font(.caption2)
                                    Text(form.str("header_left_bottom")).font(.caption2.weight(.bold))
                                }
                                .frame(maxWidth: .infinity)
                                VStack(spacing: 2) {
                                    Text(form.str("header_right_top")).font(.caption2.weight(.bold))
                                    Text(form.str("header_right_bottom")).font(.caption2.weight(.semibold))
                                }
                                .frame(maxWidth: .infinity)
                            }
                            Text(form.str("date_text"))
                                .font(.caption.italic())
                                .frame(maxWidth: .infinity, alignment: .trailing)

                            Text(form.str("title"))
                                .font(.headline.weight(.bold))
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                            if !form.str("subtitle").isEmpty {
                                Text(form.str("subtitle"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity)
                            }

                            Divider()

                            if let fields = form["fields"]?.arrayValue {
                                ForEach(Array(fields.enumerated()), id: \.offset) { _, pair in
                                    if let arr = pair.arrayValue, arr.count >= 2 {
                                        HStack(alignment: .top) {
                                            Text(arr[0].stringValue + ":")
                                                .font(.subheadline)
                                                .foregroundColor(.secondary)
                                            Spacer()
                                            Text(arr[1].stringValue)
                                                .font(.subheadline.weight(.medium))
                                                .multilineTextAlignment(.trailing)
                                        }
                                    }
                                }
                            }

                            if let paras = form["body_paragraphs"]?.arrayValue {
                                Divider()
                                ForEach(Array(paras.enumerated()), id: \.offset) { _, p in
                                    Text(p.stringValue)
                                        .font(.subheadline)
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.white)
                        .foregroundColor(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding()
                    }
                    .background(AppTheme.background)
                }
            }
            .navigationTitle("Xem & In Phiếu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        printViaAirPrint()
                    } label: {
                        Label("In", systemImage: "printer.fill")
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

        var html = "<html><body style='font-family: Times New Roman, serif; padding: 24px;'>"
        html += "<h2 style='text-align:center'>\(form.str("title"))</h2>"
        html += "<p style='text-align:center'><i>\(form.str("subtitle"))</i></p><hr/>"
        if let fields = form["fields"]?.arrayValue {
            for pair in fields {
                if let arr = pair.arrayValue, arr.count >= 2 {
                    html += "<p><b>\(arr[0].stringValue):</b> \(arr[1].stringValue)</p>"
                }
            }
        }
        if let paras = form["body_paragraphs"]?.arrayValue {
            for p in paras {
                html += "<p>\(p.stringValue)</p>"
            }
        }
        html += "</body></html>"
        controller.printFormatter = UIMarkupTextPrintFormatter(markupText: html)
        controller.present(animated: true)
    }
}
