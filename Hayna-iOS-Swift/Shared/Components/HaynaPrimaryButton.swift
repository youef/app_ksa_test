import SwiftUI

struct HaynaPrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var isDisabled = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(HaynaPalette.ivory)
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .background(LinearGradient(colors: [HaynaPalette.burgundy, HaynaPalette.deepBurgundy], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(isDisabled ? 0.55 : 1)
        }
        .disabled(isDisabled).buttonStyle(.plain)
    }
}
