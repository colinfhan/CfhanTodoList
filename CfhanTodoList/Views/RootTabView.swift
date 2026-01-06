//
//  RootTabView.swift
//  CfhanToDoList
//
//  Created by Colin Han on 2026/1/5.
//


import SwiftUI

struct RootTabView: View {
    @StateObject private var store = TodoStore()

    var body: some View {
        TabView {
            NavigationStack { ThisWeekView() }
                .tabItem { Label("本周", systemImage: "checklist") }
                .environmentObject(store)

            WeeksView()
                .tabItem { Label("周计划", systemImage: "calendar") }
                .environmentObject(store)

            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
        }
    }
}
