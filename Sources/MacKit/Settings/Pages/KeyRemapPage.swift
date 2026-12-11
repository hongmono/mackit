import AppKit
import MacKitCore
import SwiftUI

struct KeyRemapPage: View {
    let model: SettingsModel

    var body: some View {
        let issues = KeyRemapRules.issues(in: model.rules)
        Card("규칙",
             footer: "누른 키가 다른 키로 바뀝니다. 키는 \"키 누르기\"로 고르거나 목록에서 고릅니다. F18 처럼 누를 수 없는 키는 목록에서만 고를 수 있습니다.") {
            if model.rules.isEmpty && !model.drafting {
                Text("규칙이 없습니다.").foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                Line()
            }
            ForEach(Array(model.rules.enumerated()), id: \.offset) { index, rule in
                RuleRow(model: model, left: .rule(index, .from), right: .rule(index, .to),
                        warning: rule.from == rule.to ? RuleIssue.sameKey(rule.from).message : nil) {
                    DeleteButton(help: "규칙 지우기") { model.deleteRule(at: index) }
                }
                Line()
            }
            if model.drafting {
                RuleRow(model: model, left: .draft(.from), right: .draft(.to), warning: draftWarning) {
                    HStack(spacing: 8) {
                        Button("취소") { model.cancelDraft() }
                        Button("추가") { model.commitDraft() }
                            .buttonStyle(.borderedProminent)
                            .disabled(model.draftRule == nil)
                    }
                }
            } else {
                AddRow(title: "추가") { model.startDraft() }
            }
        }
        if let notice = model.ruleNotice {
            Text(notice).font(.callout).foregroundStyle(.red).padding(.horizontal, 4)
        }
        if issues.contains(where: { !$0.isError }) {
            Text("원본과 대상이 같은 규칙은 아무 일도 하지 않습니다.").font(.caption).foregroundStyle(.orange).padding(.horizontal, 4)
        }
        Card {
            Row("기본 규칙으로 되돌리기", hint: "오른쪽 Command → F18 하나만 남깁니다") {
                Button("되돌리기") { model.resetRules() }
            }
        }
    }

    private var draftWarning: String? {
        guard let rule = model.draftRule else { return nil }
        return rule.from == rule.to ? RuleIssue.sameKey(rule.from).message : nil
    }
}

/// "From → To" 한 줄. 두 키는 눌러서 바꾸는 칩이다.
private struct RuleRow<Trailing: View>: View {
    let model: SettingsModel
    let left: ChipTarget
    let right: ChipTarget
    var warning: String?
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 10) {
            IconBox(symbol: "keyboard")
            KeyChip(model: model, target: left)
            Image(systemName: "arrow.right").foregroundStyle(.secondary)
            KeyChip(model: model, target: right)
            if let warning {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange).help(warning)
            }
            Spacer(minLength: 12)
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 48)
    }
}

private struct KeyChip: View {
    let model: SettingsModel
    let target: ChipTarget

    var body: some View {
        let key = model.key(at: target)
        Chip(text: key?.name ?? "키 선택", placeholder: key == nil) { model.openChooser(target) }
            .popover(isPresented: Binding(
                get: { model.chooser == target },
                set: { if !$0, model.chooser == target { model.closeChooser() } }
            ), arrowEdge: .bottom) {
                KeyChooser(model: model, target: target)
            }
    }
}

/// 키 하나를 고르는 팝오버. 눌러서 고르거나, 검색하는 전체 목록에서 고른다.
private struct KeyChooser: View {
    let model: SettingsModel
    let target: ChipTarget

    var body: some View {
        let results = KeyCatalog.search(model.chooserSearch)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                if model.recording {
                    Text("키를 누르세요… (Esc 취소)").foregroundStyle(.secondary)
                    Spacer()
                    Button("취소") { model.stopRecording() }
                } else {
                    Button { model.startRecording() } label: { Label("키 누르기", systemImage: "keyboard") }
                    Spacer()
                }
            }
            if let notice = model.recorderNotice {
                Text(notice).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
            if let error = model.ruleNotice {
                Text(error).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("키 검색", text: Bindable(model).chooserSearch).textFieldStyle(.plain)
            }
            .padding(.horizontal, 8)
            .frame(height: 28)
            .background(Palette.content, in: RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Palette.line))
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(KeyGroup.allCases, id: \.self) { group in
                        let keys = results.filter { $0.group == group }
                        if !keys.isEmpty {
                            Text(group.rawValue).font(.caption).foregroundStyle(.secondary)
                                .padding(.top, 8).padding(.bottom, 2).padding(.horizontal, 6)
                            ForEach(keys, id: \.key) { info in
                                Button { model.choose(info.key, for: target) } label: {
                                    HStack {
                                        Text(info.name)
                                        Spacer()
                                        if model.key(at: target) == info.key { Image(systemName: "checkmark") }
                                    }
                                    .padding(.horizontal, 6)
                                    .frame(height: 26)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .frame(height: 260)
        }
        .padding(14)
        .frame(width: 290)
    }
}
