//
//  ThisWeekItemRow.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/6.
//


import SwiftUI

struct ThisWeekItemRow: View {
    let title: String
    let isDone: Bool
    let onToggleDone: () -> Void
    let onOpenDetail: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggleDone) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isDone ? .green : .secondary)
                    .imageScale(.large)
            }
            .buttonStyle(.plain)

            // 用一个“看起来像 NavigationLink 的行”，点击打开详情
            Button(action: onOpenDetail) {
                HStack {
                    Text(title)
                        .strikethrough(isDone)
                        .foregroundStyle(isDone ? .secondary : .primary)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
            }
            .buttonStyle(.plain)
        }
        .contentShape(Rectangle())
    }
}
