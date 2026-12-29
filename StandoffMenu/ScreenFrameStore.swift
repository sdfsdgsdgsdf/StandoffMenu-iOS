import Foundation
import Combine
import UIKit
import Vision
import SwiftUI
import ReplayKit

/// Reads ReplayKit frames from the shared App Group and recognizes visible text.
/// It never reads game memory or uses private game APIs.
final class ScreenFrameStore: ObservableObject {
    static let appGroup = "group.com.sdfsdgsdgsdf.standoffmenu"
    @Published private(set) var status = "Ожидание трансляции экрана"
    @Published private(set) var recognizedText: [String] = []
    @Published private(set) var ammoCandidate: String?
    @Published private(set) var lastFrameDate: Date?

    private var timer: Timer?
    private var lastProcessedDate: Date?

    func start() {
        guard timer == nil else { return }
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroup) != nil else {
            status = "App Group недоступна: требуется настройка подписи приложения"
            return
        }
        status = "Ожидаю кадры ReplayKit. Запусти трансляцию через системную кнопку."
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.readLatestFrame()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func readLatestFrame() {
        guard let directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroup) else { return }
        let url = directory.appendingPathComponent("latest-frame.jpg")
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let modified = attributes[.modificationDate] as? Date,
              modified != lastProcessedDate,
              let image = UIImage(contentsOfFile: url.path),
              let cgImage = image.cgImage else { return }
        lastProcessedDate = modified
        lastFrameDate = modified

        let request = VNRecognizeTextRequest { [weak self] request, error in
            guard error == nil else {
                DispatchQueue.main.async { self?.status = "Ошибка распознавания кадра" }
                return
            }
            let lines = (request.results as? [VNRecognizedTextObservation] ?? [])
                .compactMap { $0.topCandidates(1).first?.string }
            let ammo = Self.findAmmoCandidate(in: lines)
            DispatchQueue.main.async {
                self?.recognizedText = lines
                self?.ammoCandidate = ammo
                self?.status = lines.isEmpty
                    ? "Кадр получен, текст не найден"
                    : "Кадр получен • строк: \(lines.count)" + (ammo == nil ? " • магазин не распознан" : " • найден кандидат патронов")
            }
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        do {
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
        } catch {
            status = "Не удалось обработать кадр"
        }
    }

    /// Conservative diagnostic parser: accepts only an explicit current/reserve
    /// pattern such as 30/90. It does not guess HP, armor, FPS or ping.
    private static func findAmmoCandidate(in lines: [String]) -> String? {
        let pattern = #"(?<!\\d)(\\d{1,2})\\s*[/|]\\s*(\\d{1,3})(?!\\d)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        for line in lines {
            let range = NSRange(line.startIndex..., in: line)
            if let match = regex.firstMatch(in: line, range: range),
               let matchedRange = Range(match.range, in: line) {
                return String(line[matchedRange]).replacingOccurrences(of: "|", with: "/")
            }
        }
        return nil
    }

    deinit { stop() }
}

struct ScreenCaptureControls: View {
    @StateObject private var store = ScreenFrameStore()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                BroadcastPicker()
                    .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Захват экрана матча")
                        .font(.system(size: 12, weight: .bold))
                    Text("Нажми кнопку и выбери Standoff Menu в системном меню трансляции.")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            Text(store.status)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.cyan)
            if let ammo = store.ammoCandidate {
                Text("КАНДИДАТ AMMO: \(ammo)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.green)
            }
            if !store.recognizedText.isEmpty {
                Text("РАСПОЗНАННЫЙ ТЕКСТ")
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.4))
                Text(store.recognizedText.prefix(8).joined(separator: "  •  "))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(3)
            }
        }
        .onAppear { store.start() }
        .onDisappear { store.stop() }
    }
}

private struct BroadcastPicker: UIViewRepresentable {
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(frame: .zero)
        picker.preferredExtension = "com.sdfsdgsdgsdf.standoffmenu.broadcast"
        picker.showsMicrophoneButton = false
        picker.backgroundColor = UIColor.systemPurple.withAlphaComponent(0.2)
        picker.layer.cornerRadius = 12
        return picker
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}
