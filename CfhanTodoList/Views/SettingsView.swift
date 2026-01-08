//
//  SettingsView.swift
//  CfhanTodoList
//
//  Created by Colin Han on 2026/1/8.
//


import SwiftUI
import WebKit

struct SettingsView: View {
    @State private var showFeedback = false

    var body: some View {
        NavigationStack {
            Form {
                Section("关于") {
                    Text(Constants.UI.appName)
                }

                Section("反馈") {
                    Button("我有建议") {
                        showFeedback = true
                    }
                }
            }
            .navigationTitle("设置")
            .sheet(isPresented: $showFeedback) {
                NavigationStack {
                    WebView(url: URL(string: "https://wj.qq.com/s2/25465404/2df8/")!)
                        .navigationTitle("我有建议")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("关闭") { showFeedback = false }
                            }
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("在浏览器打开") {
                                    UIApplication.shared.open(URL(string: "https://wj.qq.com/s2/25465404/2df8/")!)
                                }
                            }
                        }
                }
            }
        }
    }
}

// MARK: - WebView (WKWebView)

private struct WebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // no-op
    }
}
