//
//  TodoGroupHeaderView.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/6.
//


import SwiftUI

struct TodoGroupHeaderView: View {
    let name: String
    let count: Int

    var body: some View {
        HStack {
            Text(name).font(.headline)
            Spacer()
            Text("\(count)")
                .foregroundStyle(.secondary)
                .font(.subheadline)
        }
        .contentShape(Rectangle())
    }
}
