import SwiftUI

struct WelcomeView: View {
    var onContinue: () -> Void = {}

    var body: some View {
        ZStack {
            HaynaPalette.ivory
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(HaynaPalette.burgundy.opacity(0.08))
                        .frame(width: 230, height: 230)

                    Circle()
                        .stroke(HaynaPalette.champagne.opacity(0.65), lineWidth: 1)
                        .frame(width: 190, height: 190)

                    Image(systemName: "house.and.flag.fill")
                        .font(.system(size: 66, weight: .regular))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [HaynaPalette.burgundy, HaynaPalette.deepBurgundy],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .padding(.bottom, 38)

                Text("حيّنا")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .foregroundStyle(HaynaPalette.deepBurgundy)

                Text("قريبون من بعض، أينما كنّا")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(HaynaPalette.charcoal.opacity(0.72))
                    .padding(.top, 10)

                Text("مساحتك للتواصل مع جيرانك، واكتشاف ما حولك، ومشاركة تفاصيل الحي.")
                    .font(.system(size: 15))
                    .multilineTextAlignment(.center)
                    .lineSpacing(7)
                    .foregroundStyle(HaynaPalette.charcoal.opacity(0.68))
                    .padding(.horizontal, 34)
                    .padding(.top, 18)

                Spacer()

                Button(action: onContinue) {
                    HStack(spacing: 10) {
                        Text("ابدأ الآن")
                        Image(systemName: "arrow.left")
                    }
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(HaynaPalette.ivory)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        LinearGradient(
                            colors: [HaynaPalette.burgundy, HaynaPalette.deepBurgundy],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                    )
                }
                .padding(.horizontal, 26)
                .padding(.bottom, 18)

                Text("مجتمعك يبدأ من هنا")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(HaynaPalette.dustyRose)
                    .padding(.bottom, 18)
            }
            .padding(.top, 28)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    WelcomeView()
}
