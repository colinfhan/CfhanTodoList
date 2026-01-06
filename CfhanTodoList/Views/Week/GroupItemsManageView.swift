//
//  GroupItemsManageView.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/6.
//


import SwiftUI

struct GroupItemsManageView: View {
    @EnvironmentObject var store: TodoStore
    let week: TodoWeek
    let group: TodoGroup

    var body: some View {
        List {
            let groupItems = store.items(in: group)

            ForEach(groupItems) { item in
                Text(item.title)
            }
            .onMove { source, destination in
                store.moveItems(in: group, from: source, to: destination)
            }
            .onDelete { offsets in
                store.deleteItems(at: offsets, in: group)
            }
        }
        .navigationTitle("\(group.name) · 事项")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
            }
        }
    }
}
