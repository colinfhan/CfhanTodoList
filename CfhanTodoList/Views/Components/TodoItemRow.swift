//
//  TodoItemRow.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/6.
//


import SwiftUI

struct TodoItemRow: View {
    let title: String
    let isDone: Bool
    let onToggle: () -> Void
    let onTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isDone ? .green : .secondary)
                    .imageScale(.large)
            }
            .buttonStyle(.plain)

            Text(title)
                .strikethrough(isDone)
                .foregroundStyle(isDone ? .secondary : .primary)

            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}
