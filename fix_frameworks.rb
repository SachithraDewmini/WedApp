require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

build_phase = widget_target.frameworks_build_phase
puts "Frameworks:"
build_phase.files.each do |bf|
  puts bf.file_ref.path if bf.file_ref
end
