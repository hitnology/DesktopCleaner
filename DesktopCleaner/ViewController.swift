//
//  ViewController.swift
//  桌面清理大师
//
//  Created by dillon on 2026/5/31.
//

import Cocoa

class ViewController: NSViewController, NSWindowDelegate {

    @IBOutlet weak var progressBar: NSProgressIndicator!
    private var updateTimer: Timer?
    private var trigger = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        NotificationCenter.default.addObserver(self, selector: #selector(windowResizeFinished), name: NSWindow.didEndLiveResizeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(windowMoved), name: NSWindow.didMoveNotification, object: nil)
    }

    override var representedObject: Any? {
        didSet {
        // Update the view, if already loaded.
        }
    }
    
    private func scheduleUpdate() {
        updateTimer?.invalidate()
        updateTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) {
            [weak self] _ in self?.moveIcons()
        }
    }
    
    @objc private func windowResizeFinished(_ notification: Notification) {
        scheduleUpdate()
    }
    
    @objc private func windowMoved(_ notification: Notification) {
        scheduleUpdate()
    }
    
    func generateSCPTFile() -> URL? {
        guard let window = self.view.window else {
            print("window is nil")
            return nil
        }

        let frame = window.frame
        let screenHeight = Int(NSScreen.main?.frame.height ?? 0)
        let minX = Int(frame.origin.x) + 20
        let maxX = Int(frame.origin.x + frame.width) - 100
        let minY = screenHeight - Int(frame.origin.y + frame.height) + 20
        let maxY = screenHeight - Int(frame.origin.y) - 100
        let script = """
        tell application "Finder"
            set fileNames to name of every item of desktop
            repeat with fileName in fileNames
                try
                    set randomX to (random number from \(minX) to \(maxX))
                    set randomY to (random number from \(minY) to \(maxY))
                    set desktop position of item (contents of fileName) of desktop to {randomX, randomY}
                end try
            end repeat
        end tell
        """
        
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("moveicons.scpt")
        do {
            try script.write(to: url, atomically: true, encoding: .utf8)
            print("saved:", url.path)
            return url
        } catch {
            print(error)
            return nil
        }
    }
    
    func runSCPT(_ url: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = [url.path]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
            process.waitUntilExit()
            let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            print(output)
        } catch {
            print(error)
        }

    }
    
    @IBAction func btnTouched(_ sender: Any) {
        progressBar.isHidden = false
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 3.0
            progressBar.animator().doubleValue = 100
        }
        trigger = true
        moveIcons()
    }
    
    private func moveIcons() {
        guard trigger else {
            return
        }
        if let url = generateSCPTFile() {
            runSCPT(url)
        }
    }
    
}
