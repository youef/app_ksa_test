import SwiftUI

struct CommunityView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = CommunityViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading && viewModel.questions.isEmpty {
                    ProgressView("جارٍ تحميل مجتمع الحي…").tint(HaynaPalette.burgundy)
                } else if let error = viewModel.errorMessage, viewModel.questions.isEmpty {
                    ContentUnavailableView("تعذر تحميل المجتمع", systemImage: "wifi.exclamationmark", description: Text(error))
                } else if viewModel.questions.isEmpty {
                    ContentUnavailableView("لا توجد مشاركات بعد", systemImage: "person.3", description: Text("كن أول من يشارك سؤالاً أو موضوعاً مع جيرانه."))
                } else {
                    List(viewModel.questions) { question in
                        VStack(alignment: .trailing, spacing: 9) {
                            HStack {
                                if question.isEmergency == true {
                                    Label("عاجل", systemImage: "exclamationmark.triangle.fill")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.red)
                                }
                                Spacer()
                                Text(question.category ?? "مجتمع الحي")
                                    .font(.caption)
                                    .foregroundStyle(HaynaPalette.dustyRose)
                            }
                            Text(question.title)
                                .font(.headline)
                                .foregroundStyle(HaynaPalette.deepBurgundy)
                            Text(question.body)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(4)
                                .multilineTextAlignment(.trailing)
                            HStack {
                                Text(question.district ?? question.city)
                                Spacer()
                                Text(question.createdAt, style: .relative)
                            }
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 7)
                        .listRowBackground(HaynaPalette.ivory)
                    }
                    .listStyle(.plain)
                    .refreshable { await reload() }
                }
            }
            .background(HaynaPalette.ivory)
            .navigationTitle("مجتمع الحي")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(HaynaPalette.ivory, for: .navigationBar)
        }
        .task { await reload() }
    }

    private func reload() async {
        guard let location = appState.verifiedLocation else { return }
        await viewModel.load(city: location.city, district: location.district)
    }
}
