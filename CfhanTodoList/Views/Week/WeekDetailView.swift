//
//  WeekDetailView.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/6.
//


import SwiftUI

struct WeekDetailView: View {
    @EnvironmentObject var store: TodoStore
    let week: TodoWeek

    // Add Item
    @State private var showAddItemSheet = false
    @State private var newItemTitle: String = ""
    @State private var selectedGroupId: UUID = UUID()

    // Edit Item
    @State private var editingItem: TodoItem?
    @State private var editingTitle: String = ""

    // Disclosure state
    @State private var expanded: [UUID: Bool] = [:]

    // Navigation
    @State private var showGroupManage = false

    var body: some View {
        List {
            let weekGroups = store.groups(in: week)

            ForEach(weekGroups) { group in
                DisclosureGroup(
                    isExpanded: Binding(
                        get: { expanded[group.id] ?? true },
                        set: { expanded[group.id] = $0 }
                    )
                ) {
                    let groupItems = store.items(in: group)

                    if groupItems.isEmpty {
                        Text("暂无事项")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(groupItems) { item in
                            TodoItemRow(
                                title: item.title,
                                isDone: item.isDone,
                                onToggle: { store.toggle(item) },
                                onTap: {
                                    editingItem = item
                                    editingTitle = item.title
                                }
                            )
                        }
                        .onDelete { offsets in
                            store.deleteItems(at: offsets, in: groupItems)
                        }
                    }
                } label: {
                    TodoGroupHeaderView(name: group.name, count: store.items(in: group).count)
                }
            }
        }
        .navigationTitle(week.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text(week.title)
                        .font(.headline)
                    Text(store.weekRangeText(for: week.weekStart))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("管理分组") {
                    showGroupManage = true
                }

                Button {
                    newItemTitle = ""
                    if let first = store.groups(in: week).first {
                        selectedGroupId = first.id
                    }
                    showAddItemSheet = true
                } label: {
                    Image(systemName: "plus")
                }
                .disabled(store.groups(in: week).isEmpty)
            }
        }
        .navigationDestination(isPresented: $showGroupManage) {
            GroupManageView(week: week)
                .environmentObject(store)
        }
        .sheet(isPresented: $showAddItemSheet) {
            NavigationStack {
                Form {
                    TextField("事项标题…", text: $newItemTitle)

                    Picker("分组", selection: $selectedGroupId) {
                        ForEach(store.groups(in: week)) { g in
                            Text(g.name).tag(g.id)
                        }
                    }
                }
                .navigationTitle("新增事项")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") { showAddItemSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("添加") {
                            store.addItem(groupId: selectedGroupId, title: newItemTitle)
                            showAddItemSheet = false
                        }
                        .disabled(newItemTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .onAppear {
                    // 兜底：确保 selection 总是合法
                    let ids = Set(store.groups(in: week).map(\.id))
                    if !ids.contains(selectedGroupId), let first = store.groups(in: week).first {
                        selectedGroupId = first.id
                    }
                }
            }
        }
        .alert("编辑事项", isPresented: Binding(
            get: { editingItem != nil },
            set: { if !$0 { editingItem = nil } }
        )) {
            TextField("标题", text: $editingTitle)
            Button("保存") {
                if let item = editingItem {
                    store.update(item: item, newTitle: editingTitle)
                }
                editingItem = nil
            }
            Button("取消", role: .cancel) { editingItem = nil }
        }
        .onAppear {
            for g in store.groups(in: week) {
                if expanded[g.id] == nil { expanded[g.id] = true }
            }
        }
    }
}
