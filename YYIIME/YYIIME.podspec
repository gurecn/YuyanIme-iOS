
Pod::Spec.new do |s|
  s.name             = 'YYIIME'
  s.version          = '1.1'
  s.summary          = '输入法处理引擎'
  s.description      = '输入法处理引擎'
  s.homepage         = 'https://example.com'
  s.license          = { :type => 'MIT' }
  s.author           = { 'gurecn' => 'gurecn@163.com' }
  s.source           = { :git => '', :tag => s.version.to_s }
  s.ios.deployment_target = '13.0'
  s.source_files = 'Classes/**/*'
  s.resources = ['Assets/RimeResource','Assets/UserData']
  s.dependency 'librime'
end
