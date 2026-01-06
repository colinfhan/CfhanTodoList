//
//  WeeksView.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/5.
//


import SwiftUI

struct WeeksView: View {
    @EnvironmentObject var store: TodoStore
    @State private var showCreateWeek = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.weeksSortedDesc()) { week in
                    NavigationLink {
                        WeekDetailView(week: week)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(week.title)
                                .font(.headline)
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
            .sheet(isPresented: $showCreateWeek) {
                CreateWeekSheet(isPresented: $showCreateWeek)
                    .environmentObject(store)
            }
        }
    }
}

private struct CreateWeekSheet: View {
    @EnvironmentObject var store: TodoStore
    @Binding var isPresented: Bool
    @State private var dateInThatWeek: Date = Date()

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("选择某一天（自动归到那一周）", selection: $dateInThatWeek, displayedComponents: .date)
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
