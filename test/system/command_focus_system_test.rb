# frozen_string_literal: true

require "system_test_helper"
load_component "command", "command_component.rb.tt"

BrowserHarness.scenario("command_focus", controllers: %w[command], modules: %w[search/command_score keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  palette = UI::CommandComponent.new.render_in(view) do |command|
    command.with_trigger { view.tag.button("Open", type: "button") }
    view.tag.button("Settings", type: "button", data: {command_value: "Settings"})
  end
  view.safe_join([palette, view.tag.button("Elsewhere", id: "elsewhere")])
end

# Where focus is once the palette has gone.
class CommandFocusSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("command_focus")
  end

  def test_escape_returns_focus_to_the_button_that_opened_it
    page.execute_script("document.querySelector('main').focus()")
    press(:Tab)
    press(:Enter)

    assert_selector "[role=dialog]"

    press(:Escape)

    assert_closed_with_focus_on "Open"
  end

  def test_the_shortcut_returns_focus_to_what_had_it
    open_from_elsewhere
    press_the_shortcut

    assert_closed_with_focus_on "Elsewhere"
  end

  def test_a_click_beside_the_palette_returns_focus_to_what_had_it
    open_from_elsewhere
    # The scrim has no size without a stylesheet. Pressing it focuses the nearest focusable parent.
    page.execute_script(<<~JS)
      document.querySelector("main").focus()
      document.querySelector("[data-action='click->command#close']").click()
    JS

    assert_closed_with_focus_on "Elsewhere"
  end

  def test_focus_that_an_item_moved_stays_where_it_put_it
    page.execute_script(<<~JS)
      const palette = document.querySelector("[data-controller=command]")
      palette.querySelector("[data-command-value]").addEventListener("click", () => {
        document.querySelector("#elsewhere").focus()
        document.body.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape", bubbles: true }))
      })
    JS
    find_button("Open").click

    assert_selector "[role=dialog]"

    press(:Enter)

    assert_closed_with_focus_on "Elsewhere"
  end

  def test_an_apps_own_key_closes_it_without_pressing_the_button_that_gets_focus
    page.execute_script(<<~JS)
      document.querySelector("[role=dialog]").insertAdjacentHTML("beforeend",
        "<div id='close' role='button' tabindex='0' data-action='keydown.enter->command#close'>Close</div>")
    JS
    find_button("Open").execute_script("this.focus()")
    press(:Enter)

    assert_selector "[role=dialog]"

    find("#close").execute_script("this.focus()")
    press(:Enter)

    assert_closed_with_focus_on "Open"
  end

  def test_escape_with_the_palette_closed_leaves_focus_alone
    open_from_elsewhere
    press(:Escape)

    assert_closed_with_focus_on "Elsewhere"

    find_button("Open").execute_script("this.focus()")
    press(:Escape)

    assert_closed_with_focus_on "Open"
  end

  # A refresh hides the palette without closing it.
  def test_escape_after_a_refresh_leaves_focus_alone
    open_from_elsewhere
    page.execute_script(<<~JS)
      document.querySelector("[data-command-target=panel]").hidden = true
      document.querySelector("main").focus()
    JS
    press(:Escape)

    assert_equal "MAIN", page.evaluate_script("document.activeElement.tagName")
  end

  def test_the_palette_closes_when_what_opened_it_has_gone
    open_from_elsewhere
    page.execute_script("document.querySelector('#elsewhere').remove()")
    press(:Escape)

    assert_no_selector "[role=dialog]"
    assert_no_stimulus_errors
  end

  private

  def press_the_shortcut = press([:control, "k"])

  def open_from_elsewhere
    find_button("Elsewhere").execute_script("this.focus()")
    press_the_shortcut

    assert_selector "[role=dialog]"
  end

  def assert_closed_with_focus_on(label)
    assert_no_selector "[role=dialog]"
    assert_equal label, page.evaluate_script("document.activeElement.textContent")
  end
end
