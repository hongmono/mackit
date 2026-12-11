import AppKit
import MacKitCore
import SwiftUI

struct HUDPage: View {
    let model: SettingsModel

    var body: some View {
        Card("미리 보기", footer: "위는 설정한 모양의 견본입니다. 실제 HUD 는 미리 보기 버튼으로 띄웁니다.") {
            HUDPreview(style: model.hud, text: model.hud.label(for: InputSourceID.korean))
                .padding(16)
            Line()
            Row("실제 HUD 로 보기") {
                Button("미리 보기") { model.previewHUD() }
            }
        }
        Card("색과 글자") {
            Row("배경색") { ColorPicker("", selection: color(\.backgroundColor)).labelsHidden() }
            Line()
            SliderRow(title: "배경 투명도", value: model.hudBinding(\.backgroundOpacity), range: 0...1, format: Self.percent)
            Line()
            Row("글자색") { ColorPicker("", selection: color(\.textColor)).labelsHidden() }
            Line()
            SliderRow(title: "글자 투명도", value: model.hudBinding(\.textOpacity), range: 0...1, format: Self.percent)
            Line()
            SliderRow(title: "글자 크기", value: model.hudBinding(\.fontSize), range: HUDStyle.sizeRange) { "\(Int($0)) pt" }
            Line()
            Row("글자 굵기") {
                Picker("", selection: model.hudBinding(\.fontWeight)) {
                    ForEach(HUDFontWeight.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .labelsHidden().fixedSize()
            }
        }
        Card("모양과 표시") {
            SliderRow(title: "모서리 둥글기", value: model.hudBinding(\.cornerRadius), range: HUDStyle.radiusRange) { "\(Int($0)) pt" }
            Line()
            SliderRow(title: "안쪽 여백", value: model.hudBinding(\.padding), range: HUDStyle.paddingRange) { "\(Int($0)) pt" }
            Line()
            SliderRow(title: "표시 시간", value: model.hudBinding(\.displaySeconds), range: HUDStyle.displayRange, format: Self.seconds)
            Line()
            SliderRow(title: "사라지는 시간", value: model.hudBinding(\.fadeSeconds), range: HUDStyle.fadeRange, format: Self.seconds)
            Line()
            Row("위치") {
                Picker("", selection: model.hudBinding(\.position)) {
                    ForEach(HUDPosition.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .labelsHidden().fixedSize()
            }
        }
        Card("입력기별 문구", footer: "비워 두면 입력기 id 를 그대로 보여 줍니다. 앞뒤 공백도 모양에 쓰입니다.") {
            ForEach(Array(labelSources.enumerated()), id: \.element.id) { index, source in
                if index > 0 { Line() }
                Row(source.name, hint: source.id) {
                    TextField("", text: Binding(get: { model.hud.labels[source.id] ?? "" },
                                                set: { model.setLabel($0, for: source.id) }),
                              prompt: Text(source.id))
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 180)
                }
            }
        }
        Card {
            Row("HUD 를 기본 모양으로", hint: "문구도 기본값으로 돌아갑니다") {
                Button("기본값으로") { model.setHUD(HUDStyle()) }
            }
        }
    }

    /// 켜 둔 입력기와, 문구는 있지만 지금 꺼져 있는 입력기.
    private var labelSources: [InputSourceInfo] {
        var list = model.sources
        for id in model.hud.labels.keys.sorted() where !list.contains(where: { $0.id == id }) {
            list.append(InputSourceInfo(id: id, name: id))
        }
        return list
    }

    private func color(_ keyPath: WritableKeyPath<HUDStyle, HUDColor>) -> Binding<Color> {
        Binding(get: { model.hud[keyPath: keyPath].color },
                set: { var next = model.hud; next[keyPath: keyPath] = HUDColor($0); model.setHUD(next) })
    }

    private static let percent: (Double) -> String = { "\(Int(($0 * 100).rounded()))%" }
    private static let seconds: (Double) -> String = { String(format: "%.1f초", $0) }
}

/// 화면 위치까지 흉내 낸 HUD 견본. 실제 HUD 와 같은 값으로 그린다.
private struct HUDPreview: View {
    let style: HUDStyle
    let text: String

    var body: some View {
        ZStack(alignment: alignment) {
            LinearGradient(colors: [Color(red: 0.36, green: 0.55, blue: 0.85), Color(red: 0.62, green: 0.45, blue: 0.80)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Text(text)
                .font(.system(size: style.fontSize, weight: style.fontWeight.swiftUIWeight))
                .foregroundStyle(style.textColor.color.opacity(style.textOpacity))
                .lineLimit(1)
                .minimumScaleFactor(0.2)
                .padding(style.padding)
                .background(style.backgroundColor.color.opacity(style.backgroundOpacity),
                            in: RoundedRectangle(cornerRadius: style.cornerRadius))
                .padding(10)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 190)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var alignment: Alignment {
        switch style.position {
        case .center: return .center
        case .top: return .top
        case .bottom: return .bottom
        }
    }
}
