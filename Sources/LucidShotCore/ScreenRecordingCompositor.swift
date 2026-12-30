import Foundation
import CoreGraphics
import CoreImage
import CoreVideo
import CoreMedia
@preconcurrency import AVFoundation

public enum RecordingCompositorError: LocalizedError {
    case writerSetupFailed(String)
    case pixelBufferCreationFailed
    case noVideoFrames
    case exportFailed(String)

    public var errorDescription: String? {
        switch self {
        case .writerSetupFailed(let msg): return L10n.tr("Failed to initialize video encoder: {message}", ["message": msg])
        case .pixelBufferCreationFailed: return L10n.tr("Failed to allocate video pixel buffer.")
        case .noVideoFrames: return L10n.tr("No video frames available to compose.")
        case .exportFailed(let msg): return L10n.tr("Video export failed: {message}", ["message": msg])
        }
    }
}

/// R3 屏幕录制视频合成器（磨砂渐变衬底 + 自动缩放裁剪 + 单份高清矢量指针/点击波纹 + H.264 + AAC 48kHz 静音兜底）
public final class ScreenRecordingCompositor: @unchecked Sendable {
    private let trajectoryEngine: ZoomTrajectoryEngine

    public init(trajectoryEngine: ZoomTrajectoryEngine = ZoomTrajectoryEngine()) {
        self.trajectoryEngine = trajectoryEngine
    }

    /// 渲染单帧合成图像（可用于预览、抽帧或逐帧写入 AVAssetWriter）
    public func renderCompositeFrame(
        sourceImage: CGImage,
        frameState: ZoomFrameState,
        options: RecordingCompositionOptions
    ) -> CGImage? {
        let outW = RecordingCompositionOptions.makeEven(max(64, options.outputWidth))
        let outH = RecordingCompositionOptions.makeEven(max(64, options.outputHeight))
        let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

        guard let ctx = CGContext(
            data: nil,
            width: outW,
            height: outH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        drawComposite(
            sourceImage: sourceImage,
            frameState: frameState,
            options: options,
            in: ctx,
            canvasSize: CGSize(width: outW, height: outH)
        )
        return ctx.makeImage()
    }

    public func drawComposite(
        sourceImage: CGImage,
        frameState: ZoomFrameState,
        options: RecordingCompositionOptions,
        in ctx: CGContext,
        canvasSize: CGSize
    ) {
        // 1. 衬底渐变背景
        BeautifyCore.drawBackdrop(in: ctx, size: canvasSize, preset: options.backdropPreset)

        // 2. 从源图裁剪当前缩放视口（normalizedViewport 原点在左上角）
        let srcW = CGFloat(sourceImage.width)
        let srcH = CGFloat(sourceImage.height)
        let vp = frameState.normalizedViewport
        let cropRect = CGRect(
            x: max(0, min(srcW - 2, vp.minX * srcW)),
            y: max(0, min(srcH - 2, vp.minY * srcH)),
            width: max(2, min(srcW, vp.width * srcW)),
            height: max(2, min(srcH, vp.height * srcH))
        ).integral

        let croppedCG = sourceImage.cropping(to: cropRect) ?? sourceImage

        // 3. 计算画布中居中的卡片矩形
        let pad = max(0, options.padding)
        let availW = max(32, canvasSize.width - pad * 2)
        let availH = max(32, canvasSize.height - pad * 2)
        let contentAspect = CGFloat(croppedCG.width) / max(1.0, CGFloat(croppedCG.height))
        var cardW = availW
        var cardH = cardW / contentAspect
        if cardH > availH {
            cardH = availH
            cardW = cardH * contentAspect
        }
        let cardRect = CGRect(
            x: (canvasSize.width - cardW) * 0.5,
            y: (canvasSize.height - cardH) * 0.5,
            width: cardW,
            height: cardH
        )
        let radius = min(options.cornerRadius, min(cardW, cardH) * 0.22)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: radius, cornerHeight: radius, transform: nil)

        // 4. 立体投影
        if options.shadowStrength > 0.01 {
            let alpha = min(0.45, 0.28 * options.shadowStrength)
            let blur = 30.0 * options.shadowStrength
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: 0, height: -12 * options.shadowStrength),
                blur: blur,
                color: CGColor(srgbRed: 0.04, green: 0.07, blue: 0.14, alpha: alpha)
            )
            ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
            ctx.addPath(cardPath)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // 5. 圆角裁剪 + 高清视频画面 + 点击波纹 + 单份矢量光标
        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.clip()

        ctx.interpolationQuality = .high
        ctx.draw(croppedCG, in: cardRect)

        // 点击波纹（坐标从归一化全屏映射到当前缩放视口卡片）
        if options.showClickRipples, let ripple = frameState.activeClickRipple {
            if let mapped = mapNormalizedPointToCard(ripple.point, viewport: vp, cardRect: cardRect) {
                let p = max(0, min(1, ripple.progress))
                let ringRadius = 10 + p * 34
                let alpha = (1.0 - p) * 0.65
                ctx.saveGState()
                ctx.setStrokeColor(CGColor(srgbRed: 0.18, green: 0.49, blue: 0.97, alpha: alpha))
                ctx.setLineWidth(max(1.5, 3.2 * (1.0 - p * 0.6)))
                ctx.strokeEllipse(in: CGRect(
                    x: mapped.x - ringRadius,
                    y: mapped.y - ringRadius,
                    width: ringRadius * 2,
                    height: ringRadius * 2
                ))
                ctx.restoreGState()
            }
        }

