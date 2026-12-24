# frozen_string_literal: true

require "system_test_helper"
load_component "command", "command_component.rb.tt"

module CommandEscapePage
  def self.palette(view)
    UI::CommandComponent.new.render_in(view) do |command|
      command.with_trigger { view.tag.button("Open", type: "button") }
      view.tag.button("Settings", type: "button", data: {command_value: "Settings"})
    end
  end
end

BrowserHarness.scenario("command_escape/in_dialog", controllers: %w[command],
  modules: %w[search/command_score keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  view.tag.dialog(view.safe_join([view.tag.h2("Report"), CommandEscapePage.palette(view)]))
end

BrowserHarness.scenario("command_escape/under_dialog", controllers: %w[command],
  modules: %w[search/command_score keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  view.safe_join([CommandEscapePage.palette(view), view.tag.dialog(view.tag.button("Confirm"))])
end

# One Escape closes the layer on top and leaves the one behind it.
class CommandEscapeSystemTest < BrowserTestCase
  def test_escape_closes_the_palette_before_the_dialog_it_is_in
    visit_scenario("command_escape/in_dialog")
    show_the_dialog
    find_button("Open").click

    assert_selector "[role=combobox]"

    press(:Escape)

    assert_no_selector "[role=combobox]"
    assert_selector "dialog[open]", text: "Report"

    press(:Escape)

    assert_no_selector "dialog[open]"
  end

  def test_escape_closes_a_dialog_before_the_palette_under_it
    visit_scenario("command_escape/under_dialog")
    find_button("Open").click

    assert_selector "[role=combobox]"

    show_the_dialog
    press(:Escape)

    assert_no_selector "dialog[open]"
    assert_selector "[role=combobox]"

    press(:Escape)

    assert_no_selector "[role=combobox]"
  end

  private

  def show_the_dialog
    page.execute_script("document.querySelector('dialog').showModal()")

    assert_selector "dialog[open]"
  end
end
