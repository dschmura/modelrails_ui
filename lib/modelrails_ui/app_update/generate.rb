# frozen_string_literal: true

# Writes out every file a release's generators copy: used/ for the components the app has, rest/ for the others.
# A process of its own, since two releases can't be loaded in one.

require "fileutils"
require "rails/generators"

source, out, app = ARGV
generators = "#{source}/lib/generators/modelrails_ui"
require "#{generators}/add/add_generator"
require "#{generators}/lookbook/lookbook_generator"

components = ModelrailsUi::Generators::Components
scripts = ModelrailsUi::Generators::Detector::JS_CONTROLLER_DIRS
scripts = scripts.find { |dir| File.directory?("#{app}/#{dir}") } || scripts.first
used, rest = components.supported.partition { |name| components.installed?(name, app) }

{"used" => used, "rest" => rest}.each do |group, names|
  names.each do |name|
    folder = "#{out}/#{group}/#{name}"
    FileUtils.mkdir_p("#{folder}/#{scripts}")
    ModelrailsUi::Generators::AddGenerator.start([name], destination_root: folder)
  end
end

previews = "#{out}/rest/lookbook"
ModelrailsUi::Generators::LookbookGenerator.start([], destination_root: previews)
used.each do |name|
  Dir.glob("#{previews}/spec/components/previews/ui/#{name}_component_preview{.rb,/**/*}").select { |file| File.file?(file) }.each do |file|
    kept = "#{out}/used/lookbook#{file.delete_prefix(previews)}"
    FileUtils.mkdir_p(File.dirname(kept))
    FileUtils.cp(file, kept)
  end
end
