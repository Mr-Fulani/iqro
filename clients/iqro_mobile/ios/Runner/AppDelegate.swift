import AVFoundation
import CoreLocation
import Flutter
import UIKit
import UserNotifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    WorkmanagerPlugin.registerLaunchHandlers()
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "forum.iqro.app.periodic-maintenance-v1",
      earliestBeginInSeconds: NSNumber(value: 6 * 60 * 60)
    )
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
      BackupExclusionPlugin.register(in: registry)
      QiblaCompassPlugin.register(in: registry)
      RecitationMicPlugin.register(in: registry)
    }
    UNUserNotificationCenter.current().delegate =
      self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    BackupExclusionPlugin.register(in: engineBridge.pluginRegistry)
    QiblaCompassPlugin.register(in: engineBridge.pluginRegistry)
    RecitationMicPlugin.register(in: engineBridge.pluginRegistry)
  }
}

/// Re-downloadable content must not land in iCloud backups (iOS Data Storage Guidelines).
final class BackupExclusionPlugin: NSObject, FlutterPlugin {
  static func register(in registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "BackupExclusionPlugin") else { return }
    register(with: registrar)
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "forum.iqro.app/backup_exclusion",
      binaryMessenger: registrar.messenger()
    )
    registrar.addMethodCallDelegate(BackupExclusionPlugin(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "excludeFromBackup" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard let path = call.arguments as? String, !path.isEmpty else {
      result(FlutterError(code: "invalid_path", message: "Directory path is required", details: nil))
      return
    }
    var url = URL(fileURLWithPath: path, isDirectory: true)
    do {
      if try url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup != true {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
      }
      result(nil)
    } catch {
      result(FlutterError(code: "exclude_failed", message: error.localizedDescription, details: nil))
    }
  }
}

/// Heading for the Qibla compass (`qibla_compass.dart`). CoreLocation runs the
/// compass only while Dart listens, so it stops when the Qibla sheet closes or the
/// app leaves the foreground. Heading needs no permission; `trueHeading` is valid
/// only when CoreLocation knows the location, otherwise Dart corrects
/// `magneticHeading` with the WMM declination. Nothing leaves the device.
final class QiblaCompassPlugin: NSObject, FlutterPlugin, FlutterStreamHandler,
  CLLocationManagerDelegate
{
  private var manager: CLLocationManager?
  private var sink: FlutterEventSink?

  static func register(in registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "QiblaCompassPlugin") else { return }
    register(with: registrar)
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterEventChannel(
      name: "forum.iqro.app/qibla_compass",
      binaryMessenger: registrar.messenger()
    )
    channel.setStreamHandler(QiblaCompassPlugin())
  }

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    guard CLLocationManager.headingAvailable() else {
      events(FlutterError(code: "unavailable", message: "No compass", details: nil))
      return nil
    }
    let manager = CLLocationManager()
    manager.delegate = self
    manager.headingOrientation = Self.interfaceHeadingOrientation()
    self.manager = manager
    sink = events
    manager.startUpdatingHeading()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    manager?.stopUpdatingHeading()
    manager?.delegate = nil
    manager = nil
    sink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading heading: CLHeading) {
    // Measure from the top of the screen in the current interface orientation.
    let orientation = Self.interfaceHeadingOrientation()
    if manager.headingOrientation != orientation {
      manager.headingOrientation = orientation
    }
    sink?([
      "true": heading.trueHeading,
      "magnetic": heading.magneticHeading,
      "accuracy": heading.headingAccuracy,
    ])
  }

  /// The sheet shows its own figure-eight hint, the same as on Android.
  func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
    false
  }

  private static func interfaceHeadingOrientation() -> CLDeviceOrientation {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
    let orientation: UIInterfaceOrientation?
    if #available(iOS 16.0, *) {
      orientation = scene?.effectiveGeometry.interfaceOrientation
    } else {
      orientation = scene?.interfaceOrientation
    }
    // UIInterfaceOrientation.landscapeLeft is UIDeviceOrientation.landscapeRight.
    switch orientation ?? .portrait {
    case .landscapeLeft: return .landscapeRight
    case .landscapeRight: return .landscapeLeft
    case .portraitUpsideDown: return .portraitUpsideDown
    default: return .portrait
    }
  }
}

