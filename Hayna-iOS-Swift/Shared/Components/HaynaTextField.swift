import SwiftUI
import UIKit

struct HaynaTextField: View {
    let title: String
    @Binding var text: String
    var systemImage: String? = nil
    var keyboard: UIKeyboardType = .default
    var capitalization: TextInputAutocapitalization = .sentences
    var body: some View {
        HStack(spacing: 12) {
            if let systemImage { Image(systemName: systemImage).foregroundStyle(HaynaPalette.dustyRose).frame(width: 20) }
            TextField(title, text: $text).keyboardType(keyboard).textInputAutocapitalization(capitalization).autocorrectionDisabled(keyboard == .emailAddress)
        }
        .padding(.horizontal, 15).padding(.vertical, 15)
        .background(.white, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(HaynaPalette.dustyRose.opacity(0.25)))
    }
}