        // 单份高清矢量鼠标指针（仅当 showsCursor = false 录屏时由合成器绘制，彻底避免双光标重影）
        if options.showCursor, let cursorNorm = frameState.cursorPoint {
            if let mapped = mapNormalizedPointToCard(cursorNorm, viewport: vp, cardRect: cardRect) {
                drawCrispCursor(at: mapped, in: ctx, scale: max(0.85, min(1.5, cardW / 1280.0)))
            }
        }

        ctx.restoreGState()

        // 6. 微妙外玻璃描边
        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.setStrokeColor(CGColor(
            srgbRed: 1,
            green: 1,
            blue: 1,
            alpha: options.backdropPreset == .obsidianSlate ? 0.18 : 0.65
        ))
        ctx.setLineWidth(1.2)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private func mapNormalizedPointToCard(
        _ normalized: CGPoint,
        viewport: CGRect,
        cardRect: CGRect
    ) -> CGPoint? {
        let rx = (normalized.x - viewport.minX) / max(0.0001, viewport.width)
        let ry = (normalized.y - viewport.minY) / max(0.0001, viewport.height)
        guard rx >= -0.05, rx <= 1.05, ry >= -0.05, ry <= 1.05 else { return nil }
        return CGPoint(
            x: cardRect.minX + rx * cardRect.width,
            y: cardRect.maxY - ry * cardRect.height
        )
    }

