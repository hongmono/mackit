import AppKit
import SwiftUI

/// 제목 하나, 흰 둥근 줄 묶음, 아래 설명으로 이루어진 카드.
struct Card<Content: View>: View {
    var title: String?
    var footer: String?
    var footerColor: Color = .secondary
    @ViewBuilder let content: () -> Content

    init(_ title: String? = nil, footer: String? = nil, footerColor: Color = .secondary,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.footer = footer
        self.footerColor = footerColor
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title).font(.system(size: 14, weight: .medium)).padding(.leading, 14)
            }
            VStack(spacing: 0) { content() }
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Palette.line))
            if let footer {
                Text(footer)
                    .font(.caption)
                    .foregroundStyle(footerColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
            }
        }
    }
}

/// 카드 안 줄 사이 구분선.
struct Line: View {
    var body: some View {
        Rectangle().fill(Palette.line).frame(height: 1).padding(.horizontal, 14)
    }
}

/// 아이콘 상자, 제목, 제목 아래 설명, 오른쪽 값이나 조작.
struct Row<Control: View>: View {
    let title: String
    var hint: String?
    var icon: String?
    @ViewBuilder let control: () -> Control

    init(_ title: String, hint: String? = nil, icon: String? = nil, @ViewBuilder control: @escaping () -> Control) {
        self.title = title
        self.hint = hint
        self.icon = icon
        self.control = control
    }

    var body: some View {
        HStack(spacing: 12) {
            if let icon { IconBox(symbol: icon) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14))
                if let hint {
                    Text(hint).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            control()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 48)
    }
}

struct IconBox: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 13))
            .foregroundStyle(.secondary)
            .frame(width: 28, height: 28)
            .background(Palette.content, in: RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Palette.line))
    }
}

struct Switch: View {
    @Binding var isOn: Bool

    var body: some View {
        Toggle("", isOn: $isOn).toggleStyle(.switch).labelsHidden().controlSize(.small)
    }
}

/// 슬라이더와 현재 값.
struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let format: (Double) -> String

    var body: some View {
        Row(title) {
            HStack(spacing: 10) {
                Slider(value: $value, in: range).frame(width: 190)
                Text(format(value)).font(.system(size: 13).monospacedDigit()).foregroundStyle(.secondary)
                    .frame(width: 58, alignment: .trailing)
            }
        }
    }
}

/// 한 줄 값 위에 놓는 둥근 버튼. 키 이름이나 앱 이름처럼 눌러서 바꾸는 값에 쓴다.
struct Chip: View {
    let text: String
    var placeholder = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(placeholder ? .secondary : .primary)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(Palette.content, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Palette.line))
        }
        .buttonStyle(.plain)
    }
}

struct DeleteButton: View {
    var help = "지우기"
    var action: () -> Void

    var body: some View {
        Button(action: action) { Image(systemName: "minus.circle.fill") }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
            .help(help)
    }
}

/// 한 줄 전체가 버튼인 "+ 추가" 줄.
struct AddRow: View {
    let title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill").foregroundStyle(Color.accentColor)
                Text(title).font(.system(size: 14))
                Spacer()
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// 1초마다 다시 그려 기능 상태나 권한처럼 저장소 밖에서 바뀌는 값을 따라간다.
struct Live<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in content() }
    }
}

enum AppInfo {
    static func url(_ bundleID: String) -> URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) }

    static func name(_ bundleID: String) -> String {
        guard let url = url(bundleID) else { return bundleID }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }

    static func icon(_ bundleID: String) -> NSImage? {
        url(bundleID).map { NSWorkspace.shared.icon(forFile: $0.path) }
    }
}

struct AppIconBox: View {
    let bundleID: String

    var body: some View {
        if let icon = AppInfo.icon(bundleID) {
            Image(nsImage: icon).resizable().frame(width: 28, height: 28)
        } else {
            IconBox(symbol: "app.dashed")
        }
    }
}
