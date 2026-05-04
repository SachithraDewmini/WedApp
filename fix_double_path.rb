require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')

# 1. Find the WedPlanWidget group
group = project.main_group.find_subpath('WedPlanWidget', false)
if group
  group.path = 'WedPlanWidget'
  group.source_tree = '<group>'
  
  # 2. Find the file inside the group
  file_ref = group.files.find { |f| f.path.include?('WedPlanWidget.swift') }
  if file_ref
    puts "Old path: #{file_ref.path}"
    file_ref.path = 'WedPlanWidget.swift' # Relative to group path
    file_ref.source_tree = '<group>'
    puts "New path: #{file_ref.path}"
  end
end

project.save
puts "Successfully fixed double path!"
