# frozen_string_literal: true

require "test_helper"

# A component page may only name a controller file the gem ships, and a page about the
# modal family must wire its actions to the `modal` controller.
class TestDocsNameShippedControllers < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  SHIPPED = Dir.glob("#{ROOT}/lib/generators/modelrails_ui/add/templates/*/*_controller.js").map { |path| File.basename(path) }

  def pages = Dir.glob("#{ROOT}/docs/components/*.md")

  def test_every_controller_file_named_is_shipped
    named = pages.flat_map { |page| File.read(page).scan(/\w+_controller\.js/).map { |file| [File.basename(page), file] } }

    refute_empty named
    assert_empty(named.reject { |_page, file| SHIPPED.include?(file) })
  end

  def test_the_dialog_page_uses_the_modal_controllers_actions
    actions = File.read("#{ROOT}/docs/components/dialog.md").scan(/(\w+)#(?:open|close)\b/).flatten

    refute_empty actions
    assert_equal ["modal"], actions.uniq
  end
end
