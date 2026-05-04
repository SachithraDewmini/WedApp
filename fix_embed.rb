require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
main_target = project.targets.find { |t| t.name == 'WedPlan' }
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

embed_phase = main_target.copy_files_build_phases.find { |p| p.name == 'Embed Foundation Extensions' }
if embed_phase.nil?
  puts "Embed phase missing, creating..."
  embed_phase = project.new(Xcodeproj::Project::Object::PBXCopyFilesBuildPhase)
  embed_phase.name = 'Embed Foundation Extensions'
  embed_phase.symbol_dst_subfolder_spec = :plug_ins
  main_target.build_phases << embed_phase
end

if embed_phase.files_references.include?(widget_target.product_reference)
  puts "Appex is in embed phase."
else
  puts "Adding appex to embed phase."
  build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
  build_file.file_ref = widget_target.product_reference
  build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
  embed_phase.files << build_file
end
project.save
