require 'xcodeproj'

project_path = 'WedPlan.xcodeproj'
project = Xcodeproj::Project.open(project_path)

# 1. Find the Main Target and Widget Target
main_target = project.targets.find { |t| t.name == 'WedPlan' }
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

if widget_target.nil?
  puts "Widget target not found! Exiting."
  exit
end

# 2. Add the source file
widget_group = project.main_group.find_subpath('WedPlanWidget', true)
widget_group.set_source_tree('<group>')

file_path = 'WedPlanWidget/WedPlanWidget.swift'
file_ref = widget_group.files.find { |f| f.path == 'WedPlanWidget.swift' }
if file_ref.nil?
  file_ref = widget_group.new_file('WedPlanWidget.swift')
end

# Add to compile sources if not there
unless widget_target.source_build_phase.files_references.include?(file_ref)
  widget_target.source_build_phase.add_file_reference(file_ref)
end

# 3. Add necessary frameworks
frameworks = ['WidgetKit.framework', 'SwiftUI.framework']
frameworks.each do |fw|
  fw_ref = project.frameworks_group.files.find { |f| f.path == fw }
  if fw_ref.nil?
    fw_ref = project.frameworks_group.new_file("System/Library/Frameworks/#{fw}", :developer_dir)
  end
  unless widget_target.frameworks_build_phase.files_references.include?(fw_ref)
    widget_target.frameworks_build_phase.add_file_reference(fw_ref)
  end
end

# 4. Set Widget Build Settings
widget_target.build_configurations.each do |config|
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'YES'
  config.build_settings['INFOPLIST_KEY_NSExtensionPointIdentifier'] = 'com.apple.widgetkit-extension'
  config.build_settings['INFOPLIST_KEY_CFBundleDisplayName'] = 'WedPlanWidget'
  config.build_settings['PRODUCT_NAME'] = 'WedPlanWidgetExtension'
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'COBSCCOMP242P-057.WedPlan.WedPlanWidget'
  config.build_settings['SWIFT_VERSION'] = '5.0'
end

# 5. Link widget to main app (Embed Foundation Extensions)
embed_phase = main_target.copy_files_build_phases.find { |p| p.name == 'Embed Foundation Extensions' }
if embed_phase.nil?
  embed_phase = project.new(Xcodeproj::Project::Object::PBXCopyFilesBuildPhase)
  embed_phase.name = 'Embed Foundation Extensions'
  embed_phase.symbol_dst_subfolder_spec = :plug_ins
  main_target.build_phases << embed_phase
end

unless embed_phase.files_references.include?(widget_target.product_reference)
  build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
  build_file.file_ref = widget_target.product_reference
  build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
  embed_phase.files << build_file
end

# Add Target Dependency
unless main_target.dependencies.any? { |dep| dep.target == widget_target }
  main_target.add_dependency(widget_target)
end

# 6. Add Entitlements for App Groups
entitlements_content = <<~ENT
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>group.COBSCCOMP242P-057.WedPlan</string>
	</array>
</dict>
</plist>
ENT

File.write('WedPlan/WedPlan.entitlements', entitlements_content)
File.write('WedPlanWidget/WedPlanWidgetExtension.entitlements', entitlements_content)

main_target.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'WedPlan/WedPlan.entitlements'
end

widget_target.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'WedPlanWidget/WedPlanWidgetExtension.entitlements'
end

project.save
puts "Successfully configured Xcode project!"
