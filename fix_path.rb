require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')

# Find the file reference
file_ref = project.files.find { |f| f.path == 'WedPlanWidget.swift' }
if file_ref
  puts "Updating path for #{file_ref.path}"
  file_ref.path = 'WedPlanWidget/WedPlanWidget.swift'
  file_ref.source_tree = '<group>' # Relative to group
end

# Also ensure the group path is correct
group = project.main_group.find_subpath('WedPlanWidget', false)
if group
  group.path = 'WedPlanWidget'
  group.source_tree = '<group>'
end

project.save
puts "Successfully fixed file path!"
