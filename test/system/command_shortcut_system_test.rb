# frozen_string_literal: true

require "system_test_helper"
load_component "command", "command_component.rb.tt"

BrowserHarness.scenario("command_shortcut", controllers: %w[command],
  modules: %w[search/command_score keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  palette = ->(name) do
    UI::CommandComponent.new(id: name).render_in(view) do |command|
      command.with_trigger { view.tag.button("Open #{name}", type: "button") }
      view.tag.button("Settings", type: "button", data: {command_value: "Settings"})
    end
  end
  view.safe_join([view.tag.dialog(palette.call("in_dialog")), palette.call("first"), palette.call("second")])
end

# Every palette on a page hears the shortcut.
class CommandShortcutSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("command_shortcut")
  end

  def test_the_shortcut_opens_and_closes_one_palette
    press_the_shortcut

    assert_equal ["first"], open_palettes

    press_the_shortcut

    assert_empty open_palettes
  end

  def test_the_shortcut_closes_the_palette_that_is_open
    find_button("Open second").click

    assert_equal ["second"], open_palettes

    press_the_shortcut

    assert_empty open_palettes
  end

  def test_in_a_dialog_the_shortcut_opens_the_palette_that_can_be_used
    page.execute_script(<<~JS)
      const dialog = document.querySelector("dialog")
      document.querySelector("main").append(dialog)
      dialog.showModal()
    JS
    press_the_shortcut

    assert_equal ["in_dialog"], open_palettes
  end

  private

  def press_the_shortcut = press([:control, "k"])

  def open_palettes
    page.evaluate_script("[...document.querySelectorAll('[data-command-target=panel]:not([hidden])')].map((panel) => panel.parentElement.id)")
  end
end
