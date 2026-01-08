//
//  TodoItemDetailView.swift
//  CfhanTodoList
//
//  Created by Colin Han on 2026/1/8.
//


import SwiftUI
import MapKit
import CoreLocation

struct TodoItemDetailView: View {
    @EnvironmentObject var store: TodoStore
    let itemId: UUID

    @State private var loadedItem: TodoItem?

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var selectedGroupId: UUID = UUID()

    // Map (center picking)
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 31.2304, longitude: 121.4737),
        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
    )
    @State private var pickedCoordinate: CLLocationCoordinate2D? = nil
    @State private var addressText: String = ""
    @State private var isGeocoding = false

    // Prevent “snap back to current location”
    @State private var hasAutoCentered = false
    @State private var userHasInteractedWithMap = false
    @State private var isProgrammaticRegionChange = false

    private let geocoder = CLGeocoder()
    @StateObject private var locationManager = LocationManager()

    private var isReadOnly: Bool {
        loadedItem?.isDone ?? true
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // MARK: - Fields (above)
                VStack(alignment: .leading, spacing: 14) {
                    Text("标题").font(.headline)
                    TextField("请输入标题", text: $title)
                        .textFieldStyle(.roundedBorder)
                        .disabled(isReadOnly)

                    Text("内容").font(.headline)
                    TextEditor(text: $notes)
                        .frame(minHeight: 180)
                        .padding(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(.quaternary, lineWidth: 1)
                        )
                        .disabled(isReadOnly)

                    Text("分组").font(.headline)
                    Picker("所在分组", selection: $selectedGroupId) {
                        ForEach(availableGroups()) { g in
                            Text(g.name).tag(g.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .disabled(isReadOnly)

                    if isReadOnly {
                        Text("该事项已完成，仅可查看。")
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    }
                }
                .padding(.horizontal)

                Divider().padding(.horizontal)

                // MARK: - Map block (bottom)
                VStack(alignment: .leading, spacing: 10) {
                    Text("地点")
                        .font(.headline)

                    HStack {
                        TextField("地址", text: $addressText)
                            .textFieldStyle(.roundedBorder)
                            .disabled(true)

                        if isGeocoding {
                            ProgressView().controlSize(.small)
                        }
                    }

                    ZStack {
                        Map(coordinateRegion: $region)
                            .frame(height: 280)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(.quaternary, lineWidth: 1)
                            )

                        // Center crosshair
                        Image(systemName: "plus")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.red)
                            .allowsHitTesting(false)
                    }

                    // 2x2 aligned buttons (custom style to ensure same size)
                    VStack(spacing: 10) {
                        HStack(spacing: 12) {
                            Button("定位到当前地点") {
                                guard !isReadOnly else { return }
                                guard let c = locationManager.lastLocation?.coordinate else { return }
                                setRegionCenterProgrammatically(c)
                                hasAutoCentered = true
                            }
                            .buttonStyle(TodoActionButtonStyle(kind: .normal))
                            .disabled(isReadOnly || locationManager.lastLocation == nil)

                            Button("选取中心点") {
                                guard !isReadOnly else { return }
                                let center = region.center
                                pickedCoordinate = center
                                Task { await reverseGeocode(center) }
                            }
                            .buttonStyle(TodoActionButtonStyle(kind: .primary))
                            .disabled(isReadOnly)
                        }

                        HStack(spacing: 12) {
                            Button("导航到") {
                                openInAppleMaps()
                            }
                            .buttonStyle(TodoActionButtonStyle(kind: .normal))
                            .disabled(pickedCoordinate == nil)

                            Button("清除") {
                                guard !isReadOnly else { return }
                                pickedCoordinate = nil
                                addressText = ""
                            }
                            .buttonStyle(TodoActionButtonStyle(kind: .destructive))
                            .disabled(isReadOnly || pickedCoordinate == nil)
                        }
                    }

                    Text("拖动地图，使准星对准目标位置，然后点「选取中心点」。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    if isReadOnly {
                        Text("该事项已完成，地点仅可查看。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal)

                Spacer(minLength: 24)
            }
            .padding(.top, 12)
        }
        .navigationTitle("事项详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isReadOnly {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { save() }
                }
            }
        }
        .onAppear {
            load()
            locationManager.request()
        }

        // Mark user interaction when map center changes by dragging
        .onChange(of: region.center.latitude) { _, _ in markUserInteractionIfNeeded() }
        .onChange(of: region.center.longitude) { _, _ in markUserInteractionIfNeeded() }

        // Auto-center only once, only if item has no saved location, and user hasn't interacted
        .onChange(of: locationManager.lastLocation) { _, newValue in
            guard !hasAutoCentered else { return }
            guard !userHasInteractedWithMap else { return }
            guard pickedCoordinate == nil else { return }
            guard let c = newValue?.coordinate else { return }

            setRegionCenterProgrammatically(c)
            hasAutoCentered = true
        }
    }

    // MARK: - Region control

    private func markUserInteractionIfNeeded() {
        if isProgrammaticRegionChange { return }
        userHasInteractedWithMap = true
    }

    private func setRegionCenterProgrammatically(_ center: CLLocationCoordinate2D) {
        isProgrammaticRegionChange = true
        region.center = center
        DispatchQueue.main.async {
            isProgrammaticRegionChange = false
        }
    }

    // MARK: - Apple Maps navigation

    private func openInAppleMaps() {
        guard let c = pickedCoordinate else { return }
        let placemark = MKPlacemark(coordinate: c)
        let item = MKMapItem(placemark: placemark)
        item.name = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "目标地点" : title

        item.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
        ])
    }

    // MARK: - Load / Save

    private func load() {
        guard let item = store.items.first(where: { $0.id == itemId }) else { return }
        loadedItem = item

        title = item.title
        notes = item.notes
        selectedGroupId = item.groupId

        if let lat = item.locationLat, let lon = item.locationLon {
            let c = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            pickedCoordinate = c
            addressText = item.locationAddress
            setRegionCenterProgrammatically(c)
            hasAutoCentered = true
        } else {
            pickedCoordinate = nil
            addressText = ""
        }
    }

    private func save() {
        guard let item = loadedItem else { return }

        let loc: (lat: Double, lon: Double)?
        if let c = pickedCoordinate {
            loc = (c.latitude, c.longitude)
        } else {
            loc = nil
        }

        store.updateItemDetail(
            itemId: item.id,
            newTitle: title,
            newNotes: notes,
            newGroupId: selectedGroupId,
            location: loc,
            address: addressText
        )

        loadedItem = store.items.first(where: { $0.id == itemId })
    }

    private func availableGroups() -> [TodoGroup] {
        guard let item = loadedItem else { return [] }
        guard let currentGroup = store.groups.first(where: { $0.id == item.groupId }) else { return [] }
        guard let week = store.weeks.first(where: { $0.id == currentGroup.weekId }) else { return [] }
        return store.groups(in: week)
    }

    private func reverseGeocode(_ coordinate: CLLocationCoordinate2D) async {
        isGeocoding = true
        defer { isGeocoding = false }

        geocoder.cancelGeocode()
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(
                CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            )

            let pm = placemarks.first
            let composed = [
                pm?.administrativeArea,
                pm?.locality,
                pm?.subLocality,
                pm?.thoroughfare,
                pm?.subThoroughfare
            ]
            .compactMap { $0 }
            .joined(separator: "")

            addressText = composed.isEmpty ? "已选择位置（无可用地址）" : composed
        } catch {
            if addressText.isEmpty {
                addressText = "已选择位置（无法解析地址）"
            }
        }
    }
}

