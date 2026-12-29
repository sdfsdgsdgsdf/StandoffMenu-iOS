import Foundation
import UIKit
import Vision

/// Reads the latest frame published by the ReplayKit broadcast extension and
/// extracts visible text. It does not access the game's memory or private APIs.
final class ScreenFrameStore: ObservableObject {
    static let appGroup = "group.com.sdfsdgsdgsdf.standoffmenu"
    @Published private(set) var status = "Ожидание трансляции экрана"
    @Published private(set) var recognizedText: [String] = []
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
            DispatchQueue.main.async {
                self?.recognizedText = lines
                self?.status = lines.isEmpty ? "Кадр получен, текст не найден" : "Кадр получен • распознано строк: \(lines.count)"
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

    deinit { stop() }
}
