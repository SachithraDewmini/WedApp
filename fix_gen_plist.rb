require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

widget_target.build_configurations.each do |config|
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
end

project.save
