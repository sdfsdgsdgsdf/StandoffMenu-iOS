import SwiftUI
import AVKit
import AVFoundation
import CoreImage

struct PiPTestView: View {
    @StateObject private var model = PiPTestModel()

    var body: some View {
        VStack(spacing: 16) {
            Text("PICTURE IN PICTURE TEST")
                .font(.headline)
            PiPDisplayContainer(model: model)
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            Text(model.status)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                model.startPiP()
            } label: {
                Label("Запустить плавающее окно", systemImage: "pip")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!model.isReady)
            Text("Тест показывает макет HUD в системном PiP. Это не интерактивный оверлей и не подключение к Standoff 2.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .preferredColorScheme(.dark)
    }
}

private struct PiPDisplayContainer: UIViewRepresentable {
    let model: PiPTestModel

    func makeUIView(context: Context) -> PiPContainerView {
        let view = PiPContainerView()
        model.attach(to: view.displayLayer)
        return view
    }

    func updateUIView(_ uiView: PiPContainerView, context: Context) {}
}

private final class PiPContainerView: UIView {
    override class var layerClass: AnyClass { AVSampleBufferDisplayLayer.self }
    var displayLayer: AVSampleBufferDisplayLayer { layer as! AVSampleBufferDisplayLayer }

    override init(frame: CGRect) {
        super.init(frame: frame)
        displayLayer.videoGravity = .resizeAspect
        backgroundColor = .black
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private struct HUDSnapshot {
    let health: Int
    let armor: Int
    let roundTime: String
    let weaponName: String
    let ammo: Int
    let reserveAmmo: Int
    let bombTime: String
    let fps: Int
    let ping: Int
    let networkStatus: String
}

// A data-source boundary keeps the renderer independent from where values come from.
// This build intentionally uses demo values; it does not read Standoff 2 process memory.
private protocol HUDDataSource {
    func nextSnapshot() -> HUDSnapshot
}

private final class DemoHUDDataSource: HUDDataSource {
    private var secondsRemaining = 84

    func nextSnapshot() -> HUDSnapshot {
        let minutes = secondsRemaining / 60
        let seconds = secondsRemaining % 60
        secondsRemaining = max(0, secondsRemaining - 1)

        return HUDSnapshot(
            health: 100,
            armor: 100,
            roundTime: String(format: "%02d:%02d", minutes, seconds),
            weaponName: "AKR",
            ammo: 30,
            reserveAmmo: 90,
            bombTime: "00:32",
            fps: 60,
            ping: 28,
            networkStatus: "ONLINE"
        )
    }
}

private final class PiPTestModel: NSObject, ObservableObject,
    AVPictureInPictureSampleBufferPlaybackDelegate, AVPictureInPictureControllerDelegate {

    @Published private(set) var status = "Подготовка системного PiP…"
    @Published private(set) var isReady = false
    @Published private(set) var snapshot = HUDSnapshot(
        health: 100, armor: 100, roundTime: "01:24",
        weaponName: "AKR", ammo: 30, reserveAmmo: 90,
        bombTime: "00:32", fps: 60, ping: 28, networkStatus: "ONLINE"
    )

    private let dataSource: HUDDataSource = DemoHUDDataSource()
    private var displayLayer: AVSampleBufferDisplayLayer?
    private var pipController: AVPictureInPictureController?
    private var timer: Timer?
    private var timebase: CMTimebase?
    private var readinessObservation: NSKeyValueObservation?
    private var layerReadinessObservation: NSKeyValueObservation?
    private let ciContext = CIContext()
    private var paused = false

    func attach(to layer: AVSampleBufferDisplayLayer) {
        guard displayLayer == nil else { return }
        displayLayer = layer
        guard AVPictureInPictureController.isPictureInPictureSupported() else {
            status = "Это устройство не поддерживает PiP."
            return
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            status = "Не удалось подготовить медиасессию: \(error.localizedDescription)"
            return
        }
        var newTimebase: CMTimebase?
        guard CMTimebaseCreateWithSourceClock(
            allocator: kCFAllocatorDefault,
            sourceClock: CMClockGetHostTimeClock(),
            timebaseOut: &newTimebase
        ) == noErr, let newTimebase else {
            status = "Не удалось создать системную временную шкалу PiP."
            return
        }
        CMTimebaseSetTime(newTimebase, time: .zero)
        CMTimebaseSetRate(newTimebase, rate: 1.0)
        timebase = newTimebase
        layer.controlTimebase = newTimebase

        let source = AVPictureInPictureController.ContentSource(
            sampleBufferDisplayLayer: layer,
            playbackDelegate: self
        )
        let controller = AVPictureInPictureController(contentSource: source)
        controller.delegate = self
        controller.canStartPictureInPictureAutomaticallyFromInline = false
        pipController = controller
        readinessObservation = controller.observe(\.isPictureInPicturePossible, options: [.initial, .new]) { [weak self] controller, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                if controller.isPictureInPicturePossible {
                    self.isReady = true
                    self.status = "Готово. Нажми кнопку, затем сверни приложение."
                }
            }
        }
        if #available(iOS 17.4, *) {
            layerReadinessObservation = layer.observe(\.isReadyForDisplay, options: [.initial, .new]) { [weak self] layer, _ in
                DispatchQueue.main.async {
                    guard let self, layer.isReadyForDisplay else { return }
                    self.isReady = true
                    self.status = controller.isPictureInPicturePossible
                        ? "Готово. Нажми кнопку, затем сверни приложение."
                        : "Видеокадр готов. Пробуем запустить системный PiP."
                }
            }
        }

        snapshot = dataSource.nextSnapshot()
        enqueueFrame()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.snapshot = self.dataSource.nextSnapshot()
            self.enqueueFrame()
        }
    }

