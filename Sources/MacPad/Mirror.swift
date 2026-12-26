import AVFoundation
import SwiftUI
import VideoToolbox

/// The front camera as a stream of images, running only while the pad shows the mirror.
/// Images, not a preview layer, so the pad can spin with the picture in it. Nothing is recorded.
@Observable final class Camera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private(set) var frame: CGImage?
    private(set) var problem: String?
    @ObservationIgnored private var wanted = false
    @ObservationIgnored private let session = AVCaptureSession()
    @ObservationIgnored private let queue = DispatchQueue(label: "com.macpad.camera")   // start and stop stay in order

    func start() {
        wanted = true
        problem = nil
        AVCaptureDevice.requestAccess(for: .video) { granted in
            DispatchQueue.main.async { [self] in
                guard wanted else { return }   // closed while macOS was still asking
                guard granted else { problem = "Allow MacPad under System Settings › Privacy & Security › Camera"; return }
                queue.async { [self] in
                    if configure() { session.startRunning() } else { DispatchQueue.main.async { self.problem = "No camera found" } }
                }
            }
        }
    }

    func stop() {
        wanted = false
        frame = nil
        queue.async { [self] in if session.isRunning { session.stopRunning() } }
    }

    private func configure() -> Bool {
        if !session.inputs.isEmpty { return true }
        guard let device = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return false }
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: DispatchQueue(label: "com.macpad.camera.frames"))
        guard session.canAddOutput(output) else { return false }
        session.addInput(input)
        session.addOutput(output)
        return true
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let buffer = CMSampleBufferGetImageBuffer(sample) else { return }
        var image: CGImage?
        VTCreateCGImageFromCVPixelBuffer(buffer, options: nil, imageOut: &image)
        DispatchQueue.main.async { [self] in if wanted { frame = image } }
    }
}

struct MirrorView: View {
    var camera: Camera

    var body: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
            if let frame = camera.frame {
                Color.clear.overlay(Image(decorative: frame, scale: 1).resizable().scaledToFill().scaleEffect(x: -1))   // as in a mirror
                    .clipped()
            } else {
                VStack(spacing: 10) {
                    if camera.problem == nil {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "camera").font(.title2)
                    }
                    Text(camera.problem ?? "Starting camera…")
                        .font(.callout).multilineTextAlignment(.center)
                }
                .foregroundStyle(.secondary)
                .padding(24)
            }
        }
        .overlay(alignment: .bottom) {
            Label("Tap to close", systemImage: "xmark.circle")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.primary)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(.regularMaterial, in: Capsule())
                .padding(10)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: PadAppearance.radius, style: .continuous))
        .contentShape(Rectangle())
    }
}
