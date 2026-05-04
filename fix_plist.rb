require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

# Remove generated plist keys
widget_target.build_configurations.each do |config|
  config.build_settings.delete('GENERATE_INFOPLIST_FILE')
  config.build_settings.delete('INFOPLIST_KEY_NSExtensionPointIdentifier')
  config.build_settings.delete('INFOPLIST_KEY_CFBundleDisplayName')
  
  config.build_settings['INFOPLIST_FILE'] = 'WedPlanWidget/Info.plist'
end

project.save
