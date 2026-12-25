# frozen_string_literal: true

require "system_test_helper"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"
load_component "autocomplete", "autocomplete_component.rb.tt"

module AutocompleteScenario
  def self.add(name, controllers: %w[autocomplete], **opts, &wrap)
    wrap ||= ->(view, form) { form }
    BrowserHarness.scenario("autocomplete/#{name}", controllers: controllers,
      modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
      view = ActionController::Base.new.view_context
      field = UI::AutocompleteComponent.new(name: "city", label: "City", options: %w[Oslo Lisbon Paris], **opts).render_in(view)
      wrap.call(view, view.tag.form(view.safe_join([field, view.tag.button("Save")])))
    end
  end
end

AutocompleteScenario.add("form")
AutocompleteScenario.add("without_javascript", controllers: [])
AutocompleteScenario.add("filled_in", value: "Oslo")
AutocompleteScenario.add("read_only", readonly: true)
AutocompleteScenario.add("own_action", data: {action: "input->yours#hear", controller: "yours"})
AutocompleteScenario.add("in_a_dialog") { |view, form| view.tag.dialog(form, "aria-label": "Trip") }

class AutocompleteSystemTest < BrowserTestCase
  def open_form(name = "form")
    visit_scenario("autocomplete/#{name}")
    page.execute_script(<<~JS)
      window.__heard = []
      for (const type of ["input", "change", "submit"]) {
        document.addEventListener(type, (event) => {
          if (type === "submit") event.preventDefault()
          window.__heard.push(`${type} ${document.querySelector("[name=city]").value}`)
        })
      }
    JS
  end

  def field = find("[name=city]")

  def type(text)
    field.click
    text.each_char { |char| press(char) }
  end

  def suggested = all("[role=option]", minimum: 0).map(&:text)

  def heard = page.evaluate_script("window.__heard")

  def active
    page.evaluate_script(<<~JS)
      document.getElementById(document.querySelector("[name=city]").getAttribute("aria-activedescendant"))?.textContent ?? null
    JS
  end

  def focused = page.evaluate_script("document.activeElement.name || document.activeElement.textContent")

  def assert_list(state)
    assert_selector "[name=city][aria-expanded=#{state == :open}]"
    assert_selector "[role=listbox]", count: (state == :open) ? 1 : 0
    assert_nil active if state == :closed
  end

  def test_typing_suggests_what_contains_the_text
    open_form
    field.click

    assert_list :closed
    type "IS"

    assert_list :open
    assert_equal [%w[Lisbon Paris], nil], [suggested, active]
    assert_selector "[role=status]", exact_text: "2 suggestions available."
    assert_axe_clean
    assert_no_stimulus_errors
  end

  def test_with_no_suggestion_the_list_goes_and_that_is_announced
    open_form
    type "Pa"

    assert_list :open
    type "x"

    assert_list :closed
    assert_selector "[role=status]", exact_text: "No suggestions."
  end

  def test_an_emptied_field_has_no_list
    open_form
    type "o"

    assert_list :open
    press(:Backspace)

    assert_list :closed
    assert_equal "", find("[role=status]", visible: :all).text(:all)
  end

  def test_down_highlights_a_suggestion_and_enter_picks_it
    open_form
    type "is"
    press(:Down)
    press(:Down)

    assert_equal ["Paris", "is"], [active, field.value]
    assert_selector "[role=option][aria-selected=true]", count: 1, text: "Paris"
    press(:Enter)

    assert_list :closed
    assert_equal %w[Paris city], [field.value, focused]
    assert_equal ["input i", "input is", "input Paris", "change Paris"], heard
  end

  def test_a_pick_is_one_change_however_the_field_is_left
    open_form
    type "Os"
    press(:Down)
    press(:Enter)
    press(:Tab)

    assert_equal "Save", focused
    assert_equal ["change Oslo"], heard.grep(/change/)
  end

  def test_picking_the_text_that_is_there_is_no_change
    open_form("filled_in")
    field.click
    press(:Down)
    press(:Enter)

    assert_list :closed
    press(:Tab)

    assert_equal "Save", focused
    assert_empty heard
  end

  def key(type, name, code, **options)
    page.driver.browser.page.command("Input.dispatchKeyEvent",
      type: type, key: name, code: name, windowsVirtualKeyCode: code, **options)
  end

  # The first press picks. The browser repeats the key while it is held.
  def test_holding_enter_picks_and_does_not_send_the_form
    open_form
    type "Os"
    press(:Down)
    [false, true, true].each { |repeat| key("keyDown", "Enter", 13, autoRepeat: repeat, text: "\r") }
    key("keyUp", "Enter", 13)

    assert_equal ["input Oslo", "change Oslo"], heard.last(2)
  end

  # While someone writes with an input method, these keys choose its words. 229 is what browsers call them.
  def test_the_keys_of_an_input_method_are_left_to_it
    open_form
    field.click
    page.driver.browser.page.command("Input.imeSetComposition", text: "Os", selectionStart: 2, selectionEnd: 2)

    assert_list :open
    key("rawKeyDown", "ArrowDown", 40)

    assert_nil active
    key("rawKeyDown", "Enter", 13)

    assert_list :open
    assert_equal "Os", field.value
  end

  # Safari sends the Enter that ends a composition after it has ended, so only the code tells.
  def test_the_enter_that_ends_a_composition_leaves_the_list_open
    open_form
    type "Os"
    press(:Down)
    field.execute_script("this.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', keyCode: 229, bubbles: true, cancelable: true }))")

    assert_list :open
    assert_equal %w[Os Oslo], [field.value, active]
  end

  def test_text_typed_after_a_pick_is_a_change_of_its_own
    open_form
    type "Os"
    press(:Down)
    press(:Enter)
    press("x")
    press(:Tab)

    assert_equal ["change Oslo", "change Oslox"], heard.grep(/change/)
  end

  def test_enter_with_nothing_highlighted_sends_your_own_text
    open_form
    type "Os"

    assert_list :open
    press(:Enter)

    assert_list :closed
    assert_equal "submit Os", heard.last
  end

  {Down: "Oslo", Up: "Paris"}.each do |key, first|
    define_method(:"test_#{key.to_s.downcase}_opens_the_list_at_#{first.downcase}") do
      open_form
      field.click
      press(key)

      assert_list :open
      assert_equal [%w[Oslo Lisbon Paris], first], [suggested, active]
    end
  end

  {Left: "Xis", Home: "Xis", Right: "isX", End: "isX"}.each do |key, text|
    define_method(:"test_#{key.to_s.downcase}_goes_back_to_the_text") do
      open_form
      type "is"
      press(:Left) if text == "Xis"
      press(:Down)
      press(key)

      assert_nil active
      assert_list :open
      press("X")

      assert_equal text, field.value
    end
  end

  def test_escape_closes_the_list_and_keeps_the_text
    open_form
    type "Os"
    press(:Down)
    press(:Escape)

    assert_list :closed
    assert_equal %w[Os city], [field.value, focused]
  end

  def test_escape_closes_the_list_and_then_the_dialog
    open_form("in_a_dialog")
    find("dialog", visible: :all).execute_script("this.showModal()")
    type "Os"
    press(:Escape)

    assert_list :closed
    assert_selector "dialog[open]"
    press(:Escape)

    assert_no_selector "dialog[open]"
  end

  def test_tab_closes_the_list_and_keeps_the_text
    open_form
    type "Os"
    press(:Down)
    press(:Tab)

    assert_list :closed
    assert_equal ["Os", "Save"], [field.value, focused]
  end

  def test_a_click_picks_a_suggestion_and_leaves_focus_in_the_field
    open_form
    type "is"
    find("[role=option]", text: "Lisbon").click

    assert_list :closed
    assert_equal %w[Lisbon city], [field.value, focused]
    assert_equal ["input Lisbon", "change Lisbon"], heard.last(2)
  end

  def test_a_click_elsewhere_closes_the_list
    open_form
    type "is"

    assert_list :open
    page.driver.browser.mouse.click(x: 1100, y: 850)

    assert_list :closed
  end

  def test_a_modified_arrow_key_is_left_to_the_browser
    open_form
    type "Os"
    press(:Escape)
    press([:shift, :Up])

    assert_list :closed
    assert_equal "Os", page.evaluate_script("document.getSelection().toString()")
  end

  def test_text_a_script_puts_in_opens_nothing
    open_form
    page.execute_script(<<~JS)
      const field = document.querySelector("[name=city]")
      field.value = "Os"
      field.dispatchEvent(new Event("input", { bubbles: true }))
    JS

    assert_list :closed
  end

  def test_a_read_only_field_suggests_nothing
    open_form("read_only")
    field.click
    press(:Down)

    assert_list :closed
  end

  def test_your_own_action_on_the_field_does_not_replace_its_own
    open_form("own_action")
    type "Os"

    assert_list :open
    assert_equal ["input->yours#hear", "yours"], [field["data-action"], field["data-controller"]]
  end

  def test_without_javascript_it_is_a_text_field
    open_form("without_javascript")
    type "Bergen"

    assert_equal "Bergen", field.value
    assert_list :closed
  end
end
