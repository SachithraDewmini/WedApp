require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

group = project.main_group.find_subpath('WedPlanWidget', true)
file_ref = group.files.find { |f| f.path == 'WedPlanWidget.swift' }

# Double check if it exists in source build phase
build_phase = widget_target.source_build_phase
existing_build_file = build_phase.files.find { |bf| bf.file_ref == file_ref }

if existing_build_file.nil?
  puts "Adding file to build phase!"
  build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
  build_file.file_ref = file_ref
  build_phase.files << build_file
else
  puts "Already in build phase."
end

# Also ensure product-type is widget extension if needed. Actually app-extension is correct for widgets, but com.apple.product-type.app-extension is generic. iOS 14+ widgets use com.apple.product-type.app-extension.
project.save
