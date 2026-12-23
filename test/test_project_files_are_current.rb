# frozen_string_literal: true

require "test_helper"

class TestProjectFilesAreCurrent < Minitest::Test
  def test_the_readme_installs_the_current_version
    tags = File.read(File.join(root, "README.md")).scan(/gem "modelrails_ui".*tag: "([^"]+)"/).flatten

    assert_equal ["v#{ModelrailsUi::VERSION}"], tags,
      "the README's install line should name the version in lib/modelrails_ui/version.rb"
  end

  private

  def root = File.expand_path("..", __dir__)
end
