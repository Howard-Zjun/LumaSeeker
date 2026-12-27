project 'LumaSeeker.xcodeproj'

# Uncomment the next line to define a global platform for your project
platform :ios, '15.6'

def common_pods
  use_frameworks!
  
  pod 'SnapKit'
  pod 'RxSwift'
  pod 'RxCocoa'
  pod 'MyBaseExtension'
end

target 'LumaSeeker' do
  common_pods

  target 'LumaSeekerTests' do
    inherit! :search_paths
  end
end

target 'LumaSeeker_Dev' do
  common_pods
end

target 'LumaSeeker_UAT' do
  common_pods
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.6'
    end
  end
end
