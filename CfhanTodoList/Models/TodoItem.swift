//
//  TodoItem.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/5.
//


//
//  TodoItem.swift
//  CfhanToDoList
//

import Foundation

struct TodoItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var groupId: UUID
    var title: String
    var notes: String = ""
    var isDone: Bool = false
    var createdAt: Date = Date()
    var sortIndex: Int
    
    var locationLat: Double? = nil
    var locationLon: Double? = nil
    var locationAddress: String = ""
}
