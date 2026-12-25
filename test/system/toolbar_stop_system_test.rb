# frozen_string_literal: true

require "system_test_helper"
load_component "toolbar", "toolbar_component.rb.tt"
load_component "dropdown_menu", "dropdown_menu_component.rb.tt"

TOOLBAR_CONTROLS = {
  "disabled" => '<button disabled>Cut</button><button>Copy</button><button aria-disabled="true">Paste</button><button>Clear</button>',
  "hidden" => <<~HTML,
    <button hidden>Cut</button><button>Copy</button><span style="display: none"><button>Paste</button></span>
    <button style="visibility: hidden">Paste</button><details><summary>Clear</summary><button>All</button></details>
  HTML
  "focused" => "<button>Cut</button><button>Copy</button><button>Clear</button>",
  "menu" => <<~HTML,
    <button>Copy</button><div role="menu"><button role="menuitem">Rename</button><button role="menuitem">Move</button></div>
    <button>Clear</button>
  HTML
  "radios" => <<~HTML,
    <label><input type="radio" name="align" value="left" checked>Left</label>
    <label><input type="radio" name="align" value="right">Right</label><button>Clear</button>
  HTML
  "narrow" => <<~HTML
    <style>[data-narrow] .wide { display: none }</style>
    <button class="wide">Cut</button><button>Copy</button><button>Clear</button>
  HTML
}.freeze

TOOLBAR_CONTROLS.each do |name, controls|
  BrowserHarness.scenario("toolbar_stop/#{name}", controllers: %w[toolbar]) do
    view = ActionController::Base.new.view_context
    toolbar = UI::ToolbarComponent.new(label: "Editing").render_in(view) { controls.html_safe }
    view.safe_join([toolbar, view.tag.button("After")])
  end
end

BrowserHarness.scenario("toolbar_stop/closed_panel", controllers: %w[toolbar]) do
  view = ActionController::Base.new.view_context
  toolbar = UI::ToolbarComponent.new(label: "Editing").render_in(view) { "<button hidden>Cut</button><button>Copy</button>".html_safe }
  view.tag.div(toolbar, id: "panel", role: "dialog", "aria-label": "Editor", hidden: true, style: "visibility: hidden")
end

BrowserHarness.scenario("toolbar_stop/fieldset", controllers: %w[toolbar]) do
  view = ActionController::Base.new.view_context
  toolbar = UI::ToolbarComponent.new(label: "Editing").render_in(view) { "<button>Cut</button><button>Copy</button>".html_safe }
  view.tag.fieldset(toolbar, disabled: true)
end

BrowserHarness.scenario("toolbar_stop/dropdown_menus",
  controllers: %w[toolbar menu], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  menu = lambda do |name|
    UI::DropdownMenuComponent.new.render_in(view) do |dropdown|
      dropdown.with_trigger { name }
      dropdown.with_item { "One" }
      dropdown.with_item { "Two" }
      nil
    end
  end
  UI::ToolbarComponent.new(label: "Editing", orientation: :vertical).render_in(view) do
    view.safe_join([menu.call("Size"), view.tag.button("Bold"), menu.call("Color"), view.tag.button("Clear")])
  end
end

class ToolbarStopSystemTest < BrowserTestCase
  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def stops
    page.evaluate_script(<<~JS)
      [...document.querySelectorAll("[role=toolbar] :is(button, summary):not([role=menuitem])")]
        .filter((control) => control.tabIndex === 0).map((control) => control.textContent.trim())
    JS
  end

  # The controller waits for a change to settle, so give it time to.
  def assert_only_stop(text)
    deadline = Time.now + 3
    sleep 0.02 until stops == [text] || Time.now > deadline

    assert_equal [text], stops
  end

  def change(javascript) = page.execute_script(javascript)

  %w[disabled hidden].each do |name|
    define_method(:"test_a_#{name}_control_is_passed_over") do
      visit_scenario("toolbar_stop/#{name}")

      assert_only_stop "Copy"
      press(:Tab)
      press(:Right)

      assert_equal "Clear", focused
      press(:End)

      assert_equal "Clear", focused
      press(:Home)

      assert_equal "Copy", focused
      assert_no_stimulus_errors
    end
  end

  def test_a_menu_inside_the_toolbar_keeps_its_own_keys
    visit_scenario("toolbar_stop/menu")
    find_button("Copy").execute_script("this.focus()")
    press(:Right)

    assert_equal "Clear", focused
    find("[role=menuitem]", text: "Rename").execute_script("this.focus()")
    press(:Right)

    assert_equal "Rename", focused
    assert_no_selector "[role=menuitem][tabindex]"
  end

  def test_dropdown_menus_in_a_column_keep_their_keys_and_can_be_passed
    visit_scenario("toolbar_stop/dropdown_menus")
    press(:Tab)
    press(:Down)

    assert_equal "Bold", focused
    press(:Down)
    press(:Enter)
    find("[role=menuitem]", text: "One")
    press(:Down)

    assert_includes %w[One Two], focused
    press(:Escape)
    press(:Down)

    assert_equal "Clear", focused
  end

  def test_a_toolbar_in_a_disabled_fieldset_gets_its_stop_when_that_is_enabled
    visit_scenario("toolbar_stop/fieldset")

    assert_empty stops
    change("document.querySelector('fieldset').disabled = false")

    assert_only_stop "Cut"
    press(:Tab)

    assert_equal "Cut", focused
  end

  def test_the_arrows_still_work_from_a_control_that_was_disabled_while_it_had_focus
    {Left: "Cut", Right: "Clear", Home: "Cut", End: "Clear"}.each do |key, text|
      visit_scenario("toolbar_stop/focused")
      find_button("Copy").execute_script("this.focus()")
      change("document.activeElement.setAttribute('aria-disabled', 'true')")
      press(key)

      assert_equal text, focused
    end
  end

  def test_the_stop_moves_on_when_its_control_is_disabled
    visit_scenario("toolbar_stop/disabled")

    assert_only_stop "Copy"
    change("document.querySelectorAll('button')[1].disabled = true")

    assert_only_stop "Clear"
  end

  def test_the_stop_moves_on_when_the_page_hides_its_control
    visit_scenario("toolbar_stop/narrow")

    assert_only_stop "Cut"
    change("document.body.dataset.narrow = ''")

    assert_only_stop "Copy"
  end

  def test_a_control_added_later_adds_no_stop
    visit_scenario("toolbar_stop/narrow")

    assert_only_stop "Cut"
    change("document.querySelector('[role=toolbar]').insertAdjacentHTML('beforeend', '<button>Undo</button>')")
    press(:Tab)
    press(:End)

    assert_equal "Undo", focused
    assert_only_stop "Undo"
  end

  def test_tab_comes_back_to_the_checked_radio_button
    visit_scenario("toolbar_stop/radios")
    find("[value=left]").execute_script("this.focus()")
    press(:Right)

    assert_equal "right", page.evaluate_script("document.activeElement.value")
    assert_predicate find("[value=left]"), :checked?
    press(:Tab)

    assert_equal "After", focused
    press([:shift, :Tab])

    assert_equal "left", page.evaluate_script("document.activeElement.value")
  end

  def test_a_toolbar_in_a_closed_panel_has_its_stop_ready
    visit_scenario("toolbar_stop/closed_panel")

    assert_only_stop "Copy"
  end
end
