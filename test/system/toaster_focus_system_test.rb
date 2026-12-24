# frozen_string_literal: true

require "system_test_helper"
load_component "toaster", "toaster_component.rb.tt"

BrowserHarness.scenario("toaster/focus", controllers: %w[toaster]) do
  view = ActionController::Base.new.view_context
  toaster = UI::ToasterComponent.new.render_in(view) do |stack|
    ["First", "Second", "Third"].each { |message| stack.with_toast(message: message, duration: 0) }
  end
  view.safe_join([view.tag.button("Before", onclick: "window.__presses = (window.__presses || 0) + 1"), toaster, view.tag.button("After")])
end

class ToasterFocusSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("toaster/focus")
    all("[data-toaster-target=toast][data-open=true]", count: 3)
  end

  def focused = page.evaluate_script(<<~JS)
    (document.activeElement.closest("[data-toaster-target=toast]") ?? document.activeElement).innerText.trim()
  JS

  def presses = page.evaluate_script("window.__presses || 0")

  # Down, repeated as the keyboard does while it is held, then up.
  def hold_enter
    [false, true, true, true].each { |repeat| send_enter("keyDown", autoRepeat: repeat, text: "\r") }
    send_enter("keyUp")
  end

  def send_enter(type, **options)
    page.driver.browser.page.command("Input.dispatchKeyEvent",
      type: type, key: "Enter", code: "Enter", windowsVirtualKeyCode: 13, **options)
  end

  def tab_to(name)
    press(:Tab) until focused == name
  end

  # No stylesheet here, so the end of the fade is sent by hand.
  def dismiss(message)
    yield

    toast = find("[data-toaster-target=toast][data-open=false]", text: message)
    toast.execute_script("this.dispatchEvent(new Event('transitionend'))")

    assert_no_text message
  end

  {Enter: "enter", Space: "space"}.each do |key, name|
    define_method(:"test_dismissing_with_#{name}_moves_focus_to_the_next_toast") do
      tab_to "First"
      dismiss("First") { press(key) }

      assert_equal "Second", focused
      assert_no_stimulus_errors
    end
  end

  def test_dismissing_the_last_in_the_stack_moves_focus_to_the_one_above_it
    tab_to "Third"
    dismiss("Third") { press(:Enter) }

    assert_equal "Second", focused
  end

  # Focus goes on to the next button while the key is still down.
  def test_holding_enter_dismisses_one_toast
    tab_to "First"
    hold_enter

    assert_selector "[data-toaster-target=toast][data-open=false]", count: 1
    assert_equal "Second", focused
  end

  def test_holding_enter_on_the_only_toast_does_not_press_the_control_focus_goes_back_to
    tab_to "First"
    2.times { press(:Enter) }

    assert_equal "Third", focused
    hold_enter

    assert_equal ["Before", 0], [focused, presses]
    press(:Enter)

    assert_equal 1, presses
  end

  def test_dismissing_them_all_puts_focus_back_where_it_was
    tab_to "First"
    %w[First Second Third].each { |message| dismiss(message) { press(:Enter) } }

    assert_equal "Before", focused
  end

  def test_focus_goes_back_to_the_control_it_last_came_from
    tab_to "After"
    press([:shift, :Tab])

    assert_equal "Third", focused
    %w[Third Second First].each { |message| dismiss(message) { press(:Enter) } }

    assert_equal "After", focused
  end

  # A click on the page itself leaves focus on nothing, so there is nothing to go back to.
  def test_focus_does_not_go_back_to_a_control_from_an_earlier_visit
    tab_to "First"
    press([:shift, :Tab])

    assert_equal "Before", focused
    page.execute_script("document.activeElement.blur()")
    press(:Tab)

    assert_equal "First", focused
    %w[First Second Third].each { |message| dismiss(message) { press(:Enter) } }

    assert_no_selector "button:focus"
  end

  def test_a_toast_that_is_already_going_is_passed_over
    tab_to "First"
    press(:Enter)

    assert_equal "Second", focused
    press([:shift, :Tab])

    assert_equal "First", focused
    press(:Tab)
    press(:Enter)

    assert_equal "Third", focused
  end

  def test_dismissing_with_the_mouse_moves_focus_nowhere
    dismiss("First") { find("[data-toaster-target=toast]", text: "First").find("button").click }

    assert_no_selector "button:focus"
  end
end