// MARK: - Custom ButtonStyle (ensures same visual size)

private struct TodoActionButtonStyle: ButtonStyle {
    enum Kind { case normal, primary, destructive }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 10)
            .background(background(configuration: configuration))
            .foregroundStyle(foreground(configuration: configuration))
            .overlay(border(configuration: configuration))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1.0)
    }

    @ViewBuilder
    private func background(configuration: Configuration) -> some View {
        switch kind {
        case .primary:
            Color.accentColor
        case .normal, .destructive:
            Color.clear
        }
    }

    private func foreground(configuration: Configuration) -> some ShapeStyle {
        switch kind {
        case .primary:
            return AnyShapeStyle(Color.white)
        case .destructive:
            return AnyShapeStyle(Color.red)
        case .normal:
            return AnyShapeStyle(Color.primary)
        }
    }

    @ViewBuilder
    private func border(configuration: Configuration) -> some View {
        let color: Color = {
            switch kind {
            case .primary:
                return .clear
            case .destructive:
                return .red.opacity(0.6)
            case .normal:
                return .secondary.opacity(0.35)
            }
        }()

        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .stroke(color, lineWidth: 1)
    }
}

// MARK: - Location Manager

@MainActor
private final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var lastLocation: CLLocation?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func request() {
        let status = manager.authorizationStatus
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastLocation = locations.last
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // print("Location error:", error)
    }
}
