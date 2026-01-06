//
//  TodoWeek.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/5.
//


import Foundation

struct TodoWeek: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    /// 这周的周一日期（用它做唯一标识也行）
    var weekStart: Date
    var title: String   // 例如：2026-W02
}
