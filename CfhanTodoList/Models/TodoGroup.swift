//
//  TodoGroup.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/5.
//

import Foundation

struct TodoGroup: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var weekId: UUID
    var name: String
    var sortIndex: Int
}
