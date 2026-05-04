require 'xcodeproj'
project = Xcodeproj::Project.open('WedPlan.xcodeproj')
main_target = project.targets.find { |t| t.name == 'WedPlan' }
widget_target = project.targets.find { |t| t.name == 'WedPlanWidgetExtension' }

dep = main_target.dependencies.find { |d| d.target == widget_target }
if dep.nil?
  puts "Dependency missing, adding..."
  main_target.add_dependency(widget_target)
  project.save
else
  puts "Dependency already exists."
end
