//
//  ReportPreviewSheet.swift
//  PartMoney
//
//  Shows the generated PDF. Previewing is free; sharing/saving needs the
//  purchase, otherwise the paywall is shown.
//

import PDFKit
import SwiftUI

struct ReportPreviewSheet: View {
    @ObservedObject var viewModel: ReportExportViewModel
    let container: AppDIContainer
    let workplace: String

    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @State private var pdfURL: URL?
    @State private var failed = false
    @State private var showPaywall = false

    var body: some View {
        VStack(spacing: 0) {
            if let pdfURL {
                PDFPreview(url: pdfURL)
            } else if failed {
                Text(ls("Couldn't create the report.", "리포트를 만들지 못했어요."))
                    .foregroundColor(.secondary)
                    .frame(maxHeight: .infinity)
            } else {
                ProgressView().frame(maxHeight: .infinity)
            }

            if let pdfURL {
                Group {
                    if viewModel.isUnlocked {
                        ShareLink(item: pdfURL) { actionLabel(ls("Share or Save PDF", "PDF 공유·저장"), "square.and.arrow.up") }
                    } else {
                        Button { showPaywall = true } label: {
                            actionLabel(ls("Unlock to Share or Save", "잠금 해제하고 공유·저장"), "lock.fill")
                        }
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle(workplace)
        .navigationBarTitleDisplayMode(.inline)
        .task { generate() }
        .sheet(isPresented: $showPaywall, onDismiss: { viewModel.refreshStatus() }) {
            PaywallView(reason: .report, viewModel: container.makePaywallViewModel())
        }
    }

    private func generate() {
        guard pdfURL == nil else { return }
        do {
            pdfURL = try EarningsReportPDFRenderer.writePDF(for: viewModel.report(for: workplace),
                                                            language: appLanguage)
        } catch {
            failed = true
        }
    }

    private func actionLabel(_ title: String, _ icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.accentColor)
            .cornerRadius(12)
    }
}

private struct PDFPreview: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = PDFDocument(url: url)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {}
}
