platform :ios, '13.0'
inhibit_all_warnings!

target 'YYIKeyboard' do
  pod 'MBProgressHUD', '1.2.0'
  pod 'MJExtension', '3.4.2'
  pod 'WCDB', '1.1.0'
end

target 'Keyboard' do
  pod 'MJExtension', '3.4.2'
  pod 'WCDB', '1.1.0'
  # 引擎只在键盘扩展里跑，App 侧不链接
  pod 'librime', :path => './librime/'
  pod 'YYIIME', :path => './YYIIME/', :inhibit_warnings => false
end

post_install do |installer|
 installer.pods_project.targets.each do |target|
  target.build_configurations.each do |config|
   config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
  end
 end

 # Xcode 16+ 的 libc++ 不再允许 std::list<const T>，Pods 重建后需要重新打补丁，
 # 否则 WCDB 1.1.0 无法编译
 pods_root = installer.sandbox.root.to_s
 Dir.glob(File.join(pods_root, 'WCDB/**/*.{h,hpp,cpp,mm,m,cc}')).each do |path|
  source = File.read(path)
  patched = source.gsub('std::list<const ', 'std::list<').gsub('initializer_list<const ', 'initializer_list<')
  next if patched == source
  File.chmod(File.stat(path).mode | 0o200, path)
  File.write(path, patched)
 end
end
