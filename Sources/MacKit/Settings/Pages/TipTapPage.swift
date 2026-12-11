import AppKit
import MacKitCore
import SwiftUI

struct TipTapPage: View {
    let model: SettingsModel

    var body: some View {
        Card("감도", footer: "가장자리 거르기는 터치패드 가장자리에서 시작한 탭을 손바닥으로 보고 무시합니다.") {
            Row("프리셋", hint: "원본은 Hammerspoon 의 값과 같습니다") {
                Picker("", selection: Binding(get: { model.preset }, set: { model.setPreset($0) })) {
                    ForEach(TipTapPreset.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .labelsHidden().fixedSize()
            }
            Line()
            Row("가장자리 손바닥 거르기") {
                Switch(isOn: Binding(get: { model.edgeFilter }, set: { model.setEdgeFilter($0) }))
            }
        }
        Card("TipTap 을 끌 앱", footer: "이 앱이 앞에 있을 때는 탭 전환을 하지 않습니다.") {
            ForEach(model.disabledApps, id: \.self) { bundleID in
                HStack(spacing: 12) {
                    AppIconBox(bundleID: bundleID)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(AppInfo.name(bundleID)).font(.system(size: 14))
                        Text(bundleID).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 12)
                    DeleteButton(help: "목록에서 지우기") { model.setTipTapDisabled(false, for: bundleID) }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(minHeight: 48)
                Line()
            }
            AppAddMenu(model: model, title: "추가", excluding: model.disabledApps) { model.setTipTapDisabled(true, for: $0) }
        }
        Live {
            VStack(alignment: .leading, spacing: 22) {
                Card("터치 기록", footer: "다음 인식이 이상할 때 터치 기록을 남겨 재생해 볼 수 있습니다. TipTap 이 켜져 있어야 기록됩니다.") {
                    Row("기록", hint: model.tipTap?.recordingFileName ?? "기록하지 않는 중") {
                        if model.tipTap?.isRecording == true {
                            Button("중지") { model.tipTap?.stopRecording(); model.revision += 1 }
                        } else {
                            Button("시작") { model.tipTap?.startRecording(); model.revision += 1 }
                                .disabled(model.tipTap == nil || !model.registry.isRunning(model.tipTap!))
                        }
                    }
                    Line()
                    Row("기록 폴더") {
                        Button("폴더 열기") {
                            try? FileManager.default.createDirectory(at: LogLocation.traces, withIntermediateDirectories: true)
                            NSWorkspace.shared.open(LogLocation.traces)
                        }
                    }
                }
                Card("최근 인식") {
                    let recent = model.recentRecognitions
                    if recent.isEmpty {
                        Text("아직 없습니다.").foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                    }
                    ForEach(Array(recent.enumerated()), id: \.offset) { index, item in
                        if index > 0 { Line() }
                        Row(item.direction == .left ? "← 왼쪽" : "오른쪽 →", hint: item.appName) {
                            Text(item.date.formatted(date: .omitted, time: .standard)).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }
}
