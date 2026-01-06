//
//  TodoItemDetailView.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/6.
//


import SwiftUI

struct TodoItemDetailView: View {
    @EnvironmentObject var store: TodoStore
    let itemId: UUID

    @State private var title: String = ""
    @State private var notes: String = ""

    @State private var loadedItem: TodoItem?

    private var isReadOnly: Bool {
        loadedItem?.isDone ?? true
    }

    var body: some View {
        Form {
            Section("标题") {
                TextField("请输入标题", text: $title)
                    .disabled(isReadOnly)
            }

            Section("内容") {
                TextEditor(text: $notes)
                    .frame(minHeight: 160)
                    .disabled(isReadOnly)
            }

            if isReadOnly {
                Section {
                    Text("该事项已完成，仅可查看。")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("事项详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isReadOnly {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        guard let item = loadedItem else { return }
                        store.update(item: item, newTitle: title, newNotes: notes)

                        // 保存后刷新 loadedItem（否则 isDone 状态变化时可能不同步）
                        loadedItem = store.items.first(where: { $0.id == itemId })
                    }
                }
            }
        }
        .onAppear {
            load()
        }
    }

    private func load() {
        guard let item = store.items.first(where: { $0.id == itemId }) else { return }
        loadedItem = item
        title = item.title
        notes = item.notes
    }
}
