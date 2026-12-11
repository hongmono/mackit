import AppKit
import MacKitCore
import SwiftUI

/// 왼쪽 사이드바(검색, 색 아이콘, 그룹 제목)와 오른쪽 페이지로 이루어진 시스템 설정 모양의 설정 화면.
struct SettingsView: View {
    let model: SettingsModel

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            VStack(spacing: 0) {
                Text(model.page.title)
                    .font(.system(size: 14, weight: .medium))
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) { content }
                        .padding(.horizontal, 28)
                        .padding(.top, 6)
                        .padding(.bottom, 28)
                }
            }
            .background(Palette.content)
        }
        .frame(minWidth: 760, minHeight: 500)
        .ignoresSafeArea()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("검색", text: Bindable(model).search).textFieldStyle(.plain)
            }
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(Palette.card, in: Capsule())
            .overlay(Capsule().strokeBorder(Palette.line))
            .padding(.horizontal, 12)
            .padding(.top, 52)
            .padding(.bottom, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(SettingsPage.groups, id: \.1) { title, pages in
                        let pages = shown(pages)
                        if !pages.isEmpty {
                            if let title {
                                Text(title)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                                    .padding(.leading, 10)
                                    .padding(.top, 14)
                                    .padding(.bottom, 4)
                            }
                            ForEach(pages) { sidebarRow($0) }
                        }
                    }
                }
                .padding(.horizontal, 12)
            }
        }
        .frame(width: 232)
        .background(Palette.sidebar)
    }

    private func shown(_ pages: [SettingsPage]) -> [SettingsPage] {
        let query = model.search.trimmingCharacters(in: .whitespaces)
        return query.isEmpty ? pages : pages.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    private func sidebarRow(_ item: SettingsPage) -> some View {
        Button { model.go(to: item) } label: {
            HStack(spacing: 9) {
                Image(systemName: item.symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(item.color.gradient, in: RoundedRectangle(cornerRadius: 7))
                Text(item.title).font(.system(size: 14))
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 7)
            .frame(height: 34)
            .background(item == model.page ? Palette.selected : .clear, in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var content: some View {
        switch model.page {
        case .general: GeneralPage(model: model)
        case .keyRemap: KeyRemapPage(model: model)
        case .hud: HUDPage(model: model)
        case .appInput: AppInputPage(model: model)
        case .tipTap: TipTapPage(model: model)
        case .permissions: PermissionsPage(model: model)
        }
    }
}
