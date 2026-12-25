# frozen_string_literal: true

require "system_test_helper"
load_component "skeleton", "skeleton_component.rb.tt"
load_component "button", "button_component.rb.tt"
load_component "deferred", "deferred_component.rb.tt"

# server_state is what the frame's own page answers with, or :down, or :slow.
{lazy: {}, eager: {loading: :eager}, script_late: {}}.each do |loading, options|
  BrowserHarness.refreshing_scenario("refresh/deferred_#{loading}", controllers: %w[deferred]) do
    view = ActionController::Base.new.view_context
    address = (BrowserHarness.server_state == :june) ? "/refresh/deferred_june" : "/refresh/deferred_visits"
    deferred = UI::DeferredComponent.new(id: "visits", src: address, **options).render_in(view) { "Counting" }
    deferred = deferred.sub('data-controller="deferred"', "").html_safe if loading == :script_late
    log = <<~HTML.html_safe
      <script data-turbo-eval="false">
        // Turbo throws when a page without the frame comes before the controller is there to say so.
        addEventListener("unhandledrejection", (event) => {
          if (event.reason.message.includes("did not contain the expected")) event.preventDefault()
        })
        window.seen = []
        document.addEventListener("turbo:render", () => window.seen.push(document.querySelector("main").innerText))
        window.warned = []
        new MutationObserver((changes) => changes.forEach(({ target }) => {
          if (target.role === "alert" && target.textContent) window.warned.push(target.textContent)
        })).observe(document, { childList: true, subtree: true })
      </script>
    HTML
    view.safe_join([deferred, log])
  end
end

