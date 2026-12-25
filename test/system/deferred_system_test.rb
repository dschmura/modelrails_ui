# frozen_string_literal: true

require "system_test_helper"
load_component "skeleton", "skeleton_component.rb.tt"
load_component "button", "button_component.rb.tt"
load_component "deferred", "deferred_component.rb.tt"

# Keeps every text the status region was given, from the first one.
SAID_ALOUD = <<~HTML
  <script>
    window.said = []
    const region = document.querySelector("[role=status]")
    new MutationObserver(() => region.textContent && window.said.push(region.textContent)).observe(region, { childList: true })
  </script>
HTML

{"lazy" => {}, "eager" => {loading: :eager}, "shared" => {data: {controller: "shop", action: "turbo:frame-load->shop#count"}}}
  .each do |name, options|
    BrowserHarness.refreshing_scenario("deferred/#{name}", controllers: %w[deferred]) do
      view = ActionController::Base.new.view_context
      deferred = UI::DeferredComponent.new(id: "visits", src: "/deferred/visits", **options).render_in(view) { "Counting" }
      view.safe_join([deferred, SAID_ALOUD.html_safe, <<~HTML.html_safe])
        <script type="module">
          import { Application, Controller } from "@hotwired/stimulus"
          window.counted = 0
          Application.start().register("shop", class extends Controller { count() { window.counted++ } })
        </script>
      HTML
    end
  end

# Answers once the test says so.
BrowserHarness.refreshing_scenario("deferred/visits", controllers: []) do
  sleep 0.02 while BrowserHarness.server_state == :slow
  '<turbo-frame id="visits">1,204 visits <a href="/deferred/more">More</a></turbo-frame>'
end
BrowserHarness.refreshing_scenario("deferred/more", controllers: []) { '<turbo-frame id="visits">By day</turbo-frame>' }

# The answer has begun to arrive before the controller is there. The rest comes with window.finish().
BrowserHarness.refreshing_scenario("deferred/arriving", controllers: %w[deferred]) do
  deferred = UI::DeferredComponent.new(id: "visits", src: "/deferred/visits")
    .render_in(ActionController::Base.new.view_context) { "Counting" }
  <<~HTML + deferred.sub('data-controller="deferred"', "")
    <script>
      addEventListener("turbo:before-fetch-request", ({ detail }) => {
        const body = new ReadableStream({ start(answer) {
          window.finish = () => {
            answer.enqueue(new TextEncoder().encode('<turbo-frame id="visits">1,204 visits</turbo-frame>'))
            answer.close()
          }
        } })
        detail.fetchRequest = { response: new Response(body, { headers: { "content-type": "text/html" } }) }
      })
      addEventListener("turbo:before-fetch-response", () => window.arriving = true)
    </script>
  HTML
end

class DeferredSystemTest < BrowserTestCase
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

  def said = page.evaluate_script("window.said")

  %w[lazy eager].each do |loading|
    define_method(:"test_#{loading}_content_replaces_the_placeholder_and_loading_is_said_once") do
      BrowserHarness.server_state = :slow
      visit_scenario("deferred/#{loading}")

      assert_selector "[role=status]", exact_text: "Loading…"
      assert_text "Counting"
      BrowserHarness.server_state = nil

      assert_no_text "Counting"
      assert_text "1,204 visits"
      assert_selector "[role=status]", exact_text: ""
      assert_equal ["Loading…"], said
      assert_axe_clean
      assert_no_stimulus_errors
    end
  end

  def test_an_answer_that_is_still_arriving_is_loading_too
    visit_scenario("deferred/arriving")
    Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("window.arriving === true") }
    page.execute_script("document.querySelector('turbo-frame').parentElement.dataset.controller = 'deferred'")

    assert_selector "turbo-frame:not([busy])", text: "Counting"
    assert_selector "[role=status]", exact_text: "Loading…"
    page.execute_script("window.finish()")

    assert_text "1,204 visits"
    assert_selector "[role=status]", exact_text: ""
  end

  def test_a_link_inside_loads_without_a_word
    visit_scenario("deferred/eager")
    find("turbo-frame", text: "1,204 visits")
    wait_for_the_frame
    click_link "More"

    assert_no_text "1,204 visits"
    assert_text "By day"
    assert_operator said.size, :<=, 1
    assert_selector "[role=status]", exact_text: ""
  end

  def test_the_callers_own_controller_runs_beside_it
    BrowserHarness.server_state = :slow
    visit_scenario("deferred/shared")

    assert_text "Loading…"
    BrowserHarness.server_state = nil

    assert_text "1,204 visits"
    assert_selector "[role=status]", exact_text: ""
    assert_equal 1, page.evaluate_script("window.counted")
  end
end
