import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("الرئيسية", systemImage: "house.fill") }
            CommunityView()
                .tabItem { Label("المجتمع", systemImage: "person.3.fill") }
            Text("السوق")
                .tabItem { Label("السوق", systemImage: "storefront") }
            Text("الخريطة")
                .tabItem { Label("الخريطة", systemImage: "map.fill") }
            Text("حسابي")
                .tabItem { Label("حسابي", systemImage: "person.crop.circle") }
        }
        .tint(HaynaPalette.burgundy)
    }
}
