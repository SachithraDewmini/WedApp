require 'xcodeproj'

project_path = 'WedPlan.xcodeproj'
project = Xcodeproj::Project.open(project_path)

# Find the main target
main_target = project.targets.find { |t| t.name == 'WedPlan' }

if main_target.nil?
  puts "Could not find main target 'WedPlan'"
  exit 1
end

# Check if WedPlanTests already exists
test_target = project.targets.find { |t| t.name == 'WedPlanTests' }

if test_target
  puts "Test target already exists!"
else
  puts "Creating test target..."
  
  # Add new test target
  test_target = project.new_target(:unit_test_bundle, 'WedPlanTests', :ios, '17.0')
  
  # Create a new group for tests if it doesn't exist
  tests_group = project.main_group.find_subpath(File.join('WedPlanTests'), true)
  tests_group.set_source_tree('<group>')
  tests_group.set_path('WedPlanTests')

  # Add files from the WedPlanTests folder to the target
  Dir.glob('WedPlanTests/**/*.swift').each do |file|
    file_ref = tests_group.new_reference(File.basename(file))
    test_target.add_file_references([file_ref])
  end

  # Link the test target to the main target
  project.root_object.attributes['TargetAttributes'] ||= {}
  project.root_object.attributes['TargetAttributes'][test_target.uuid] = {
    'TestTargetID' => main_target.uuid
  }

  # Build phases
  test_target.add_dependency(main_target)

  # Add scheme for the test target
  scheme = Xcodeproj::XCScheme.new
  
  # Configure Test Action
  test_action = Xcodeproj::XCScheme::TestAction.new(test_target)
  scheme.test_action = test_action

  scheme.save_as(project_path, 'WedPlanTests')

  project.save
  puts "Successfully created WedPlanTests target."
end
