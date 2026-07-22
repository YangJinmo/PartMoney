//
//  HMPickerSheet.swift
//  PartMoney
//
//  Shared hour/minute wheel picker, used by Calendar, Presets, and Settings.
//

import SwiftUI

struct HMPicker: View {
    @Binding var h: Int
    @Binding var m: Int
    var maxHours: Int = 11

    private let minuteSteps = Array(stride(from: 0, through: 30, by: 30))

    var body: some View {
        HStack(spacing: 0) {
            Picker("", selection: $h) {
                ForEach(0 ... max(0, maxHours), id: \.self) { hour in
                    Text("\(hour)").tag(hour)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)

            Text(":")
                .font(.title2).fontWeight(.semibold)

            Picker("", selection: Binding(
                get: { (m / 30) * 30 },
                set: { m = $0 }
            )) {
                ForEach(minuteSteps, id: \.self) { min in
                    Text(String(format: "%02d", min)).tag(min)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)
        }
        .onChange(of: h) { newH in
            if newH == maxHours { m = 0 }
        }
    }
}

struct HMPickerSheet: View {
    let title: String
    @Binding var h: Int
    @Binding var m: Int
    var maxHours: Int = 11
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack {
                HMPicker(h: $h, m: $m, maxHours: maxHours)
                    .frame(height: 200)
                    .padding()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.body).fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 28, height: 28)
                            .clipShape(Circle())
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "checkmark")
                            .font(.body).fontWeight(.semibold)
                    }
                }
            }
        }
        .presentationDetents([.medium])
        .interactiveDismissDisabled(true)
    }
}
