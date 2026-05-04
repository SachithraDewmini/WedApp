require 'xcodeproj'

project_path = 'WedPlan.xcodeproj'
project = Xcodeproj::Project.open(project_path)

test_target = project.targets.find { |t| t.name == 'WedPlanTests' }
main_target = project.targets.find { |t| t.name == 'WedPlan' }

if test_target.nil?
  puts "Test target not found"
  exit 1
end

scheme_path = Xcodeproj::XCScheme.shared_data_dir(project_path) + 'WedPlan.xcscheme'
if File.exist?(scheme_path)
  scheme = Xcodeproj::XCScheme.new(scheme_path)
  
  # Ensure there is a test action
  if scheme.test_action.nil?
    scheme.test_action = Xcodeproj::XCScheme::TestAction.new(main_target)
  end

  testable_reference = Xcodeproj::XCScheme::TestAction::TestableReference.new(test_target)
  
  # Avoid duplicates
  existing = scheme.test_action.testables.find { |t| t.target_referenced.name == test_target.name }
  if existing.nil?
    scheme.test_action.add_testable(testable_reference)
    scheme.save!
    puts "Added WedPlanTests to WedPlan scheme test action."
  else
    puts "Already in WedPlan scheme."
  end
else
  puts "Scheme not found at #{scheme_path}"
end
