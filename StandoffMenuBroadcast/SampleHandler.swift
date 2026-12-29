import ReplayKit
import CoreImage
import CoreMedia
import UIKit

/// ReplayKit upload extension. The user explicitly starts/stops capture
/// through the iOS broadcast picker. Only video sample buffers are persisted.
final class SampleHandler: RPBroadcastSampleHandler {
    private let appGroup = "group.com.sdfsdgsdgsdf.standoffmenu"
    private let writeQueue = DispatchQueue(label: "com.sdfsdgsdgsdf.standoffmenu.frame-writer")
    private let imageContext = CIContext()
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
        guard let cgImage = imageContext.createCGImage(ciImage, from: ciImage.extent) else { return }
        let image = UIImage(cgImage: cgImage)
        guard let jpeg = image.jpegData(compressionQuality: 0.55),
              let directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) else { return }
        let destination = directory.appendingPathComponent("latest-frame.jpg")

        writeQueue.async {
            do {
                // Atomic replacement prevents the app from reading a half-written frame.
                try jpeg.write(to: destination, options: .atomic)
            } catch {
                // A later frame will retry; do not stop the broadcast for one failed write.
            }
        }
    }
}
