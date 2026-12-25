# frozen_string_literal: true

require "system_test_helper"
load_component "toolbar", "toolbar_component.rb.tt"

TEXT_BOXES = {
  "text" => ->(view) { view.tag.input(type: "text", value: "abc", "aria-label": "Box") },
  "textarea" => ->(view) { view.tag.textarea("abc", "aria-label": "Box") },
  "readonly" => ->(view) { view.tag.input(type: "text", value: "abc", readonly: true, "aria-label": "Box") },
  "number" => ->(view) { view.tag.input(type: "number", value: "12", "aria-label": "Box") },
  "email" => ->(view) { view.tag.input(type: "email", value: "ada@example.com", "aria-label": "Box") },
  "checkbox" => ->(view) { view.tag.input(type: "checkbox", "aria-label": "Box") }
}.freeze

TEXT_BOXES.each do |name, box|
  BrowserHarness.scenario("toolbar_text/#{name}", controllers: %w[toolbar]) do
    view = ActionController::Base.new.view_context
    UI::ToolbarComponent.new(label: "Search").render_in(view) do
      view.safe_join([view.tag.button("Back"), box.call(view), view.tag.button("Next")])
    end
  end
end

# A box that reads the other way from its toolbar, as one for a web address often does.
{"rtl" => {dir: "ltr", value: "abc"}, "ltr" => {dir: "auto", value: "אבג"}}.each do |direction, box|
  BrowserHarness.scenario("toolbar_text/#{box[:dir]}_box", controllers: %w[toolbar]) do
    view = ActionController::Base.new.view_context
    UI::ToolbarComponent.new(label: "Search", dir: direction).render_in(view) do
      view.safe_join([view.tag.button("Back"), view.tag.input(type: "text", "aria-label": "Box", **box), view.tag.button("Next")])
    end
  end
end

class ToolbarTextSystemTest < BrowserTestCase
  def focused = page.evaluate_script("document.activeElement.getAttribute('aria-label') ?? document.activeElement.textContent")

  def cursor = page.evaluate_script("[document.activeElement.selectionStart, document.activeElement.selectionEnd]")

  def open_box(name, from: 0, to: from)
    visit_scenario("toolbar_text/#{name}")

    assert_selector "[role=toolbar] [tabindex='0']", count: 1
    page.execute_script(<<~JS, from, to)
      const box = document.querySelector("[aria-label=Box]")
      box.focus()
      if (box.selectionStart !== null) box.setSelectionRange(arguments[0], arguments[1])
    JS
  end

  %w[text textarea].each do |name|
    define_method(:"test_right_moves_the_cursor_in_a_#{name}_until_its_end") do
      open_box(name, from: 2)
      press(:Right)

      assert_equal "Box", focused
      assert_equal [3, 3], cursor
      press(:Right)

      assert_equal "Next", focused
    end

    define_method(:"test_left_moves_the_cursor_in_a_#{name}_until_its_start") do
      open_box(name, from: 1)
      press(:Left)

      assert_equal "Box", focused
      assert_equal [0, 0], cursor
      press(:Left)

      assert_equal "Back", focused
    end
  end

  def test_an_arrow_drops_the_selection_before_it_leaves
    open_box("text", from: 0, to: 3)
    press(:Right)

    assert_equal "Box", focused
    assert_equal [3, 3], cursor
  end

  def test_home_and_end_stay_in_the_text_box
    open_box("text", from: 1)
    press(:End)

    assert_equal ["Box", [3, 3]], [focused, cursor]
    press(:Home)

    assert_equal ["Box", [0, 0]], [focused, cursor]
  end

  # In each toolbar, the control on the left of the box is the one Left goes to.
  {"ltr" => ["Next", "Back"], "auto" => ["Back", "Next"]}.each do |direction, (left, right)|
    define_method(:"test_the_arrows_follow_the_reading_direction_of_a_box_with_dir_#{direction}") do
      at_the_left, at_the_right = (direction == "ltr") ? [0, 3] : [3, 0]
      {Left: [at_the_right, at_the_left, left], Right: [at_the_left, at_the_right, right]}.each do |key, (from, to, beyond)|
        open_box("#{direction}_box", from: from)
        3.times { press(key) }

        assert_equal ["Box", [to, to]], [focused, cursor]
        press(key)

        assert_equal beyond, focused
      end
    end
  end

  # None of these has a cursor to wait for, so staying would strand people there.
  %w[readonly number email checkbox].each do |name|
    define_method(:"test_the_arrows_leave_a_#{name}_at_once") do
      open_box(name)
      press(:Right)

      assert_equal "Next", focused
    end
  end

  def test_up_still_changes_a_number
    open_box("number")
    press(:Up)

    assert_equal ["Box", "13"], [focused, find("input").value]
  end
end
