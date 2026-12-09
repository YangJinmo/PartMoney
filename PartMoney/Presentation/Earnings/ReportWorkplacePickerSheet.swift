//
//  ReportWorkplacePickerSheet.swift
//  PartMoney
//
//  Entry sheet of the report export flow. A single workplace skips straight to
//  the preview; several let the user pick which one goes on the report.
//

import SwiftUI

struct ReportWorkplacePickerSheet: View {
    @ObservedObject var viewModel: ReportExportViewModel
    let container: AppDIContainer
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.workplaces.count == 1, let only = viewModel.workplaces.first {
                    ReportPreviewSheet(viewModel: viewModel, container: container, workplace: only)
                } else {
                    List(viewModel.workplaces, id: \.self) { name in
                        NavigationLink(name) {
                            ReportPreviewSheet(viewModel: viewModel, container: container, workplace: name)
                        }
                    }
                    .navigationTitle(ls("Choose a Workplace", "업장 선택"))
                    .navigationBarTitleDisplayMode(.inline)
                    .safeAreaInset(edge: .bottom) {
                        Text(ls("Only the chosen workplace appears on the report.",
                                "선택한 업장의 기록만 리포트에 담깁니다."))
                            .font(.footnote).foregroundColor(.secondary)
                            .padding()
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(ls("Close", "닫기")) { dismiss() }
                }
            }
        }
    }
}