    private func drawCrispCursor(at tip: CGPoint, in ctx: CGContext, scale: CGFloat) {
        let s = 20.0 * scale
        let path = CGMutablePath()
        path.move(to: tip)
        path.addLine(to: CGPoint(x: tip.x, y: tip.y - s))
        path.addLine(to: CGPoint(x: tip.x + s * 0.28, y: tip.y - s * 0.74))
        path.addLine(to: CGPoint(x: tip.x + s * 0.48, y: tip.y - s * 1.12))
        path.addLine(to: CGPoint(x: tip.x + s * 0.64, y: tip.y - s * 1.05))
        path.addLine(to: CGPoint(x: tip.x + s * 0.44, y: tip.y - s * 0.68))
        path.addLine(to: CGPoint(x: tip.x + s * 0.76, y: tip.y - s * 0.68))
        path.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -2 * scale),
            blur: 5 * scale,
            color: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.35)
        )
        ctx.setFillColor(CGColor(srgbRed: 0.06, green: 0.08, blue: 0.12, alpha: 1))
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.98))
        ctx.setLineWidth(1.8 * scale)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 导出 MP4（使用官方 requestMediaDataWhenReady 双队列拉取驱动，零轮询/零缓冲死锁）

    public func exportMP4(
        frames: [(image: CGImage, time: TimeInterval)],
        metadata: RecordingSessionMetadata,
        options: RecordingCompositionOptions,
        outputURL: URL
    ) async throws {
        guard !frames.isEmpty else { throw RecordingCompositorError.noVideoFrames }
        let outW = RecordingCompositionOptions.makeEven(max(64, options.outputWidth))
        let outH = RecordingCompositionOptions.makeEven(max(64, options.outputHeight))
        let fps = max(10, min(60, options.fps))

        try? FileManager.default.removeItem(at: outputURL)
        try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        let writer: AVAssetWriter
        do {
            writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
        } catch {
            throw RecordingCompositorError.writerSetupFailed(error.localizedDescription)
        }

        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: outW,
            AVVideoHeightKey: outH,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: max(2_500_000, outW * outH * 4),
                AVVideoExpectedSourceFrameRateKey: fps,
                AVVideoMaxKeyFrameIntervalKey: fps,
                AVVideoAllowFrameReorderingKey: false,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ]
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        videoInput.expectsMediaDataInRealTime = false

        let pixelAttrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
            kCVPixelBufferWidthKey as String: outW,
            kCVPixelBufferHeightKey as String: outH,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
        ]
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: videoInput,
            sourcePixelBufferAttributes: pixelAttrs
        )

        let audioSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 48_000,
            AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: 128_000
        ]
        let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
        audioInput.expectsMediaDataInRealTime = false

        guard writer.canAdd(videoInput), writer.canAdd(audioInput) else {
            throw RecordingCompositorError.writerSetupFailed(L10n.tr("Unable to attach video or audio writer inputs"))
        }
        writer.add(videoInput)
        writer.add(audioInput)

        guard writer.startWriting() else {
            throw RecordingCompositorError.writerSetupFailed(writer.error?.localizedDescription ?? "startWriting failed")
        }
        writer.startSession(atSourceTime: .zero)

        let allClicks = (metadata.clicks + options.extraZoomClicks).sorted { $0.time < $1.time }
        let segments = trajectoryEngine.buildSegments(
            clicks: allClicks,
            targetScale: options.zoomScale,
            totalDuration: max(0.2, metadata.durationSeconds)
        )
        let trimStart = max(0.0, options.trimStartSeconds)
        let trimEnd = options.trimEndSeconds.map { max(trimStart + 0.25, min(metadata.durationSeconds, $0)) } ?? metadata.durationSeconds
        let speed = max(0.5, min(3.0, options.playbackSpeed))
        let filteredFrames = frames.filter { $0.time >= trimStart - 0.001 && $0.time <= trimEnd + 0.001 }
        let activeFrames = filteredFrames.isEmpty ? frames : filteredFrames
        let totalDuration = max(0.3, (trimEnd - trimStart) / speed)
        let silentGen = SilentAudioGenerator()
        let totalAudioFrames = max(1024, Int(ceil(totalDuration * silentGen.sampleRate)))

        let box = WriterBox(
            writer: writer,
            videoInput: videoInput,
            audioInput: audioInput,
            adaptor: adaptor
        )

        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            let group = DispatchGroup()
            let vQueue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.compositor.video", qos: .userInitiated)
            let aQueue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.compositor.audio", qos: .userInitiated)

            var frameIdx = 0
            var videoDone = false
            var audioOffset = 0
            var audioDone = false
            var lastOutPTS: Double = -1.0

            group.enter()
            box.videoInput.requestMediaDataWhenReady(on: vQueue) { [self] in
                guard !videoDone else { return }
                while box.videoInput.isReadyForMoreMediaData && frameIdx < activeFrames.count {
                    autoreleasepool {
                        let frame = activeFrames[frameIdx]
                        let state = self.trajectoryEngine.evaluate(
                            at: frame.time,
                            segments: segments,
                            cursorSamples: metadata.cursorSamples,
                            clicks: allClicks,
                            autoZoomEnabled: options.autoZoomEnabled
                        )
                        if let pb = try? self.makePixelBuffer(pool: box.adaptor?.pixelBufferPool, width: outW, height: outH) {
                            CVPixelBufferLockBaseAddress(pb, [])
                            if let base = CVPixelBufferGetBaseAddress(pb) {
                                let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
                                if let ctx = CGContext(
                                    data: base,
                                    width: outW,
                                    height: outH,
                                    bitsPerComponent: 8,
                                    bytesPerRow: CVPixelBufferGetBytesPerRow(pb),
                                    space: cs,
                                    bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
                                ) {
                                    self.drawComposite(
                                        sourceImage: frame.image,
                                        frameState: state,
                                        options: options,
                                        in: ctx,
                                        canvasSize: CGSize(width: outW, height: outH)
                                    )
                                }
                            }
                            CVPixelBufferUnlockBaseAddress(pb, [])
                            let rawOutSec = max(0.0, (frame.time - trimStart) / speed)
                            let safeOutSec = max(lastOutPTS + 0.002, rawOutSec)
                            lastOutPTS = safeOutSec
                            let pts = CMTime(seconds: safeOutSec, preferredTimescale: 600)
                            box.adaptor?.append(pb, withPresentationTime: pts)
                        }
                        frameIdx += 1
                    }
                }
                if frameIdx >= activeFrames.count && !videoDone {
                    videoDone = true
                    box.videoInput.markAsFinished()
                    group.leave()
                }
            }

            group.enter()
            box.audioInput.requestMediaDataWhenReady(on: aQueue) {
                guard !audioDone else { return }
                while box.audioInput.isReadyForMoreMediaData && audioOffset < totalAudioFrames {
                    let count = min(silentGen.framesPerChunk, totalAudioFrames - audioOffset)
                    if let sb = silentGen.makeSampleBuffer(offsetFrames: audioOffset, count: count, startTime: .zero) {
                        if !box.audioInput.append(sb) {
                            break
                        }
                    }
                    audioOffset += count
                }
                if audioOffset >= totalAudioFrames && !audioDone {
                    audioDone = true
                    box.audioInput.markAsFinished()
                    group.leave()
                }
            }

            group.notify(queue: DispatchQueue.global(qos: .userInitiated)) {
                box.writer.finishWriting {
                    if box.writer.status == .failed {
                        cont.resume(throwing: RecordingCompositorError.exportFailed(box.writer.error?.localizedDescription ?? L10n.tr("Unknown write error")))
                    } else {
                        cont.resume()
                    }
                }
            }
        }
    }

    /// 对已录制的原始 MP4 重新应用缩放、背景衬底、圆角、光标与 FPS 导出成最终成片（保留并重新封装原音轨或静音兜底）
    public func recomposeVideo(
        rawVideoURL: URL,
        metadata: RecordingSessionMetadata,
        options: RecordingCompositionOptions,
        outputURL: URL
    ) async throws {
        let asset = AVURLAsset(url: rawVideoURL)
        let videoTracks = try await asset.loadTracks(withMediaType: .video)
        guard let videoTrack = videoTracks.first else {
            throw RecordingCompositorError.noVideoFrames
        }
        let duration = try await asset.load(.duration)
        let totalSeconds = max(0.2, CMTimeGetSeconds(duration))

        let reader = try AVAssetReader(asset: asset)
        let videoReaderSettings: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)
        ]
        let videoOutput = AVAssetReaderTrackOutput(track: videoTrack, outputSettings: videoReaderSettings)
        videoOutput.alwaysCopiesSampleData = false
        reader.add(videoOutput)

        let audioTracks = try await asset.loadTracks(withMediaType: .audio)
        var audioOutput: AVAssetReaderOutput?
        if !audioTracks.isEmpty {
            let audioSettingsRead: [String: Any] = [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: 48_000,
                AVNumberOfChannelsKey: 2,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false,
                AVLinearPCMIsNonInterleaved: false
            ]
            let ao = AVAssetReaderAudioMixOutput(audioTracks: audioTracks, audioSettings: audioSettingsRead)
            ao.alwaysCopiesSampleData = false
            if reader.canAdd(ao) {
                reader.add(ao)
                audioOutput = ao
            }
        }

        let outW = RecordingCompositionOptions.makeEven(max(64, options.outputWidth))
        let outH = RecordingCompositionOptions.makeEven(max(64, options.outputHeight))
        let fps = max(10, min(60, options.fps))

        try? FileManager.default.removeItem(at: outputURL)
        try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: outW,
            AVVideoHeightKey: outH,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: max(2_500_000, outW * outH * 4),
                AVVideoExpectedSourceFrameRateKey: fps,
                AVVideoMaxKeyFrameIntervalKey: fps,
                AVVideoAllowFrameReorderingKey: false,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ]
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        videoInput.expectsMediaDataInRealTime = false

        let pixelAttrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
            kCVPixelBufferWidthKey as String: outW,
            kCVPixelBufferHeightKey as String: outH,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
        ]
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: videoInput,
            sourcePixelBufferAttributes: pixelAttrs
        )

        let audioSettingsWrite: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 48_000,
            AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: 128_000
        ]
        let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettingsWrite)
        audioInput.expectsMediaDataInRealTime = false

        guard writer.canAdd(videoInput), writer.canAdd(audioInput) else {
            throw RecordingCompositorError.writerSetupFailed(L10n.tr("Unable to create output track"))
        }
        writer.add(videoInput)
        writer.add(audioInput)

        guard reader.startReading(), writer.startWriting() else {
            throw RecordingCompositorError.writerSetupFailed(writer.error?.localizedDescription ?? reader.error?.localizedDescription ?? "start failed")
        }
        writer.startSession(atSourceTime: .zero)

        let allClicks = (metadata.clicks + options.extraZoomClicks).sorted { $0.time < $1.time }
        let segments = trajectoryEngine.buildSegments(
            clicks: allClicks,
            targetScale: options.zoomScale,
            totalDuration: totalSeconds
        )
        let trimStart = max(0.0, min(max(0.0, totalSeconds - 0.2), options.trimStartSeconds))
        let trimEnd = options.trimEndSeconds.map { max(trimStart + 0.25, min(totalSeconds, $0)) } ?? totalSeconds
        let speed = max(0.5, min(3.0, options.playbackSpeed))
        let speedChanged = abs(speed - 1.0) > 0.01
        let trimChanged = trimStart > 0.01 || trimEnd < totalSeconds - 0.01
        let outputDuration = max(0.3, (trimEnd - trimStart) / speed)

        let ciContext = CIContext(options: [.useSoftwareRenderer: false])
        let frameInterval = 1.0 / Double(fps)
        let silentGen = SilentAudioGenerator()
        let totalSilentFrames = max(1024, Int(ceil(outputDuration * silentGen.sampleRate)))

        let box = WriterBox(
            writer: writer,
            videoInput: videoInput,
            audioInput: audioInput,
            adaptor: adaptor,
            reader: reader,
            videoOutput: videoOutput,
            audioOutput: audioOutput
        )

        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            let group = DispatchGroup()
            let vQueue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.recompose.video", qos: .userInitiated)
            let aQueue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.recompose.audio", qos: .userInitiated)

            var nextExpectedTime = trimStart
            var lastOutPTS = -1.0
            var lastCG: CGImage?
            var appendedAnyVideo = false
            var videoDone = false
            var audioDone = false
            var appendedRealAudio = false
            var silentOffset = 0

            group.enter()
            box.videoInput.requestMediaDataWhenReady(on: vQueue) { [self] in
                guard !videoDone, let vOut = box.videoOutput, let vAdaptor = box.adaptor else { return }
                while box.videoInput.isReadyForMoreMediaData {
                    var exhausted = false
                    autoreleasepool {
                        guard let sample = vOut.copyNextSampleBuffer() else {
                            exhausted = true
                            return
                        }
                        let pts = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample))
                        if pts < trimStart - 0.001 {
                            if let imgBuf = CMSampleBufferGetImageBuffer(sample) {
                                let ci = CIImage(cvImageBuffer: imgBuf)
                                if let cg = ciContext.createCGImage(ci, from: ci.extent) {
                                    lastCG = cg
                                }
                            }
                            return
                        }
                        if pts > trimEnd + 0.001 {
                            exhausted = true
                            return
                        }
                        guard let imgBuf = CMSampleBufferGetImageBuffer(sample) else { return }
                        let ci = CIImage(cvImageBuffer: imgBuf)
                        guard let cg = ciContext.createCGImage(ci, from: ci.extent) else { return }

                        while nextExpectedTime + frameInterval * 0.5 < pts,
                              nextExpectedTime <= trimEnd + 0.001,
                              let prevCG = lastCG,
                              box.videoInput.isReadyForMoreMediaData {
                            let rawOut = max(0.0, (nextExpectedTime - trimStart) / speed)
                            let safeOut = max(lastOutPTS + 0.002, rawOut)
                            lastOutPTS = safeOut
                            _ = try? self.appendCompositedFrame(
                                cg: prevCG,
                                sourceTime: nextExpectedTime,
                                presentationTime: safeOut,
                                segments: segments,
                                allClicks: allClicks,
                                metadata: metadata,
                                options: options,
                                adaptor: vAdaptor,
                                width: outW,
                                height: outH
                            )
                            appendedAnyVideo = true
                            nextExpectedTime += frameInterval
                        }

                        if box.videoInput.isReadyForMoreMediaData {
                            let rawOut = max(0.0, (pts - trimStart) / speed)
                            let safeOut = max(lastOutPTS + 0.002, rawOut)
                            lastOutPTS = safeOut
                            _ = try? self.appendCompositedFrame(
                                cg: cg,
                                sourceTime: pts,
                                presentationTime: safeOut,
                                segments: segments,
                                allClicks: allClicks,
                                metadata: metadata,
                                options: options,
                                adaptor: vAdaptor,
                                width: outW,
                                height: outH
                            )
                            appendedAnyVideo = true
                            lastCG = cg
                            nextExpectedTime = max(nextExpectedTime, pts + frameInterval)
                        }
                    }
                    if exhausted {
                        videoDone = true
                        box.videoInput.markAsFinished()
                        group.leave()
                        break
                    }
                }
            }

            group.enter()
            box.audioInput.requestMediaDataWhenReady(on: aQueue) {
                guard !audioDone else { return }
                while box.audioInput.isReadyForMoreMediaData {
                    if let ao = box.audioOutput, !speedChanged && !trimChanged {
                        if let aSample = ao.copyNextSampleBuffer() {
                            if box.audioInput.append(aSample) {
                                appendedRealAudio = true
                            }
                            continue
                        }
                        // 如果源视频声道完全为空，退回写入静音轨
                        if !appendedRealAudio && silentOffset < totalSilentFrames {
                            let count = min(silentGen.framesPerChunk, totalSilentFrames - silentOffset)
                            if let sb = silentGen.makeSampleBuffer(offsetFrames: silentOffset, count: count, startTime: .zero) {
                                _ = box.audioInput.append(sb)
                            }
                            silentOffset += count
                            continue
                        }
                        audioDone = true
                        box.audioInput.markAsFinished()
                        group.leave()
                        break
                    } else if let ao = box.audioOutput, !speedChanged && trimChanged {
                        if let aSample = ao.copyNextSampleBuffer() {
                            let pts = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(aSample))
                            if pts < trimStart - 0.005 { continue }
                            if pts <= trimEnd + 0.005 {
                                let shifted = Self.shiftAudioSampleBuffer(aSample, byOffsetSeconds: -trimStart)
                                if let shifted, box.audioInput.append(shifted) {
                                    appendedRealAudio = true
                                }
                                continue
                            }
                        }
                        if !appendedRealAudio && silentOffset < totalSilentFrames {
                            let count = min(silentGen.framesPerChunk, totalSilentFrames - silentOffset)
                            if let sb = silentGen.makeSampleBuffer(offsetFrames: silentOffset, count: count, startTime: .zero) {
                                _ = box.audioInput.append(sb)
                            }
                            silentOffset += count
                            continue
                        }
                        audioDone = true
                        box.audioInput.markAsFinished()
                        group.leave()
                        break
                    } else {
                        if silentOffset < totalSilentFrames {
                            let count = min(silentGen.framesPerChunk, totalSilentFrames - silentOffset)
                            if let sb = silentGen.makeSampleBuffer(offsetFrames: silentOffset, count: count, startTime: .zero) {
                                _ = box.audioInput.append(sb)
                            }
                            silentOffset += count
                        } else {
                            audioDone = true
                            box.audioInput.markAsFinished()
                            group.leave()
                            break
                        }
                    }
                }
            }

            group.notify(queue: DispatchQueue.global(qos: .userInitiated)) {
                if !appendedAnyVideo {
                    box.writer.cancelWriting()
                    cont.resume(throwing: RecordingCompositorError.noVideoFrames)
                    return
                }
                box.writer.finishWriting {
                    if box.writer.status == .failed {
                        cont.resume(throwing: RecordingCompositorError.exportFailed(box.writer.error?.localizedDescription ?? L10n.tr("Export Failed")))
                    } else {
                        cont.resume()
                    }
                }
            }
        }
    }

    private static func shiftAudioSampleBuffer(_ sample: CMSampleBuffer, byOffsetSeconds offset: Double) -> CMSampleBuffer? {
        var count: CMItemCount = 0
        guard CMSampleBufferGetSampleTimingInfoArray(sample, entryCount: 0, arrayToFill: nil, entriesNeededOut: &count) == noErr,
              count > 0 else { return nil }
        var timings = Array(repeating: CMSampleTimingInfo(), count: count)
        guard CMSampleBufferGetSampleTimingInfoArray(sample, entryCount: count, arrayToFill: &timings, entriesNeededOut: &count) == noErr else {
            return nil
        }
        let delta = CMTime(seconds: offset, preferredTimescale: 48_000)
        for i in 0..<timings.count {
            let shiftedPts = CMTimeAdd(timings[i].presentationTimeStamp, delta)
            timings[i].presentationTimeStamp = CMTimeCompare(shiftedPts, .zero) < 0 ? .zero : shiftedPts
            if timings[i].decodeTimeStamp.isValid {
                let shiftedDts = CMTimeAdd(timings[i].decodeTimeStamp, delta)
                timings[i].decodeTimeStamp = CMTimeCompare(shiftedDts, .zero) < 0 ? .zero : shiftedDts
            }
        }
        var out: CMSampleBuffer?
        let status = CMSampleBufferCreateCopyWithNewTiming(
            allocator: kCFAllocatorDefault,
            sampleBuffer: sample,
            sampleTimingEntryCount: count,
            sampleTimingArray: &timings,
            sampleBufferOut: &out
        )
        return status == noErr ? out : nil
    }

    @discardableResult
    private func appendCompositedFrame(
        cg: CGImage,
        sourceTime: TimeInterval,
        presentationTime: TimeInterval,
        segments: [ZoomSegment],
        allClicks: [RecordedMouseClick],
        metadata: RecordingSessionMetadata,
        options: RecordingCompositionOptions,
        adaptor: AVAssetWriterInputPixelBufferAdaptor,
        width: Int,
        height: Int
    ) throws -> Bool {
        let state = trajectoryEngine.evaluate(
            at: sourceTime,
            segments: segments,
            cursorSamples: metadata.cursorSamples,
            clicks: allClicks,
            autoZoomEnabled: options.autoZoomEnabled
        )
        let pb = try makePixelBuffer(pool: adaptor.pixelBufferPool, width: width, height: height)
        CVPixelBufferLockBaseAddress(pb, [])
        if let base = CVPixelBufferGetBaseAddress(pb) {
            let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
            if let ctx = CGContext(
                data: base,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: CVPixelBufferGetBytesPerRow(pb),
                space: cs,
                bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
            ) {
                drawComposite(
                    sourceImage: cg,
                    frameState: state,
                    options: options,
                    in: ctx,
                    canvasSize: CGSize(width: width, height: height)
                )
            }
        }
        CVPixelBufferUnlockBaseAddress(pb, [])
        let pts = CMTime(seconds: presentationTime, preferredTimescale: 600)
        return adaptor.append(pb, withPresentationTime: pts)
    }

    private func makePixelBuffer(pool: CVPixelBufferPool?, width: Int, height: Int) throws -> CVPixelBuffer {
        var pb: CVPixelBuffer?
        if let pool {
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pb)
        }
        if pb == nil {
            let attrs: [String: Any] = [
                kCVPixelBufferCGImageCompatibilityKey as String: true,
                kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
            ]
            CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_32BGRA, attrs as CFDictionary, &pb)
        }
        guard let result = pb else {
            throw RecordingCompositorError.pixelBufferCreationFailed
        }
        return result
    }

    /// 构造并追加指定时长的 48kHz Stereo 静音 PCM CMSampleBuffer（供实时录屏结束兜底调用）
    public func appendSilentAudio(
        to audioInput: AVAssetWriterInput,
        totalDuration: TimeInterval,
        startTime: CMTime = .zero
    ) async throws {
        let gen = SilentAudioGenerator()
        let totalFrames = max(1024, Int(ceil(totalDuration * gen.sampleRate)))
        var offset = 0
        while offset < totalFrames {
            let count = min(gen.framesPerChunk, totalFrames - offset)
            if let sb = gen.makeSampleBuffer(offsetFrames: offset, count: count, startTime: startTime) {
                while !audioInput.isReadyForMoreMediaData {
                    try await Task.sleep(nanoseconds: 2_000_000)
                }
                audioInput.append(sb)
            }
            offset += count
        }
    }

    private final class WriterBox: @unchecked Sendable {
        let writer: AVAssetWriter
        let videoInput: AVAssetWriterInput
        let audioInput: AVAssetWriterInput
        let adaptor: AVAssetWriterInputPixelBufferAdaptor?
        let reader: AVAssetReader?
        let videoOutput: AVAssetReaderTrackOutput?
        let audioOutput: AVAssetReaderOutput?

        init(
            writer: AVAssetWriter,
            videoInput: AVAssetWriterInput,
            audioInput: AVAssetWriterInput,
            adaptor: AVAssetWriterInputPixelBufferAdaptor? = nil,
            reader: AVAssetReader? = nil,
            videoOutput: AVAssetReaderTrackOutput? = nil,
            audioOutput: AVAssetReaderOutput? = nil
        ) {
            self.writer = writer
            self.videoInput = videoInput
            self.audioInput = audioInput
            self.adaptor = adaptor
            self.reader = reader
            self.videoOutput = videoOutput
            self.audioOutput = audioOutput
        }
    }

    private struct SilentAudioGenerator: @unchecked Sendable {
        let sampleRate: Double = 48_000.0
        let channels: Int = 2
        let framesPerChunk: Int = 1024
        private let formatDescription: CMAudioFormatDescription?

        init() {
            var asbd = AudioStreamBasicDescription(
                mSampleRate: sampleRate,
                mFormatID: kAudioFormatLinearPCM,
                mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
                mBytesPerPacket: UInt32(channels * 2),
                mFramesPerPacket: 1,
                mBytesPerFrame: UInt32(channels * 2),
                mChannelsPerFrame: UInt32(channels),
                mBitsPerChannel: 16,
                mReserved: 0
            )
            var desc: CMAudioFormatDescription?
            let status = CMAudioFormatDescriptionCreate(
                allocator: kCFAllocatorDefault,
                asbd: &asbd,
                layoutSize: 0,
                layout: nil,
                magicCookieSize: 0,
                magicCookie: nil,
                extensions: nil,
                formatDescriptionOut: &desc
            )
            self.formatDescription = (status == noErr) ? desc : nil
        }

        func makeSampleBuffer(offsetFrames: Int, count: Int, startTime: CMTime) -> CMSampleBuffer? {
            guard let fmt = formatDescription, count > 0 else { return nil }
            let byteCount = count * channels * 2
            var blockBuffer: CMBlockBuffer?
            CMBlockBufferCreateWithMemoryBlock(
                allocator: kCFAllocatorDefault,
                memoryBlock: nil,
                blockLength: byteCount,
                blockAllocator: kCFAllocatorDefault,
                customBlockSource: nil,
                offsetToData: 0,
                dataLength: byteCount,
                flags: 0,
                blockBufferOut: &blockBuffer
            )
            guard let bb = blockBuffer else { return nil }
            CMBlockBufferFillDataBytes(with: 0, blockBuffer: bb, offsetIntoDestination: 0, dataLength: byteCount)
            let relPTS = CMTime(value: CMTimeValue(offsetFrames), timescale: CMTimeScale(sampleRate))
            let pts: CMTime
            if startTime == .zero || startTime.timescale <= 1 {
                pts = relPTS
            } else {
                pts = CMTimeAdd(
                    CMTimeConvertScale(startTime, timescale: CMTimeScale(sampleRate), method: .default),
                    relPTS
                )
            }
            var sampleBuffer: CMSampleBuffer?
            CMAudioSampleBufferCreateReadyWithPacketDescriptions(
                allocator: kCFAllocatorDefault,
                dataBuffer: bb,
                formatDescription: fmt,
                sampleCount: count,
                presentationTimeStamp: pts,
                packetDescriptions: nil,
                sampleBufferOut: &sampleBuffer
            )
            return sampleBuffer
        }
    }

    /// 生成演示/测试用的合成高分桌面截图序列（带鼠标移动和点击，用于测试及预览快照）
    public static func makeDemoFrames(
        width: Int = 1280,
        height: Int = 720,
        duration: TimeInterval = 2.0,
        fps: Int = 15
    ) -> (frames: [(CGImage, TimeInterval)], metadata: RecordingSessionMetadata) {
        let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        var frames: [(CGImage, TimeInterval)] = []
        let total = max(4, Int(round(duration * Double(fps))))

        let cursorSamples: [RecordedCursorSample] = [
            RecordedCursorSample(time: 0.0, normalizedPoint: CGPoint(x: 0.25, y: 0.35)),
            RecordedCursorSample(time: 0.5, normalizedPoint: CGPoint(x: 0.58, y: 0.44)),
            RecordedCursorSample(time: 1.0, normalizedPoint: CGPoint(x: 0.66, y: 0.52)),
            RecordedCursorSample(time: duration, normalizedPoint: CGPoint(x: 0.72, y: 0.58))
        ]
        let clicks: [RecordedMouseClick] = [
            RecordedMouseClick(time: 0.65, normalizedPoint: CGPoint(x: 0.62, y: 0.48))
        ]

        for i in 0..<total {
            let t = Double(i) / Double(fps)
            let progress = CGFloat(i) / CGFloat(max(1, total - 1))
            let clicked = t >= 0.50
            if let ctx = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: cs,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) {
                let w = CGFloat(width)
                let h = CGFloat(height)

                func fillRoundedRect(_ rect: CGRect, radius: CGFloat, color: CGColor) {
                    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
                    ctx.setFillColor(color)
                    ctx.addPath(path)
                    ctx.fillPath()
                }

                // Clean macOS app window background
                ctx.setFillColor(CGColor(srgbRed: 0.965, green: 0.973, blue: 0.988, alpha: 1))
                ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))

                // Top toolbar bar
                let barH = h * 0.085
                ctx.setFillColor(CGColor(srgbRed: 0.925, green: 0.941, blue: 0.968, alpha: 1))
                ctx.fill(CGRect(x: 0, y: h - barH, width: w, height: barH))
                ctx.setFillColor(CGColor(srgbRed: 0.85, green: 0.88, blue: 0.93, alpha: 1))
                ctx.fill(CGRect(x: 0, y: h - barH, width: w, height: 1.5))

                // macOS traffic light dots
                let dotR = barH * 0.14
                let dotY = h - barH * 0.5
                let dotColors: [CGColor] = [
                    CGColor(srgbRed: 1.0, green: 0.37, blue: 0.34, alpha: 1),
                    CGColor(srgbRed: 1.0, green: 0.74, blue: 0.18, alpha: 1),
                    CGColor(srgbRed: 0.16, green: 0.79, blue: 0.25, alpha: 1)
                ]
                for (idx, col) in dotColors.enumerated() {
                    let cx = w * 0.028 + CGFloat(idx) * (dotR * 3.1)
                    ctx.setFillColor(col)
                    ctx.fillEllipse(in: CGRect(x: cx - dotR, y: dotY - dotR, width: dotR * 2, height: dotR * 2))
                }

                // Left sidebar
                let sidebarW = w * 0.21
                ctx.setFillColor(CGColor(srgbRed: 0.945, green: 0.957, blue: 0.978, alpha: 1))
                ctx.fill(CGRect(x: 0, y: 0, width: sidebarW, height: h - barH))
                ctx.setFillColor(CGColor(srgbRed: 0.87, green: 0.90, blue: 0.94, alpha: 1))
                ctx.fill(CGRect(x: sidebarW - 1.5, y: 0, width: 1.5, height: h - barH))

                // Sidebar nav pills
                for row in 0..<5 {
                    let pillY = h - barH - h * 0.09 - CGFloat(row) * (h * 0.08)
                    let isSelected = (row == 1)
                    let pillRect = CGRect(x: w * 0.02, y: pillY, width: sidebarW - w * 0.04, height: h * 0.052)
                    fillRoundedRect(
                        pillRect,
                        radius: 8,
                        color: isSelected
                            ? CGColor(srgbRed: 0.15, green: 0.45, blue: 0.95, alpha: 0.14)
                            : CGColor(srgbRed: 0.86, green: 0.89, blue: 0.94, alpha: 0.45)
                    )
                    let barRect = CGRect(x: pillRect.minX + 14, y: pillRect.midY - 5, width: pillRect.width * (isSelected ? 0.62 : 0.48), height: 10)
                    fillRoundedRect(
                        barRect,
                        radius: 5,
                        color: isSelected
                            ? CGColor(srgbRed: 0.11, green: 0.42, blue: 0.95, alpha: 0.85)
                            : CGColor(srgbRed: 0.62, green: 0.68, blue: 0.78, alpha: 0.70)
                    )
                }

                // Top 3 KPI metric cards
                let contentX = sidebarW + w * 0.035
                let contentW = w - contentX - w * 0.035
                let gap = w * 0.02
                let kpiW = (contentW - gap * 2) / 3.0
                let kpiH = h * 0.18
                let kpiY = h - barH - h * 0.05 - kpiH
                let kpiAccents: [CGColor] = [
                    CGColor(srgbRed: 0.14, green: 0.48, blue: 0.96, alpha: 1),
                    CGColor(srgbRed: 0.09, green: 0.68, blue: 0.56, alpha: 1),
                    CGColor(srgbRed: 0.53, green: 0.36, blue: 0.94, alpha: 1)
                ]
                for c in 0..<3 {
                    let cx = contentX + CGFloat(c) * (kpiW + gap)
                    let r = CGRect(x: cx, y: kpiY, width: kpiW, height: kpiH)
                    fillRoundedRect(r, radius: 14, color: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
                    fillRoundedRect(CGRect(x: r.minX + 18, y: r.maxY - 34, width: 34, height: 10), radius: 5, color: kpiAccents[c])
                    fillRoundedRect(CGRect(x: r.minX + 18, y: r.minY + 26, width: r.width * 0.58, height: 18), radius: 6, color: CGColor(srgbRed: 0.15, green: 0.20, blue: 0.30, alpha: 0.85))
                }

                // Main interactive dashboard card (centered around click target x=0.62, y=0.48)
                let cardRect = CGRect(x: contentX, y: h * 0.10, width: contentW, height: kpiY - h * 0.14)
                fillRoundedRect(cardRect, radius: 18, color: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))

                // Skeleton header lines inside main card
                fillRoundedRect(
                    CGRect(x: cardRect.minX + 28, y: cardRect.maxY - 40, width: cardRect.width * 0.36, height: 14),
                    radius: 7,
                    color: CGColor(srgbRed: 0.16, green: 0.22, blue: 0.34, alpha: 0.82)
                )
                fillRoundedRect(
                    CGRect(x: cardRect.minX + 28, y: cardRect.maxY - 64, width: cardRect.width * 0.54, height: 10),
                    radius: 5,
                    color: CGColor(srgbRed: 0.65, green: 0.71, blue: 0.80, alpha: 0.65)
                )

                // Interactive CTA button positioned right under click target (0.62, 0.54)
                let btnW = cardRect.width * 0.28
                let btnH: CGFloat = 46
                let btnRect = CGRect(
                    x: w * 0.62 - btnW * 0.5,
                    y: h * (1.0 - 0.54) - btnH * 0.5,
                    width: btnW,
                    height: btnH
                )
                fillRoundedRect(
                    btnRect,
                    radius: 12,
                    color: clicked
                        ? CGColor(srgbRed: 0.08, green: 0.66, blue: 0.46, alpha: 1)
                        : CGColor(srgbRed: 0.11, green: 0.42, blue: 0.95, alpha: 1)
                )
                fillRoundedRect(
                    CGRect(x: btnRect.minX + btnW * 0.22, y: btnRect.midY - 5, width: btnW * 0.56, height: 10),
                    radius: 5,
                    color: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.92)
                )

                // Animated progress bar at lower half of main card
                let trackRect = CGRect(x: cardRect.minX + 28, y: cardRect.minY + 34, width: cardRect.width - 56, height: 22)
                fillRoundedRect(trackRect, radius: 11, color: CGColor(srgbRed: 0.92, green: 0.94, blue: 0.98, alpha: 1))
                let fillW = trackRect.width * (0.18 + 0.76 * progress)
                fillRoundedRect(
                    CGRect(x: trackRect.minX, y: trackRect.minY, width: fillW, height: trackRect.height),
                    radius: 11,
                    color: clicked
                        ? CGColor(srgbRed: 0.08, green: 0.66, blue: 0.46, alpha: 1)
                        : CGColor(srgbRed: 0.11, green: 0.42, blue: 0.95, alpha: 1)
                )

                if let cg = ctx.makeImage() {
                    frames.append((cg, t))
                }
            }
        }

        let meta = RecordingSessionMetadata(
            rawVideoFilename: "demo_raw.mp4",
            durationSeconds: duration,
            sourceWidth: width,
            sourceHeight: height,
            cursorSamples: cursorSamples,
            clicks: clicks
        )
        return (frames, meta)
    }
}
