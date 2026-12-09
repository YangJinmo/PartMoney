//
//  AppIconService.swift
//  PartMoney
//

protocol AppIconService {
    var isSupported: Bool { get }
    /// Name of the active alternate icon, or nil when the primary icon is showing.
    var currentIconName: String? { get }
    /// Pass nil to go back to the primary icon.
    func setIcon(named name: String?) async throws
}
