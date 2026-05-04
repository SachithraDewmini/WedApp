require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')

# 1. Remove old target if it exists
old_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }
if old_target
  old_target.remove_from_project
end

# 2. Add new Widget target
# We use the 'app_extension' template which is the base for widgets
widget_target = project.new_target(:app_extension, 'WedPlanWidgetExtension', :ios, '15.0')
widget_target.product_name = 'WedPlanWidgetExtension'
widget_target.build_configurations.each do |config|
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'COBSCCOMP242P-057.WedPlan.WedPlanWidget'
  config.build_settings['INFOPLIST_FILE'] = 'WedPlanWidget/Info.plist'
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
  config.build_settings['LD_RUNPATH_SEARCH_PATHS'] = '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
  config.build_settings['SKIP_INSTALL'] = 'YES'
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'WedPlanWidget/WedPlanWidgetExtension.entitlements'
end

# 3. Add sources and frameworks
group = project.main_group.find_subpath('WedPlanWidget', true)
file_ref = group.files.find { |f| f.path == 'WedPlanWidget.swift' }
if file_ref.nil?
  file_ref = group.new_file('WedPlanWidget.swift')
end
widget_target.add_file_references([file_ref])

frameworks = ['WidgetKit.framework', 'SwiftUI.framework']
frameworks.each do |fw|
  fw_ref = project.frameworks_group.files.find { |f| f.path == fw } || project.frameworks_group.new_file("System/Library/Frameworks/#{fw}", :developer_dir)
  widget_target.frameworks_build_phase.add_file_reference(fw_ref)
end

# 4. Link to main app
main_target = project.targets.find { |t| t.name == 'WedPlan' }
main_target.add_dependency(widget_target)

embed_phase = main_target.copy_files_build_phases.find { |p| p.name == 'Embed Foundation Extensions' } || main_target.new_copy_files_build_phase('Embed Foundation Extensions')
embed_phase.symbol_dst_subfolder_spec = :plug_ins
embed_phase.add_file_reference(widget_target.product_reference, true)

project.save
puts "Successfully recreated Widget target from scratch!"
