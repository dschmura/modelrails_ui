# frozen_string_literal: true

require "system_test_helper"
load_component "toaster", "toaster_component.rb.tt"

# Notes the frame in which each toast leaves and enters the stack, from before any controller runs.
WATCH_THE_STACK = <<~JS
  window.__frame = 0
  window.__left = {}
  window.__entered = {}
  const count = () => { window.__frame += 1; requestAnimationFrame(count) }
  requestAnimationFrame(count)
  const note = (log, nodes) => nodes.forEach((node) => {
    if (node.matches?.("[data-toaster-target=toast]")) log[node.innerText.trim()] = window.__frame
  })
  new MutationObserver((records) => records.forEach((record) => {
    note(window.__left, record.removedNodes)
    note(window.__entered, record.addedNodes)
  })).observe(document.querySelector("[data-controller=toaster]"), { childList: true })
JS

BrowserHarness.refreshing_scenario("toaster/on_load", controllers: %w[toaster]) do
  view = ActionController::Base.new.view_context
  toaster = UI::ToasterComponent.new.render_in(view) do |stack|
    %w[Saved Sent].each { |message| stack.with_toast(message: message, duration: 0) }
  end
  view.safe_join([toaster, view.tag.script(WATCH_THE_STACK.html_safe)])
end

# A screen reader reads what is added to a live region, not what the region arrives with.
class ToasterOnLoadSystemTest < BrowserTestCase
  def showing = all("[data-toaster-target=toast][data-open=true]", count: 2).map(&:text)

  def test_a_toast_the_page_came_with_is_added_once_the_empty_stack_has_been_seen
    visit_scenario("toaster/on_load")

    assert_equal %w[Saved Sent], showing
    left, entered = page.evaluate_script("[window.__left, window.__entered]")

    assert_equal %w[Saved Sent], entered.keys
    entered.each { |message, frame| assert_operator frame, :>, left.fetch(message) }
    assert_no_stimulus_errors
  end

  def test_a_toast_still_showing_is_not_added_again_when_its_stack_moves
    visit_scenario("toaster/on_load")
    showing
    page.execute_script(<<~JS)
      window.__entered = {}
      const stack = document.querySelector("[data-controller=toaster]")
      stack.remove()
      setTimeout(() => document.querySelector("main").append(stack), 50)
    JS
    sleep 0.2

    assert_equal %w[Saved Sent], showing
    assert_empty page.evaluate_script("window.__entered")
  end

  def test_a_page_left_before_its_toasts_are_added_keeps_them
    visit_scenario("toaster/on_load")
    showing
    page.execute_script(<<~JS)
      const stack = document.querySelector("[data-controller=toaster]")
      stack.querySelectorAll("[data-toaster-target=toast]").forEach((toast) => { toast.dataset.open = "false" })
      stack.remove()
      document.querySelector("main").append(stack)
      queueMicrotask(() => queueMicrotask(() => stack.remove()))
      setTimeout(() => document.querySelector("main").append(stack), 100)
    JS
    sleep 0.2

    assert_equal %w[Saved Sent], showing
  end
end
