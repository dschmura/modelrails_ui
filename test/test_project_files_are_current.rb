# frozen_string_literal: true

require "test_helper"
require "yaml"

class TestProjectFilesAreCurrent < Minitest::Test
  def test_the_readme_installs_the_current_version
    tags = File.read(File.join(root, "README.md")).scan(/gem "modelrails_ui".*tag: "([^"]+)"/).flatten

    assert_equal ["v#{ModelrailsUi::VERSION}"], tags,
      "the README's install line should name the version in lib/modelrails_ui/version.rb"
  end

  def test_the_appraisal_hook_watches_files_that_exist
    glob = YAML.load_file(File.join(root, "lefthook.yml")).dig("pre-commit", "commands", "appraisal", "glob")
    watched = glob.delete("{}").split(",")

    assert_includes watched, "lib/modelrails_ui/version.rb"
    assert_empty watched.reject { |path| File.exist?(File.join(root, path)) }, "lefthook.yml watches missing files"
  end

  private

  def root = File.expand_path("..", __dir__)
end
