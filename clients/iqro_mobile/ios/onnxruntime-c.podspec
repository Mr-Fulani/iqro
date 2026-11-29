# ONNX Runtime for the recitation check (lib/features/quran/recitation_model),
# called from Dart through its C API.
#
# The pod on CocoaPods trunk downloads from download.onnxruntime.ai, which since
# about 2026-11-20 answers with another host's certificate, so `pod install`
# fails. This takes the same static xcframework from Microsoft's own NuGet
# package, pinned by its SHA-256. 1.20 is the newest release that runs on
# iOS 15.0 (later ones need 15.1); the model (IR 8, opset 17) and the part of
# the C API the app calls are the same as with Android's 1.32.
Pod::Spec.new do |s|
  s.name = 'onnxruntime-c'
  s.version = '1.20.0'
  s.summary = 'ONNX Runtime C API (static xcframework from the official NuGet package)'
  s.homepage = 'https://github.com/microsoft/onnxruntime'
  s.license = { :type => 'MIT', :file => 'LICENSE' }
  s.authors = { 'ONNX Runtime' => 'onnxruntime@microsoft.com' }
  s.source = {
    :http => "https://www.nuget.org/api/v2/package/Microsoft.ML.OnnxRuntime/#{s.version}",
    :type => 'zip',
    :sha256 => '36dbafacb1bc532e92d02371bd70582a61105872561fc9982314854d1c7ebf72',
  }
  s.platform = :ios, '13.0'
  s.prepare_command = 'unzip -q -o runtimes/ios/native/onnxruntime.xcframework.zip'
  s.vendored_frameworks = 'onnxruntime.xcframework'
  s.static_framework = true
  s.weak_frameworks = 'CoreML'
  s.libraries = 'c++'
  s.preserve_paths = 'LICENSE'
end
