import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = HomeViewModel()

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
                    header
                    welcomeBanner
                    announcementsSection
                    shortcutsSection
                    feedSection
                    neighborhoodNote
                }
                .padding(18)
            }
            .background(HaynaPalette.ivory)
            .toolbar(.hidden, for: .navigationBar)
            .refreshable { await viewModel.load(location: appState.verifiedLocation) }
        }
        .task { await viewModel.load(location: appState.verifiedLocation) }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .trailing, spacing: 5) {
                Text("أهلاً بك في حيّنا")
                    .font(.title2.bold())
                    .foregroundStyle(HaynaPalette.deepBurgundy)
                if let location = appState.verifiedLocation {
                    Label("\(location.city) • \(location.district)", systemImage: "location.fill")
                        .font(.caption)
                        .foregroundStyle(HaynaPalette.dustyRose)
                } else {
                    Text("كل ما يهمّك في محيطك، في مكان واحد")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Image(systemName: "bell.badge")
                .font(.title3)
                .foregroundStyle(HaynaPalette.burgundy)
                .padding(12)
                .background(.white, in: Circle())
        }
        .padding(.top, 12)
    }

    private var welcomeBanner: some View {
        RoundedRectangle(cornerRadius: 22)
            .fill(LinearGradient(colors: [HaynaPalette.burgundy, HaynaPalette.deepBurgundy],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(height: 145)
            .overlay(alignment: .bottomTrailing) {
                VStack(alignment: .trailing, spacing: 8) {
                    Text("حيّك أقرب مما تتخيل")
                        .font(.title3.bold())
                    Text("اكتشف جيرانك وخدمات منطقتك")
                        .font(.subheadline)
                }
                .foregroundStyle(HaynaPalette.ivory)
                .padding(20)
            }
    }

    private var announcementsSection: some View {
        VStack(alignment: .trailing, spacing: 12) {
            HStack {
                Text("إعلانات حيّنا")
                    .font(.headline)
                    .foregroundStyle(HaynaPalette.deepBurgundy)
                Spacer()
                if viewModel.isLoading { ProgressView().tint(HaynaPalette.burgundy) }
            }
            if let error = viewModel.errorMessage, viewModel.announcements.isEmpty {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            } else if viewModel.announcements.isEmpty && !viewModel.isLoading {
                Text("لا توجد إعلانات جديدة حالياً.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
            } else {
                ForEach(viewModel.announcements) { announcement in
                    VStack(alignment: .trailing, spacing: 7) {
                        Text(announcement.title ?? "إعلان من حيّنا")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(HaynaPalette.deepBurgundy)
                        if let message = announcement.message, !message.isEmpty {
                            Text(message)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    private var shortcutsSection: some View {
        VStack(alignment: .trailing, spacing: 14) {
            Text("اكتشف حيّك")
                .font(.headline)
                .foregroundStyle(HaynaPalette.deepBurgundy)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach(shortcuts, id: \.0) { item in
                    VStack(spacing: 10) {
                        Image(systemName: item.1)
                            .font(.title2)
                            .foregroundStyle(HaynaPalette.burgundy)
                            .frame(width: 58, height: 58)
                            .background(HaynaPalette.dustyRose.opacity(0.16), in: RoundedRectangle(cornerRadius: 18))
                        Text(item.0)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(HaynaPalette.charcoal)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            }
        }
    }

    private var feedSection: some View {
        VStack(alignment: .trailing, spacing: 12) {
            HStack {
                Text("موجز الحي")
                    .font(.headline)
                    .foregroundStyle(HaynaPalette.deepBurgundy)
                Spacer()
                Text("\(viewModel.feedItems.count) منشور")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if viewModel.feedItems.isEmpty && !viewModel.isLoading {
                Text("لا توجد أسئلة أو طلبات في حيّك حالياً. كن أول من يشارك.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(16)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
            } else {
                ForEach(viewModel.feedItems) { item in
                    VStack(alignment: .trailing, spacing: 9) {
                        HStack {
                            if item.isUrgent {
                                Text("عاجل")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(HaynaPalette.burgundy, in: Capsule())
                            }
                            Spacer()
                            Text(item.kind == .question ? "سؤال من الحي" : "طلب مساعدة")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(HaynaPalette.dustyRose)
                        }
                        Text(item.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(HaynaPalette.deepBurgundy)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        Text(item.detail)
                            .font(.caption)
                            .foregroundStyle(HaynaPalette.charcoal.opacity(0.8))
                            .lineLimit(3)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        HStack(spacing: 8) {
                            Text(item.district ?? item.city)
                            if let category = item.category, !category.isEmpty {
                                Text("•")
                                Text(category)
                            }
                            Spacer()
                            Text(item.createdAt, style: .relative)
                        }
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    }
                    .padding(15)
                    .background(.white, in: RoundedRectangle(cornerRadius: 17))
                    .overlay(alignment: .trailing) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(item.isUrgent ? HaynaPalette.burgundy : HaynaPalette.champagne)
                            .frame(width: 3)
                            .padding(.vertical, 12)
                    }
                }
            }
        }
    }

    private var neighborhoodNote: some View {
        HStack(spacing: 10) {
            Image(systemName: "heart.text.square.fill")
                .font(.title2)
                .foregroundStyle(HaynaPalette.burgundy)
            Text("حيّنا يجمع أهل الحي في مساحة واحدة للتواصل والتعاون.")
                .font(.caption)
                .foregroundStyle(HaynaPalette.charcoal)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(14)
        .background(HaynaPalette.champagne.opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
    }
}
