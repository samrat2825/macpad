import Foundation

/// One finger on the trackpad. x, y are normalized 0...1 with y up. state 4 means touching.
struct Touch {
    let id: Int32
    let state: Int32
    let x: Float
    let y: Float
}

/// Bridge to the private MultitouchSupport framework. This is the only way to get absolute finger
/// positions on macOS, and the reason MacPad cannot be sold on the Mac App Store.
enum Multitouch {
    static var onFrame: (([Touch]) -> Void)?

    private struct MTPoint { var x: Float; var y: Float }
    private struct MTVector { var pos: MTPoint; var vel: MTPoint }
    private struct MTTouch {
        var frame: Int32; var timestamp: Double; var identifier: Int32; var state: Int32
        var fingerID: Int32; var handID: Int32; var normalized: MTVector; var size: Float
        var zero1: Int32; var angle: Float; var majorAxis: Float; var minorAxis: Float
        var absolute: MTVector; var zero2: (Int32, Int32); var zDensity: Float
    }
    private typealias Callback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32

    private static var devices: NSArray = []

    private static let mtCallback: Callback = { _, touches, n, _, _ in
        guard let touches else { return 0 }
        let frame = (0..<Int(n)).map { i -> Touch in
            let t = touches.load(fromByteOffset: i * MemoryLayout<MTTouch>.stride, as: MTTouch.self)
            return Touch(id: t.identifier, state: t.state, x: t.normalized.pos.x, y: t.normalized.pos.y)
        }
        DispatchQueue.main.async { onFrame?(frame) }
        return 0
    }

    static func start() {
        guard let h = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW),
              let create = dlsym(h, "MTDeviceCreateList"),
              let register = dlsym(h, "MTRegisterContactFrameCallback"),
              let begin = dlsym(h, "MTDeviceStart") else {
            NSLog("MacPad: MultitouchSupport not available"); return
        }
        let createList = unsafeBitCast(create, to: (@convention(c) () -> CFArray).self)
        let registerCallback = unsafeBitCast(register, to: (@convention(c) (UnsafeMutableRawPointer, Callback) -> Void).self)
        let startDevice = unsafeBitCast(begin, to: (@convention(c) (UnsafeMutableRawPointer, Int32) -> Void).self)

        devices = createList() as NSArray
        for d in devices {
            let p = Unmanaged.passUnretained(d as AnyObject).toOpaque()
            registerCallback(p, mtCallback)
            startDevice(p, 0)
        }
    }
}
