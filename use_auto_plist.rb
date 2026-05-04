require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

widget_target.build_configurations.each do |config|
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'YES'
  config.build_settings['INFOPLIST_KEY_NSExtensionPointIdentifier'] = 'com.apple.widgetkit-extension'
  config.build_settings['INFOPLIST_KEY_CFBundleDisplayName'] = 'WedPlanWidget'
  config.build_settings.delete('INFOPLIST_FILE')
  config.build_settings.delete('MACH_O_TYPE') # Let Xcode decide
end

project.save
