platform :ios, '15.0'

target 'YYIKeyboard' do
  pod 'MJExtension', '3.4.2'
end

target 'Keyboard' do
  pod 'MJExtension', '3.4.2'
  # 引擎只在键盘扩展里跑，App 侧不链接
  pod 'librime', :path => './librime/', :inhibit_warnings => true
  pod 'YYIIME', :path => './YYIIME/', :inhibit_warnings => false
end

post_install do |installer|
 installer.pods_project.targets.each do |target|
  target.build_configurations.each do |config|
   config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
   # librime 公开头文件的 \deprecated 注释不匹配，属第三方噪音
   config.build_settings['CLANG_WARN_DOCUMENTATION_COMMENTS'] = 'NO'
  end
 end
end
