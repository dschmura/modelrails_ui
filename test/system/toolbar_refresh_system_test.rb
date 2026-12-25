# frozen_string_literal: true

require "system_test_helper"
load_component "toolbar", "toolbar_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/toolbar", controllers: %w[toolbar]) do
  view = ActionController::Base.new.view_context
  names = BrowserHarness.server_state || %w[Bold Italic Underline]
  toolbar = UI::ToolbarComponent.new(label: "Formatting").render_in(view) do
    view.safe_join(names.map { |name| view.tag.button(name, id: name.downcase, disabled: name == "Strike") })
  end
  view.safe_join([view.tag.button("Before"), toolbar, view.tag.button("After")])
end

class ToolbarRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def stops
    page.evaluate_script(<<~JS)
      [...document.querySelectorAll("[role=toolbar] button")].filter((button) => button.tabIndex === 0).map((button) => button.textContent)
    JS
  end

  # On Italic, one step in.
  def open_toolbar
    visit_scenario("refresh/toolbar#{guarded}")
    find("[role=toolbar] [tabindex='0']")
    find_button("Before").execute_script("this.focus()")
    press(:Tab)
    press(:Right)
  end

  def test_a_refresh_keeps_focus_and_the_stop_where_they_were
    open_toolbar
    refresh_page

    assert_equal ["Italic", ["Italic"]], [focused, stops]
    press(:Right)

    assert_equal ["Underline", ["Underline"]], [focused, stops]
  end

  def test_a_control_a_refresh_adds_or_removes_leaves_one_stop
    open_toolbar
    refresh_page(%w[Bold Italic Code Underline])

    assert_equal %w[Italic], stops
    refresh_page(%w[Bold Code Underline])

    assert_equal %w[Bold], stops
    press(:Tab)
    refresh_page(%w[Strike Code])

    assert_equal %w[Code], stops
  end

  def test_the_back_button_brings_the_stop_back
    open_toolbar
    leave_and_come_back

    assert_equal %w[Italic], stops
    find_button("Before").execute_script("this.focus()")
    press(:Tab)
    press(:Left)

    assert_equal "Bold", focused
    assert_no_stimulus_errors
  end
end

class ToolbarRefreshBesideAGuardSystemTest < ToolbarRefreshSystemTest
  def guarded = "/guarded"
end
