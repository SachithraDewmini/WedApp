require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')

# 1. Main App Target
main_target = project.targets.find { |t| t.name == 'WedPlan' }
main_target.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'WedPlan/WedPlan.entitlements'
end

# 2. Widget Target
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }
widget_target.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'WedPlanWidget/WedPlanWidgetExtension.entitlements'
end

project.save
puts "Ensured entitlement files are linked in build settings."