BrowserHarness.refreshing_scenario("refresh/deferred_visits", controllers: []) do
  sleep 0.02 while BrowserHarness.server_state == :slow
  if BrowserHarness.server_state == :down
    "Sign in"
  else
    %(<turbo-frame id="visits"><p>#{BrowserHarness.server_state || "1,204"} visits</p><label>Filter<input id="filter"></label>) +
      '<a href="/refresh/deferred_by_day">By day</a></turbo-frame>'
  end
end
BrowserHarness.refreshing_scenario("refresh/deferred_by_day", controllers: []) { '<turbo-frame id="visits">Monday 90</turbo-frame>' }
BrowserHarness.refreshing_scenario("refresh/deferred_june", controllers: []) { '<turbo-frame id="visits">June 5,310</turbo-frame>' }

class DeferredRefreshSystemTest < BrowserTestCase
  def scenario = "refresh/deferred_lazy"

  # A frame stops being busy before it has read and shown its answer. Until then a press would stop it.
  def wait_for_the_frame
    page.evaluate_async_script(<<~JS)
      const frame = document.querySelector("turbo-frame")
      const paints = () => new Promise((next) => requestAnimationFrame(() => requestAnimationFrame(next)))
      const settle = async () => {
        await paints()
        const { loaded } = frame
        await loaded
        await paints()
        frame.loaded === loaded && !frame.hasAttribute("busy") ? arguments[0]() : settle()
      }
      settle()
    JS
  end

  def open_loaded_page
    visit_scenario(scenario)
    find("p", text: "1,204 visits")
    find("[role=status]", exact_text: "")
    wait_for_the_frame
  end

  def open_failed_page
    BrowserHarness.server_state = :down
    visit_scenario(scenario)
    find_button("Try again")
  end

  def seen = page.evaluate_script("window.seen.join('|')")

  def warned = page.evaluate_script("window.warned.length")

  def test_a_refresh_brings_new_content_without_showing_the_placeholder_again
    open_loaded_page
    find_field("Filter").execute_script("this.focus()")
    refresh_page("1,310")

    assert_text "1,310 visits"
    refute_includes seen, "Counting"
    refute_includes seen, "Loading"
    assert_equal "filter", page.evaluate_script("document.activeElement.id")
  end

  def test_a_refresh_during_the_first_load_does_not_stop_it
    BrowserHarness.server_state = :slow
    visit_scenario(scenario)
    find("[role=status]", exact_text: "Loading…")
    2.times { refresh_page }
    BrowserHarness.server_state = nil

    assert_no_text "Counting"
    assert_text "1,204 visits"
    assert_selector "[role=status]", exact_text: ""
  end

  def test_what_loaded_stays_when_the_refresh_cant_reach_it_and_that_is_said_once
    open_loaded_page
    3.times do
      refresh_page(:down)
      find("[role=alert]", text: "couldn't load")
      wait_for_the_frame
    end

    assert_text "1,204 visits"
    assert_equal 1, warned
    click_button "Try again"
    wait_for_the_frame

    assert_button "Try again"
    assert_equal 2, warned
    BrowserHarness.server_state = "1,310"
    click_button "Try again"

    assert_no_button "Try again"
    assert_text "1,310 visits"
  end

  def test_a_part_that_failed_recovers_with_a_later_refresh
    open_loaded_page
    refresh_page(:down)
    find_button("Try again")
    refresh_page("1,310")

    assert_no_button "Try again"
    assert_text "1,310 visits"
    assert_selector "[role=alert]", exact_text: ""
  end

  def test_a_link_followed_inside_stays_followed
    open_loaded_page
    click_link "By day"

    assert_text "Monday 90"
    refresh_page

    assert_text "Monday 90"
    refute_includes seen, "Counting"
    assert_no_stimulus_errors
  end

  def test_a_new_address_from_the_server_is_loaded
    open_loaded_page
    refresh_page(:june)

    assert_text "June 5,310"
    refute_includes seen, "Counting"
  end

  def test_a_refresh_keeps_the_message_and_focus_on_try_again
    open_failed_page
    find_button("Try again").execute_script("this.focus()")
    refresh_page(:down)

    assert_selector "[role=alert]", text: "couldn't load"
    assert_equal "Try again", page.evaluate_script("document.activeElement.textContent")
    assert_equal 1, warned
  end

  def test_the_back_button_brings_back_what_had_loaded
    open_loaded_page
    BrowserHarness.server_state = :down
    leave_and_come_back

    assert_text "1,204 visits"
    assert_no_button "Try again"
  end

  def test_a_link_inside_works_after_the_back_button
    3.times do
      open_loaded_page
      leave_and_come_back
      find("p", text: "1,204 visits")
      wait_for_the_frame
      click_link "By day"

      assert_no_text "1,204 visits"
      assert_text "Monday 90"
    end
  end

  def test_a_link_inside_works_after_the_back_button_when_the_script_came_after_the_answer
    visit_scenario("refresh/deferred_script_late")
    find("p", text: "1,204 visits")
    wait_for_the_frame
    page.execute_script("document.querySelector('#visits').parentElement.dataset.controller = 'deferred'")
    leave_and_come_back
    find("p", text: "1,204 visits")
    wait_for_the_frame
    click_link "By day"

    assert_no_text "1,204 visits"
    assert_text "Monday 90"
  end

  def test_the_back_button_tries_a_failed_one_again
    open_failed_page
    BrowserHarness.server_state = nil
    leave_and_come_back

    assert_no_button "Try again"
    assert_text "1,204 visits"
    assert_selector "[role=alert]", exact_text: ""
  end

  def test_the_back_button_keeps_what_had_loaded_before_it_failed
    open_loaded_page
    refresh_page(:down)
    find_button("Try again")
    leave_and_come_back

    assert_button "Try again"
    assert_text "1,204 visits"
  end
end

class DeferredEagerRefreshSystemTest < DeferredRefreshSystemTest
  def scenario = "refresh/deferred_eager"
end

class DeferredRefreshBesideAGuardSystemTest < DeferredRefreshSystemTest
  def scenario = "refresh/deferred_lazy/guarded"
end

class DeferredEagerRefreshBesideAGuardSystemTest < DeferredRefreshSystemTest
  def scenario = "refresh/deferred_eager/guarded"
end
