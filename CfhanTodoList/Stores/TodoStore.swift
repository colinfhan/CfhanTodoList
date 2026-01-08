//
//  TodoStore.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/5.
//


import Foundation
import SwiftUI

@MainActor
final class TodoStore: ObservableObject {
    @Published var weeks: [TodoWeek] = [] { didSet { save() } }
    @Published var groups: [TodoGroup] = [] { didSet { save() } }
    @Published var items: [TodoItem] = [] { didSet { save() } }

    private let storageKey = Constants.Storage.storageKey
    private let defaultGroupName = Constants.Groups.defaultGroupName

    struct Payload: Codable {
        var weeks: [TodoWeek]
        var groups: [TodoGroup]
        var items: [TodoItem]
    }

    init() {
        load()
        ensureThisWeekExists()
    }

    // MARK: - Week utilities
    func startOfWeekMonday(for date: Date) -> Date {
        var cal = Calendar.current
        cal.firstWeekday = 2 // Monday
        let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        // 这个是“该周的第一天”（按 firstWeekday 计算）
        return cal.date(from: comps) ?? date
    }

    func weekTitle(for weekStart: Date) -> String {
        let cal = Calendar.current
        let weekOfYear = cal.component(.weekOfYear, from: weekStart)
        let year = cal.component(.yearForWeekOfYear, from: weekStart)
        return String(format: "%d-W%02d", year, weekOfYear)
    }

    @discardableResult
    func ensureThisWeekExists() -> TodoWeek {
        let ws = startOfWeekMonday(for: Date())
        if let existing = weeks.first(where: { Calendar.current.isDate($0.weekStart, inSameDayAs: ws) }) {
            return existing
        }
        let newWeek = TodoWeek(weekStart: ws, title: weekTitle(for: ws))
        weeks.append(newWeek)

        // 给新周创建默认分组
        let defaultGroups = Constants.Groups.defaultGroupTemplates.enumerated().map { index, name in
            TodoGroup(weekId: newWeek.id, name: name, sortIndex: index)
        }
        groups.append(contentsOf: defaultGroups)

        return newWeek
    }
    
    func thisWeek() -> TodoWeek {
        ensureThisWeekExists()
    }

    func groupsInThisWeek() -> [TodoGroup] {
        groups(in: ensureThisWeekExists())
    }


    func weeksSortedDesc() -> [TodoWeek] {
        weeks.sorted { $0.weekStart > $1.weekStart }
    }
    
