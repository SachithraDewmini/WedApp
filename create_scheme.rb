require 'xcodeproj'

project_path = 'WedPlan.xcodeproj'
project = Xcodeproj::Project.open(project_path)

test_target = project.targets.find { |t| t.name == 'WedPlanTests' }
main_target = project.targets.find { |t| t.name == 'WedPlan' }

# Create a new WedPlan scheme and add tests
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(main_target)

test_action = Xcodeproj::XCScheme::TestAction.new(main_target)
testable_reference = Xcodeproj::XCScheme::TestAction::TestableReference.new(test_target)
test_action.add_testable(testable_reference)
scheme.test_action = test_action

scheme.save_as(project_path, 'WedPlanShared', true)
puts "Created WedPlanShared scheme with tests."
