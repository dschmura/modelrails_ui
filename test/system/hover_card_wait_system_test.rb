# frozen_string_literal: true

require "system_test_helper"
load_component "hover_card", "hover_card_component.rb.tt"

BrowserHarness.scenario("hover_card/wait", controllers: %w[floating], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  card = UI::HoverCardComponent.new(id: "x").render_in(view) do |c|
    c.with_trigger { view.link_to("Kim", "#kim") }
    view.link_to("View profile", "#profile")
  end
  card + view.tag.button("elsewhere", type: "button")
end

# The page keeps each state the card goes through, with the time since the mouse or the focus arrived.
class HoverCardWaitSystemTest < BrowserTestCase
  RECORD = <<~JS
    const card = document.querySelector("[data-controller=floating]")
    window.states = []
    for (const type of ["mouseenter", "focusin"]) card.addEventListener(type, () => window.arrived ??= performance.now(), true)
    new MutationObserver(() => window.states.push([card.dataset.state, performance.now() - window.arrived]))
      .observe(card, { attributeFilter: ["data-state"] })
  JS

  def setup
    super
    visit_scenario("hover_card/wait")
    page.execute_script(RECORD)
  end

  def test_the_mouse_opens_it_after_a_wait
    find_link("Kim").hover

    assert_card "open"
    assert_operator states.first.last, :>=, 290
  end

  def test_the_mouse_passing_over_never_opens_it
    lengthen_the_wait
    find_link("Kim").hover
    find_button("elsewhere").hover
    sleep 1.3 # longer than the wait

    assert_empty states
  end

  def test_the_keyboard_opens_it_at_once
    press :Tab

    assert_card "open"
    assert_operator states.first.last, :<, 100
  end

  # A click gives the link focus too, and that must not open the card early.
  def test_a_click_on_the_trigger_waits_as_well
    click_link "Kim"

    assert_card "open"
    assert_operator states.first.last, :>=, 290
  end

  def test_escape_during_the_wait_stops_it_from_opening
    lengthen_the_wait
    find_link("Kim").hover
    press :Escape
    sleep 1.3 # longer than the wait

    assert_empty states
  end

  def test_leaving_the_page_during_the_wait_opens_nothing
    lengthen_the_wait
    find_link("Kim").hover
    page.execute_script("window.gone = document.querySelector('[data-controller=floating]'); window.gone.remove()")
    sleep 1.3 # longer than the wait

    assert_nil page.evaluate_script("window.gone.dataset.state ?? null")
  end

  private

  # A slow machine can take longer than the usual wait to move the mouse away or press a key.
  def lengthen_the_wait
    page.execute_script("document.querySelector('[data-controller=floating]').dataset.floatingShowDelayValue = 1000")
  end

  def states = page.evaluate_script("window.states")

  def assert_card(state) = assert_selector("[data-controller=floating][data-state=#{state}]")
end
