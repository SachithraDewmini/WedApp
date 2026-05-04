require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

# 1. Fix Sources Build Phase
sources_phase = widget_target.source_build_phase
sources_phase.files.clear # Clear broken files

widget_group = project.main_group.find_subpath('WedPlanWidget', true)
file_ref = widget_group.files.find { |f| f.path == 'WedPlan.swift' } || widget_group.files.find { |f| f.path == 'WedPlanWidget.swift' }
if file_ref.nil?
  file_ref = widget_group.new_file('WedPlanWidget.swift')
end

puts "Adding file reference: #{file_ref.path}"
sources_phase.add_file_reference(file_ref)

# 2. Fix Frameworks Build Phase
frameworks_phase = widget_target.frameworks_build_phase
frameworks_phase.files.clear
['WidgetKit.framework', 'SwiftUI.framework'].each do |fw|
  fw_ref = project.frameworks_group.files.find { |f| f.path == fw } || project.frameworks_group.new_file("System/Library/Frameworks/#{fw}", :developer_dir)
  frameworks_phase.add_file_reference(fw_ref)
end

# 3. Fix Info.plist (Use physical one with NSExtension)
widget_target.build_configurations.each do |config|
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
  config.build_settings['INFOPLIST_FILE'] = 'WedPlanWidget/Info.plist'
  config.build_settings['MACH_O_TYPE'] = 'mh_execute'
  config.build_settings['PRODUCT_NAME'] = 'WedPlanWidgetExtension'
end

project.save
puts "Successfully repaired Widget target!"
