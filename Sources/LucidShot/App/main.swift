import AppKit

// 优先拦截短生命周期 Vision 子进程，零 AppKit 启动并在任务完成后立即退出还回全部 ML/GPU 内存
VisionWorker.runAndExitIfWorkerMode()

// 拦截自动化视觉验收快照入口（--snapshot-recording-preview <dir>）
MainActor.assumeIsolated {
    RecordingPreviewSnapshotRunner.runAndExitIfRequested()
    CLIRunner.runAndExitIfCLIRequest()
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
