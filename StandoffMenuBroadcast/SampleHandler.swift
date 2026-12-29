import ReplayKit
import CoreImage
import CoreMedia
import UIKit

/// ReplayKit upload extension. The user explicitly starts/stops capture
/// through the iOS broadcast picker. Only video sample buffers are persisted.
final class SampleHandler: RPBroadcastSampleHandler {
    private let appGroup = "group.com.sdfsdgsdgsdf.standoffmenu"
    private let writeQueue = DispatchQueue(label: "com.sdfsdgsdgsdf.standoffmenu.frame-writer")
    private var lastWrite = Date.distantPast

    override func broadcastStarted(withSetupInfo setupInfo: [String : NSObject]?) {
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil else {
            finishBroadcastWithError(NSError(domain: "StandoffMenu", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "App Group is not configured for this build."
            ]))
            return
        }
    }

    override func broadcastPaused() {}
    override func broadcastResumed() {}
    override func broadcastFinished() {}

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video,
              Date().timeIntervalSince(lastWrite) >= 0.5,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastWrite = Date()

        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return }
        let image = UIImage(cgImage: cgImage)
        guard let jpeg = image.jpegData(compressionQuality: 0.55),
              let directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) else { return }
        let destination = directory.appendingPathComponent("latest-frame.jpg")

        writeQueue.async {
            let temporary = directory.appendingPathComponent("latest-frame.tmp")
            do {
                try jpeg.write(to: temporary, options: .atomic)
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.moveItem(at: temporary, to: destination)
            } catch {
                try? FileManager.default.removeItem(at: temporary)
            }
        }
    }
}
