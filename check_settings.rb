require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

widget_target.build_configurations.each do |config|
  puts "Config: #{config.name}"
  puts "PRODUCT_NAME: #{config.build_settings['PRODUCT_NAME']}"
  puts "MACH_O_TYPE: #{config.build_settings['MACH_O_TYPE']}"
  puts "GENERATE_INFOPLIST_FILE: #{config.build_settings['GENERATE_INFOPLIST_FILE']}"
end
