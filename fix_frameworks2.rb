require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

build_phase = widget_target.frameworks_build_phase

frameworks = ['WidgetKit.framework', 'SwiftUI.framework']
frameworks.each do |fw|
  fw_ref = project.frameworks_group.files.find { |f| f.path == fw }
  if fw_ref.nil?
    fw_ref = project.frameworks_group.new_file("System/Library/Frameworks/#{fw}", :developer_dir)
  end
  
  existing_build_file = build_phase.files.find { |bf| bf.file_ref == fw_ref }
  if existing_build_file.nil?
    build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
    build_file.file_ref = fw_ref
    build_phase.files << build_file
  end
end

project.save