    func startPiP() {
        guard let pipController else {
            status = "Контроллер PiP ещё не создан."
            return
        }
        status = pipController.isPictureInPicturePossible
            ? "Запускаю плавающее окно…"
            : "Отправляю запрос на запуск PiP…"
        pipController.startPictureInPicture()
    }

    private func enqueueFrame() {
        guard let layer = displayLayer else { return }
        let current = snapshot
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 640, height: 360))
        let image = renderer.image { context in
            UIColor(red: 0.035, green: 0.035, blue: 0.07, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 640, height: 360))

            let title = "STANDOFF MENU"
            let subtitle = "PICTURE IN PICTURE HUD"
            let stats = "HP  \(current.health)       ARMOR  \(current.armor)       ROUND  \(current.roundTime)"
            let weapon = "\(current.weaponName)       AMMO  \(current.ammo) / \(current.reserveAmmo)"
            let match = "BOMB  \(current.bombTime)       FPS  \(current.fps)       PING  \(current.ping) ms"
            let network = "NETWORK  \(current.networkStatus)"
            let demo = "DEMO DATA • NOT CONNECTED TO GAME"
            let titleStyle: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 28), .foregroundColor: UIColor.white]
            let smallStyle: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 17, weight: .medium), .foregroundColor: UIColor.systemPurple]
            let statsStyle: [NSAttributedString.Key: Any] = [.font: UIFont.monospacedSystemFont(ofSize: 20, weight: .bold), .foregroundColor: UIColor.white]
            let demoStyle: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12, weight: .semibold), .foregroundColor: UIColor.systemOrange]
            (title as NSString).draw(at: CGPoint(x: 36, y: 42), withAttributes: titleStyle)
            (subtitle as NSString).draw(at: CGPoint(x: 38, y: 88), withAttributes: smallStyle)
            (stats as NSString).draw(at: CGPoint(x: 38, y: 174), withAttributes: statsStyle)
            (weapon as NSString).draw(at: CGPoint(x: 38, y: 220), withAttributes: statsStyle)
            (match as NSString).draw(at: CGPoint(x: 38, y: 266), withAttributes: statsStyle)
            (network as NSString).draw(at: CGPoint(x: 38, y: 302), withAttributes: smallStyle)
            (demo as NSString).draw(at: CGPoint(x: 38, y: 330), withAttributes: demoStyle)
        }
        guard let cgImage = image.cgImage else { return }
        var pixelBuffer: CVPixelBuffer?
        let attributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 640,
            kCVPixelBufferHeightKey as String: 360,
            kCVPixelBufferCGImageCompatibilityKey as String: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:]
        ]
        guard CVPixelBufferCreate(kCFAllocatorDefault, 640, 360, kCVPixelFormatType_32BGRA, attributes as CFDictionary, &pixelBuffer) == kCVReturnSuccess,
              let pixelBuffer else { return }
        ciContext.render(CIImage(cgImage: cgImage), to: pixelBuffer)
        var formatDescription: CMVideoFormatDescription?
        guard CMVideoFormatDescriptionCreateForImageBuffer(allocator: kCFAllocatorDefault, imageBuffer: pixelBuffer, formatDescriptionOut: &formatDescription) == noErr,
              let formatDescription else { return }
        var timing = CMSampleTimingInfo(
            duration: CMTime(value: 1, timescale: 1),
            presentationTimeStamp: timebase.map { CMTimebaseGetTime($0) } ?? CMClockGetTime(CMClockGetHostTimeClock()),
            decodeTimeStamp: .invalid
        )
        var sampleBuffer: CMSampleBuffer?
        guard CMSampleBufferCreateReadyWithImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescription: formatDescription,
            sampleTiming: &timing,
            sampleBufferOut: &sampleBuffer
        ) == noErr, let sampleBuffer else { return }
        layer.enqueue(sampleBuffer)
    }

    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, setPlaying playing: Bool) {
        paused = !playing
    }

    func pictureInPictureControllerTimeRangeForPlayback(_ pictureInPictureController: AVPictureInPictureController) -> CMTimeRange {
        CMTimeRange(start: .zero, duration: .positiveInfinity)
    }

    func pictureInPictureControllerIsPlaybackPaused(_ pictureInPictureController: AVPictureInPictureController) -> Bool {
        paused
    }

    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, didTransitionToRenderSize newRenderSize: CMVideoDimensions) {}

    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, skipByInterval skipInterval: CMTime, completion: @escaping () -> Void) {
        completion()
    }

    func pictureInPictureControllerShouldProhibitBackgroundAudioPlayback(_ pictureInPictureController: AVPictureInPictureController) -> Bool {
        true
    }

    func pictureInPictureControllerDidStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        DispatchQueue.main.async { self.status = "PiP запущен. Теперь переключись в Standoff 2." }
    }

    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, failedToStartPictureInPictureWithError error: Error) {
        DispatchQueue.main.async { self.status = "Не удалось запустить PiP: \(error.localizedDescription)" }
    }
}
