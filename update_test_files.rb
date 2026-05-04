require 'xcodeproj'

project_path = 'WedPlan.xcodeproj'
project = Xcodeproj::Project.open(project_path)

test_target = project.targets.find { |t| t.name == 'WedPlanTests' }

if test_target.nil?
  puts "Test target not found"
  exit 1
end

tests_group = project.main_group.find_subpath(File.join('WedPlanTests'), true)

# Add files from the WedPlanTests folder to the target
Dir.glob('WedPlanTests/**/*.swift').each do |file|
  basename = File.basename(file)
  # Check if file is already added
  unless tests_group.files.any? { |f| f.path == basename }
    file_ref = tests_group.new_reference(basename)
    test_target.add_file_references([file_ref])
    puts "Added #{basename} to test target"
  end
end

project.save
puts "Successfully updated WedPlanTests files."
