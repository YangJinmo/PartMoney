//
//  WorkDetailViewModel.swift
//  PartMoney
//

import Combine
import Foundation

@MainActor
final class WorkDetailViewModel: ObservableObject {
    @Published var currentWork: Work
    @Published var showEdit: Bool = false

    init(work: Work) {
        currentWork = work
    }

    func applyUpdate(_ updated: Work) {
        currentWork = updated
    }
}