/// The recitation check with the model on the phone
/// (lib/features/quran/recitation_model): the microphone as 16 kHz mono 16-bit
/// sound, about 50 ms at a time, as Android's RecitationMic gives it, and the
/// address of ONNX Runtime's API for Dart. Nothing is kept or sent anywhere.
///
/// The microphone takes the app's one audio session while Dart listens; what
/// played before is paused by Dart, and the session is set back when it stops
/// (play sets it again too, ListeningMediaService.restoreSession). A call or
/// Siri stops the sound for a while, and it comes back after; headphones put in
/// or taken out change the input, and the engine starts again on the new one.
final class RecitationMicPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private static let rate = 16000.0

  private let session = AVAudioSession.sharedInstance()
  private var engine: AVAudioEngine?
  private var sink: FlutterEventSink?
  private var observers: [NSObjectProtocol] = []
  private var before: (AVAudioSession.Category, AVAudioSession.Mode, AVAudioSession.CategoryOptions)?

  static func register(in registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "RecitationMicPlugin") else { return }
    register(with: registrar)
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    FlutterEventChannel(
      name: "forum.iqro.app/recitation_mic",
      binaryMessenger: registrar.messenger()
    ).setStreamHandler(RecitationMicPlugin())
    FlutterMethodChannel(
      name: "forum.iqro.app/recitation_model",
      binaryMessenger: registrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "apiBase" else {
        result(FlutterMethodNotImplemented)
        return
      }
      // The address is the same for every isolate: the library is in the app.
      result(OrtGetApiBase().map { Int(bitPattern: $0) })
    }
  }

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    sink = events
    switch session.recordPermission {
    case .granted:
      start()
    case .denied:
      events(FlutterError(code: "denied", message: "The microphone is not allowed", details: nil))
    default:
      // Dart waits for the answer before it waits for the sound.
      events("asking")
      session.requestRecordPermission { granted in
        DispatchQueue.main.async {
          guard let sink = self.sink else { return }
          if granted {
            sink("allowed")
            self.start()
          } else {
            sink(FlutterError(code: "denied", message: "The microphone is not allowed", details: nil))
          }
        }
      }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    for observer in observers {
      NotificationCenter.default.removeObserver(observer)
    }
    observers = []
    stopEngine()
    if let before {
      try? session.setCategory(before.0, mode: before.1, options: before.2)
    }
    before = nil
    try? session.setActive(false, options: .notifyOthersOnDeactivation)
    return nil
  }

  private func start() {
    do {
      if before == nil {
        before = (session.category, session.mode, session.categoryOptions)
      }
      // Measurement: the least of the system's own processing of the voice,
      // as Android's VOICE_RECOGNITION source. Headphones' microphones count.
      try session.setCategory(
        .playAndRecord, mode: .measurement,
        options: [.defaultToSpeaker, .allowBluetooth, .allowBluetoothA2DP])
      try session.setPreferredSampleRate(Self.rate)
      // The buzz of a word read wrongly is to be felt while recording.
      try session.setAllowHapticsAndSystemSoundsDuringRecording(true)
      try session.setActive(true)
      try startEngine()
    } catch {
      sink?(FlutterError(code: "microphone", message: error.localizedDescription, details: nil))
      return
    }
    guard observers.isEmpty else { return }
    let center = NotificationCenter.default
    observers.append(
      center.addObserver(
        forName: AVAudioSession.interruptionNotification, object: session, queue: .main
      ) { [weak self] note in
        guard let self, self.sink != nil,
          let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
          AVAudioSession.InterruptionType(rawValue: raw) == .ended
        else { return }
        // The call or Siri is over: the reader goes on reading.
        try? self.session.setActive(true)
        try? self.startEngine()
      })
    observers.append(
      center.addObserver(
        forName: .AVAudioEngineConfigurationChange, object: nil, queue: .main
      ) { [weak self] note in
        guard let self, self.sink != nil, note.object as? AVAudioEngine === self.engine
        else { return }
        // Another input (headphones in or out): its own format.
        try? self.startEngine()
      })
    observers.append(
      center.addObserver(
        forName: AVAudioSession.mediaServicesWereResetNotification, object: session,
        queue: .main
      ) { [weak self] _ in
        guard let self, self.sink != nil else { return }
        self.engine = nil
        self.start()
      })
  }

  private func startEngine() throws {
    stopEngine()
    let engine = AVAudioEngine()
    let input = engine.inputNode
    let format = input.outputFormat(forBus: 0)
    guard format.channelCount > 0, format.sampleRate > 0,
      let mono = AVAudioFormat(
        commonFormat: .pcmFormatInt16, sampleRate: Self.rate, channels: 1, interleaved: true),
      let converter = AVAudioConverter(from: format, to: mono)
    else {
      throw NSError(
        domain: "RecitationMic", code: 1,
        userInfo: [NSLocalizedDescriptionKey: "No microphone input"])
    }
    let ratio = Self.rate / format.sampleRate
    input.installTap(
      onBus: 0, bufferSize: AVAudioFrameCount(format.sampleRate / 20), format: format
    ) { [weak self] buffer, _ in
      let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 32
      guard let out = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: capacity) else { return }
      var given = false
      var error: NSError?
      converter.convert(to: out, error: &error) { _, status in
        if given {
          status.pointee = .noDataNow
          return nil
        }
        given = true
        status.pointee = .haveData
        return buffer
      }
      guard error == nil, out.frameLength > 0, let samples = out.int16ChannelData else { return }
      let sound = Data(bytes: samples[0], count: Int(out.frameLength) * 2)
      DispatchQueue.main.async {
        self?.sink?(FlutterStandardTypedData(bytes: sound))
      }
    }
    engine.prepare()
    do {
      try engine.start()
    } catch {
      input.removeTap(onBus: 0)
      throw error
    }
    self.engine = engine
  }

  private func stopEngine() {
    guard let engine else { return }
    engine.inputNode.removeTap(onBus: 0)
    engine.stop()
    self.engine = nil
  }
}
