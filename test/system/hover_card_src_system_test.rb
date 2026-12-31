# frozen_string_literal: true

require "system_test_helper"
load_component "skeleton", "skeleton_component.rb.tt"
load_component "button", "button_component.rb.tt"
load_component "deferred", "deferred_component.rb.tt"
load_component "hover_card", "hover_card_component.rb.tt"

BrowserHarness.refreshing_scenario("hover_card_src", controllers: %w[floating deferred], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  card = UI::HoverCardComponent.new(id: "kim", src: "/hover_card_src/answer").render_in(view) do |c|
    c.with_trigger { view.link_to("Kim", "#kim") }
    nil
  end
  card + view.tag.button("elsewhere", type: "button")
end

BrowserHarness.refreshing_scenario("hover_card_src/answer", controllers: []) do
  (BrowserHarness.server_state == :lost) ? "Nothing here" : '<turbo-frame id="kim-content">Joined in May <a href="/elsewhere">View profile</a></turbo-frame>'
end

class HoverCardSrcSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("hover_card_src")
    page.execute_script(<<~JS)
      window.asked = 0
      addEventListener("turbo:before-fetch-request", ({ target }) => { if (target.id === "kim-content") window.asked++ })
    JS
  end

  def test_nothing_is_asked_for_until_the_card_opens
    sleep 0.3 # a frame that loads by itself has asked by now

    assert_equal 0, asked
    find_link("Kim").hover

    assert_text "Joined in May"
    assert_equal 1, asked
  end

  def test_the_keyboard_loads_it_too_and_reaches_its_links
    press :Tab

    assert_text "Joined in May"
    press :Tab

    assert_equal "View profile", page.evaluate_script("document.activeElement.textContent")
  end

  def test_opening_it_again_asks_for_nothing
    open_card
    find_button("elsewhere").hover

    assert_selector "[data-state=closed]"
    open_card

    assert_equal 1, asked
  end

  def test_an_answer_without_the_card_says_so_and_can_be_tried_again
    BrowserHarness.server_state = :lost
    find_link("Kim").hover

    assert_selector "[role=alert]", text: "This section couldn't load."
    BrowserHarness.server_state = nil
    click_button "Try again"

    assert_text "Joined in May"
  end

  def test_a_link_in_the_card_opens_the_whole_page
    open_card
    click_link "View profile"

    assert_text "Another page"
    assert_no_link "Kim"
  end

  def test_a_refresh_keeps_what_was_loaded
    open_card
    refresh_page

    assert_text "Joined in May"
    assert_selector "turbo-frame#kim-content", count: 1
  end

  def test_the_back_button_returns_to_what_was_loaded
    open_card
    leave_and_come_back
    open_card

    assert_selector "turbo-frame#kim-content", count: 1
    assert_no_stimulus_errors
  end

  private

  def open_card
    find_link("Kim").hover

    assert_selector "[data-state=open]"
    assert_text "Joined in May"
  end

  def asked = page.evaluate_script("window.asked")
end
