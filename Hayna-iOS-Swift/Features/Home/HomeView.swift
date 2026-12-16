import SwiftUI

struct HomeView: View {
    private let shortcuts: [(String, String)] = [
        ("المجتمع", "person.3.fill"), ("السوق", "storefront.fill"),
        ("الخدمات", "building.2.fill"), ("الخريطة", "map.fill"),
        ("الطلبات", "hand.raised.fill"), ("الطقس", "cloud.sun.fill"),
        ("الطوارئ", "cross.case.fill"), ("القصص", "circle.dashed")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .trailing, spacing: 22) {
                    HStack {
                        VStack(alignment: .trailing, spacing: 5) {
                            Text("أهلاً بك في حيّنا").font(.title2.bold()).foregroundStyle(HaynaPalette.deepBurgundy)
                            Text("كل ما يهمّك في محيطك، في مكان واحد").font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "bell").font(.title3).foregroundStyle(HaynaPalette.burgundy)
                    }.padding(.top, 12)
                    RoundedRectangle(cornerRadius: 22)
                        .fill(LinearGradient(colors: [HaynaPalette.burgundy, HaynaPalette.deepBurgundy],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(height: 145)
                        .overlay(alignment: .bottomTrailing) {
                            VStack(alignment: .trailing, spacing: 8) {
                                Text("حيّك أقرب مما تتخيل").font(.title3.bold())
                                Text("اكتشف جيرانك وخدمات منطقتك").font(.subheadline)
                            }.foregroundStyle(HaynaPalette.ivory).padding(20)
                        }
                    Text("اكتشف حيّك").font(.headline).foregroundStyle(HaynaPalette.deepBurgundy)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(shortcuts, id: \.0) { item in
                            VStack(spacing: 10) {
                                Image(systemName: item.1).font(.title2).foregroundStyle(HaynaPalette.burgundy)
                                    .frame(width: 58, height: 58)
                                    .background(HaynaPalette.dustyRose.opacity(0.16), in: RoundedRectangle(cornerRadius: 18))
                                Text(item.0).font(.caption.weight(.medium)).foregroundStyle(HaynaPalette.charcoal)
                            }.frame(maxWidth: .infinity).padding(.vertical, 8)
                        }
                    }
                }.padding(18)
            }
            .background(HaynaPalette.ivory)
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
