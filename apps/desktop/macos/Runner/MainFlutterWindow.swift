import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    registerSettingsPickerChannel(controller: flutterViewController)

    super.awakeFromNib()
  }

  private func registerSettingsPickerChannel(controller: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "prompt_trace/settings_picker",
      binaryMessenger: controller.engine.binaryMessenger)

    channel.setMethodCallHandler { call, result in
      guard call.method == "pickClaudeSettingsTarget" else {
        result(FlutterMethodNotImplemented)
        return
      }

      let panel = NSOpenPanel()
      panel.allowsMultipleSelection = false
      panel.canChooseFiles = true
      panel.canChooseDirectories = true
      panel.canCreateDirectories = false
      panel.message = "Choose a Claude settings file, .claude folder, or project folder."
      panel.prompt = "Choose"

      if panel.runModal() == .OK {
        result(panel.url?.path)
      } else {
        result(nil)
      }
    }
  }
}
