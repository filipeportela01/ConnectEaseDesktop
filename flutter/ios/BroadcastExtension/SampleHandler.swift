// PROVA spike/ios-broadcast: transmite a tela do iPhone pelo servidor do ConnectEase (Rust).
// Sem App Group: a extensão tem ID e configuração próprios; ID, senha e memória chegam
// ao vendedor por notificação local.
import ReplayKit
import UserNotifications

class SampleHandler: RPBroadcastSampleHandler {
    private let fps: Double = 10
    private var started = false
    private var lastFrame: CFAbsoluteTime = 0
    private var lastReport: CFAbsoluteTime = 0
    private var bgra = [UInt8]()

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        notify("Compartilhamento iniciado", "Preparando o ID e a senha…")
    }

    override func broadcastFinished() {
        notify("Compartilhamento encerrado", "O analista não vê mais a tela.")
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video, let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let now = CFAbsoluteTimeGetCurrent()
        if now - lastFrame < 1.0 / fps { return }
        lastFrame = now

        guard let (width, height) = halfScaleBGRA(pixelBuffer) else { return }
        if !started {
            started = true
            let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].path
            let rc = connectease_broadcast_start(dir, Int32(width), Int32(height))
            if rc != 0 {
                notify("Falha ao iniciar", "connectease_broadcast_start devolveu \(rc)")
            }
            lastReport = now - 25 // primeiro aviso em ~5 s, quando o ID já foi registrado
        }
        bgra.withUnsafeBufferPointer { buf in
            connectease_broadcast_push_frame(buf.baseAddress, buf.count, Int32(width), Int32(height), Int32(width * 4))
        }
        if now - lastReport >= 30 {
            lastReport = now
            report()
        }
    }

    private func report() {
        var buf = [CChar](repeating: 0, count: 256)
        let n = connectease_broadcast_info(&buf, buf.count)
        let info = n > 0 ? String(cString: buf).split(separator: "\n").map(String.init) : []
        let id = info.first ?? "?"
        let senha = info.count > 1 ? info[1] : "?"
        notify("ID \(id) · senha \(senha)", String(format: "Memória da extensão: %.1f MB", footprintMB()))
    }

    // ReplayKit entrega NV12 (420v/420f) em tela cheia; sai BGRA na metade da resolução:
    // um Y a cada 2x2 casa exatamente com a amostra de croma, sem buffer intermediário.
    private func halfScaleBGRA(_ pb: CVPixelBuffer) -> (Int, Int)? {
        let format = CVPixelBufferGetPixelFormatType(pb)
        let fullRange = format == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        guard fullRange || format == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange else { return nil }
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
        guard let yBase = CVPixelBufferGetBaseAddressOfPlane(pb, 0),
              let uvBase = CVPixelBufferGetBaseAddressOfPlane(pb, 1) else { return nil }
        let w = CVPixelBufferGetWidthOfPlane(pb, 0) / 2
        let h = CVPixelBufferGetHeightOfPlane(pb, 0) / 2
        let yStride = CVPixelBufferGetBytesPerRowOfPlane(pb, 0)
        let uvStride = CVPixelBufferGetBytesPerRowOfPlane(pb, 1)
        if bgra.count != w * h * 4 { bgra = [UInt8](repeating: 0, count: w * h * 4) }
        let y0 = yBase.assumingMemoryBound(to: UInt8.self)
        let uv0 = uvBase.assumingMemoryBound(to: UInt8.self)
        bgra.withUnsafeMutableBufferPointer { out in
            guard let o = out.baseAddress else { return }
            for row in 0..<h {
                let yRow = y0 + (row * 2) * yStride
                let uvRow = uv0 + row * uvStride
                var p = o + row * w * 4
                for col in 0..<w {
                    var y = Int(yRow[col * 2])
                    let u = Int(uvRow[col * 2]) - 128
                    let v = Int(uvRow[col * 2 + 1]) - 128
                    if !fullRange { y = max(0, (y - 16) * 298 >> 8) }
                    let r = y + (359 * v >> 8)
                    let g = y - ((88 * u + 183 * v) >> 8)
                    let b = y + (454 * u >> 8)
                    p[0] = UInt8(clamping: b)
                    p[1] = UInt8(clamping: g)
                    p[2] = UInt8(clamping: r)
                    p[3] = 255
                    p += 4
                }
            }
        }
        return (w, h)
    }

    private func footprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return kr == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : -1
    }

    private func notify(_ title: String, _ body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(identifier: "connectease-broadcast", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
