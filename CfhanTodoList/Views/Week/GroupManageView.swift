//
//  GroupManageView.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/6.
//


import SwiftUI

struct GroupManageView: View {
    @EnvironmentObject var store: TodoStore
    let week: TodoWeek

    @Environment(\.dismiss) private var dismiss

    // Add Group
    @State private var showAddGroupSheet = false
    @State private var newGroupName = ""

    // Rename
    @State private var renamingGroup: TodoGroup?
    @State private var renamingName: String = ""

    // Delete
    @State private var deletingGroup: TodoGroup?
    @State private var showDeleteDialog = false

    var body: some View {
        List {
            let weekGroups = store.groups(in: week)

            ForEach(weekGroups) { group in
                NavigationLink {
                        GroupItemsManageView(week: week, group: group)
                            .environmentObject(store)
                } label: {
                    HStack {
                        Text(group.name)
                        Spacer()
                        Text("\(store.items(in: group).count)")
                            .foregroundStyle(.secondary)
                    }
                }
                .contextMenu {
                    if group.name != Constants.Groups.defaultGroupName {
                        Button("重命名") {
                            renamingGroup = group
                            renamingName = group.name
                        }
                        Button(role: .destructive) {
                            deletingGroup = group
                            showDeleteDialog = true
                        } label: {
                            Label("删除分组…", systemImage: "trash")
                        }
                    }
                }
            }
            .onMove { source, destination in
                store.moveGroups(in: week, from: source, to: destination)
            }
            .onDelete { offsets in
                let weekGroups = store.groups(in: week)
                guard let first = offsets.first else { return }
                let g = weekGroups[first]
                guard g.name != Constants.Groups.defaultGroupName else { return } // 默认分组不可删除
                deletingGroup = g
                showDeleteDialog = true
            }
        }
        .navigationTitle("管理分组")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("完成") { dismiss() }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                EditButton()
                Button {
                    newGroupName = ""
                    showAddGroupSheet = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddGroupSheet) {
            NavigationStack {
                Form {
                    TextField("分组名称…", text: $newGroupName)
                }
                .navigationTitle("新增分组")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") { showAddGroupSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("添加") {
                            store.addGroup(weekId: week.id, name: newGroupName)
                            showAddGroupSheet = false
                        }
                        .disabled(newGroupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
        }
        .confirmationDialog("删除分组", isPresented: $showDeleteDialog, presenting: deletingGroup) { group in
            Button("删除分组并删除其中事项", role: .destructive) {
                store.deleteGroup(group, in: week, mode: .deleteItems)
                deletingGroup = nil
            }
            Button("删除分组并把事项移动到「\(Constants.Groups.defaultGroupName)」") {
                store.deleteGroup(group, in: week, mode: .moveItemsToInbox)
                deletingGroup = nil
            }
            Button("取消", role: .cancel) {
                deletingGroup = nil
            }
        } message: { group in
            Text("分组「\(group.name)」将被删除。请选择如何处理该分组中的事项。")
        }
        .alert("重命名分组", isPresented: Binding(
            get: { renamingGroup != nil },
            set: { if !$0 { renamingGroup = nil } }
        )) {
            TextField("名称", text: $renamingName)
            Button("保存") {
                if let g = renamingGroup {
                    store.renameGroup(g, newName: renamingName)
                }
                renamingGroup = nil
            }
            Button("取消", role: .cancel) { renamingGroup = nil }
        }
    }
}
