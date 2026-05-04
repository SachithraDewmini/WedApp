require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

widget_target.build_configurations.each do |config|
  config.build_settings['MACH_O_TYPE'] = 'mh_execute'
  config.build_settings['PRODUCT_NAME'] = 'WedPlanWidgetExtension'
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
  config.build_settings['INFOPLIST_FILE'] = 'WedPlanWidget/Info.plist'
  config.build_settings['ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS'] = 'YES'
  config.build_settings['SWIFT_VERSION'] = '5.0'
end

project.save
