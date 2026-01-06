//
//  WeeksView.swift
//  CfhanTodoList
//
//  Created by Colin Han on 2026/1/6.
//


import SwiftUI

struct WeeksView: View {
    @EnvironmentObject var store: TodoStore

    @State private var path = NavigationPath()
    @State private var showCreateWeek = false

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(store.weeksSortedDesc()) { week in
                    NavigationLink(value: week) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(week.title)
                                .font(.headline)

                            // 灰色小字：周日期区间（周一 - 周日）
                            Text(store.weekRangeText(for: week.weekStart))
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }
                    }
                }
            }
            .navigationTitle("周计划")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCreateWeek = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .navigationDestination(for: TodoWeek.self) { week in
                WeekDetailView(week: week)
                    .environmentObject(store)
            }
            .sheet(isPresented: $showCreateWeek) {
                CreateWeekSheet(isPresented: $showCreateWeek)
                    .environmentObject(store)
            }
        }
        // 关键：每次进入“周计划”Tab，都回到周列表根页面
        .onAppear {
            path = NavigationPath()
        }
    }
}

// MARK: - Create week

private struct CreateWeekSheet: View {
    @EnvironmentObject var store: TodoStore
    @Binding var isPresented: Bool
    @State private var dateInThatWeek: Date = Date()

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("选择某一天（自动归到那一周）",
                           selection: $dateInThatWeek,
                           displayedComponents: .date)
            }
            .navigationTitle("新增一周")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("创建") {
                        _ = store.createWeek(forAnyDateInThatWeek: dateInThatWeek)
                        isPresented = false
                    }
                }
            }
        }
    }
}