    func endOfWeekSunday(for weekStartMonday: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: 6, to: weekStartMonday) ?? weekStartMonday
    }

    func weekRangeText(for weekStartMonday: Date) -> String {
        let end = endOfWeekSunday(for: weekStartMonday)
        // 示例：1月1日 - 1月7日
        return "\(weekStartMonday.formatted(date: .abbreviated, time: .omitted)) - \(end.formatted(date: .abbreviated, time: .omitted))"
    }

    
    func defaultGroup(in week: TodoWeek) -> TodoGroup? {
        groups(in: week).first(where: { $0.name == defaultGroupName })
    }

    func groups(in week: TodoWeek) -> [TodoGroup] {
        groups
            .filter { $0.weekId == week.id }
            .sorted { $0.sortIndex < $1.sortIndex }
    }
    
    func renameGroup(_ group: TodoGroup, newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let idx = groups.firstIndex(where: { $0.id == group.id }) else { return }
        groups[idx].name = trimmed
    }

    func items(in group: TodoGroup) -> [TodoItem] {
        items
            .filter { $0.groupId == group.id }
            .sorted { $0.sortIndex < $1.sortIndex }
    }

    // MARK: - Create
    func createWeek(forAnyDateInThatWeek date: Date) -> TodoWeek {
        let ws = startOfWeekMonday(for: date)
        if let existing = weeks.first(where: { Calendar.current.isDate($0.weekStart, inSameDayAs: ws) }) {
            return existing
        }
        let week = TodoWeek(weekStart: ws, title: weekTitle(for: ws))
        weeks.append(week)
        // 默认分组
        let defaultGroups = Constants.Groups.defaultGroupTemplates.enumerated().map { index, name in
            TodoGroup(weekId: week.id, name: name, sortIndex: index)
        }
        groups.append(contentsOf: defaultGroups)
        return week
    }

    func addGroup(weekId: UUID, name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let maxSort = groups
            .filter { $0.weekId == weekId }
            .map { $0.sortIndex }
            .max() ?? -1

        groups.append(TodoGroup(weekId: weekId, name: trimmed, sortIndex: maxSort + 1))
    }
    
    func addItem(groupId: UUID, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let maxSort = items
            .filter { $0.groupId == groupId }
            .map { $0.sortIndex }
            .max() ?? -1

        items.append(TodoItem(groupId: groupId, title: trimmed, sortIndex: maxSort + 1))
    }


    // MARK: - Update
    func toggle(_ item: TodoItem) {
        guard let idx = items.firstIndex(of: item) else { return }
        items[idx].isDone.toggle()
    }

    func update(item: TodoItem, newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = items.firstIndex(of: item) else { return }
        items[idx].title = trimmed
    }
    
    func update(item: TodoItem, newTitle: String, newNotes: String) {
        let trimmedTitle = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, let idx = items.firstIndex(of: item) else { return }
        items[idx].title = trimmedTitle
        items[idx].notes = newNotes
    }
    
    func updateItemDetail(
        itemId: UUID,
        newTitle: String,
        newNotes: String,
        newGroupId: UUID,
        location: (lat: Double, lon: Double)?,
        address: String
    ) {
        let trimmedTitle = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty,
              let idx = items.firstIndex(where: { $0.id == itemId }) else { return }

        // 如果换组：把它追加到目标组最后，并从原组“移除”顺序后归一化
        let oldGroupId = items[idx].groupId
        if oldGroupId != newGroupId {
            // 目标组末尾 sortIndex
            let maxSort = items
                .filter { $0.groupId == newGroupId }
                .map(\.sortIndex)
                .max() ?? -1

            items[idx].groupId = newGroupId
            items[idx].sortIndex = maxSort + 1

            // 旧组 sortIndex 归一化
            normalizeItemSortIndex(forGroupId: oldGroupId)
        }

        items[idx].title = trimmedTitle
        items[idx].notes = newNotes

        if let loc = location {
            items[idx].locationLat = loc.lat
            items[idx].locationLon = loc.lon
            items[idx].locationAddress = address
        } else {
            items[idx].locationLat = nil
            items[idx].locationLon = nil
            items[idx].locationAddress = ""
        }
    }
    
    func moveItems(in group: TodoGroup, from source: IndexSet, to destination: Int) {
        var groupItems = items(in: group) // 已排序
        groupItems.move(fromOffsets: source, toOffset: destination)

        for (idx, it) in groupItems.enumerated() {
            if let realIndex = items.firstIndex(where: { $0.id == it.id }) {
                items[realIndex].sortIndex = idx
            }
        }
    }

    // MARK: - Delete
    func deleteItems(at offsets: IndexSet, in filtered: [TodoItem]) {
        let ids = offsets.map { filtered[$0].id }
        items.removeAll { ids.contains($0.id) }
    }
    
    func deleteItems(at offsets: IndexSet, in group: TodoGroup) {
        let groupItems = items(in: group)
        let idsToDelete = offsets.map { groupItems[$0].id }
        items.removeAll { idsToDelete.contains($0.id) }
        normalizeItemSortIndex(forGroupId: group.id)
    }

    private func normalizeItemSortIndex(forGroupId groupId: UUID) {
        let sorted = items
            .filter { $0.groupId == groupId }
            .sorted { $0.sortIndex < $1.sortIndex }

        for (idx, it) in sorted.enumerated() {
            if let realIndex = items.firstIndex(where: { $0.id == it.id }) {
                items[realIndex].sortIndex = idx
            }
        }
    }

    
    enum DeleteGroupMode {
        case deleteItems
        case moveItemsToInbox
    }

    /// 在某个 week 内移动分组顺序（拖拽排序）
    func moveGroups(in week: TodoWeek, from source: IndexSet, to destination: Int) {
        var weekGroups = groups(in: week)                 // 已排序的
        weekGroups.move(fromOffsets: source, toOffset: destination)

        // 重新编号 sortIndex
        for (idx, g) in weekGroups.enumerated() {
            if let realIndex = groups.firstIndex(where: { $0.id == g.id }) {
                groups[realIndex].sortIndex = idx
            }
        }
    }

    /// 删除分组：可选择删掉组内事项，或转移到该周“默认”
    func deleteGroup(_ group: TodoGroup, in week: TodoWeek, mode: DeleteGroupMode) {
        // 默认分组不可删除
        if group.name == defaultGroupName { return }

        switch mode {
        case .deleteItems:
            items.removeAll { $0.groupId == group.id }

        case .moveItemsToInbox:
            guard let target = defaultGroup(in: week) else { break }

            // 目标（默认分组）当前最后一个 sortIndex
            var nextSort = (items
                .filter { $0.groupId == target.id }
                .map(\.sortIndex)
                .max() ?? -1) + 1

            // 取出来源分组的事项，按它们原本顺序追加
            let sourceItems = items
                .filter { $0.groupId == group.id }
                .sorted { $0.sortIndex < $1.sortIndex }

            // 逐个“改groupId + 重新编号sortIndex”
            for s in sourceItems {
                if let idx = items.firstIndex(where: { $0.id == s.id }) {
                    items[idx].groupId = target.id
                    items[idx].sortIndex = nextSort
                    nextSort += 1
                }
            }
        }

        groups.removeAll { $0.id == group.id }
        normalizeGroupSortIndex(forWeekId: week.id)
    }


    private func normalizeGroupSortIndex(forWeekId weekId: UUID) {
        let sorted = groups
            .filter { $0.weekId == weekId }
            .sorted { $0.sortIndex < $1.sortIndex }

        for (idx, g) in sorted.enumerated() {
            if let realIndex = groups.firstIndex(where: { $0.id == g.id }) {
                groups[realIndex].sortIndex = idx
            }
        }
    }

    // MARK: - Persistence
    private func save() {
        do {
            let payload = Payload(weeks: weeks, groups: groups, items: items)
            let data = try JSONEncoder().encode(payload)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            print("Save failed:", error)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        do {
            let payload = try JSONDecoder().decode(Payload.self, from: data)
            weeks = payload.weeks
            groups = payload.groups
            items = payload.items
        } catch {
            print("Load failed:", error)
            weeks = []
            groups = []
            items = []
        }
    }
}
