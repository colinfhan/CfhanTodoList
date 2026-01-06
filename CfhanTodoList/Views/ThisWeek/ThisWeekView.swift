//
//  ThisWeekView.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/6.
//


import SwiftUI

struct ThisWeekView: View {
    @EnvironmentObject var store: TodoStore

    @State private var expanded: [UUID: Bool] = [:]
    @State private var selectedItemId: UUID? = nil

    var body: some View {
        let week = store.ensureThisWeekExists()
        let weekGroups = store.groups(in: week)

        List {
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
                            ThisWeekItemRow(
                                title: item.title,
                                isDone: item.isDone,
                                onToggleDone: { store.toggle(item) },
                                onOpenDetail: { selectedItemId = item.id }
                            )
                        }
                    }
                } label: {
                    HStack {
                        Text(group.name).font(.headline)
                        Spacer()
                        Text("\(store.items(in: group).count)")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    }
                    .contentShape(Rectangle())
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("本周 · \(week.title)")
                        .font(.headline)
                    Text(store.weekRangeText(for: week.weekStart))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationDestination(isPresented: Binding(
            get: { selectedItemId != nil },
            set: { if !$0 { selectedItemId = nil } }
        )) {
            if let id = selectedItemId {
                TodoItemDetailView(itemId: id)
                    .environmentObject(store)
            }
        }
        .onAppear {
            for g in weekGroups {
                if expanded[g.id] == nil { expanded[g.id] = true }
            }
        }
    }
}
