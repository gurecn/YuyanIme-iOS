Pod::Spec.new do |s|
  s.name             = 'librime'
  s.version          = '1.11.2'
  s.summary          = '语燕输入法 Rime 引擎（1.11.2）'
  s.description      = '语燕输入法使用的 Rime 输入引擎预编译产物'
  s.homepage         = 'https://example.com'
  s.license          = { :type => 'BSD-3-Clause' }
  s.author           = { 'gurecn' => 'gurecn@163.com' }
  s.source           = { :git => '', :tag => s.version.to_s }

  # std::filesystem 需要 iOS 13+
  s.ios.deployment_target = '13.0'

  # 静态框架，避免以动态库形式嵌入
  s.static_framework = true

  # 公开头文件（与产物中的 rime 版本一致）
  s.public_header_files = 'include/**/*.{h,hpp}'
  s.header_mappings_dir = 'include'

  # xcframework 内含 iphoneos arm64 与 iphonesimulator arm64+x86_64 两个切片
  s.vendored_frameworks = 'librime.xcframework'

  # Boost.Locale 使用系统 libiconv；引擎本身为 C++
  s.library = 'c++', 'iconv'
end
