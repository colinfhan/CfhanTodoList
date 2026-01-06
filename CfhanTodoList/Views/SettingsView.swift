//
//  SettingsView.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/5.
//


import SwiftUI

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            Form {
                Section("关于") {
                    Text("CfhanTodoList")
                }
            }
            .navigationTitle("设置")
        }
    }
}
