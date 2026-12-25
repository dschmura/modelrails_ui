# frozen_string_literal: true

require "socket"
require "system_test_helper"
load_component "skeleton", "skeleton_component.rb.tt"
load_component "button", "button_component.rb.tt"
load_component "deferred", "deferred_component.rb.tt"

# Each way a frame can come back with nothing for us. Port 9 refuses the connection.
FAILING_ADDRESSES = {
  "sign_in" => "/save/deferred_failure/sign_in_page",
  "missing_page" => "/deferred_failure/no_such_page",
  "no_frame" => "/deferred_failure/sign_in_page",
  "no_connection" => "http://127.0.0.1:9/visits"
}.freeze

FAILING_ADDRESSES.merge("link_inside" => "/deferred_failure/visits").each do |name, address|
  BrowserHarness.refreshing_scenario("deferred_failure/#{name}", controllers: %w[deferred]) do
    view = ActionController::Base.new.view_context
    deferred = UI::DeferredComponent.new(id: "visits", src: address).render_in(view) { "Counting" }
    # Turbo throws a lost connection again, which would stop the test.
    view.safe_join([deferred, "<script>addEventListener('unhandledrejection', (event) => event.preventDefault())</script>".html_safe])
  end
end
BrowserHarness.refreshing_scenario("deferred_failure/far_down", controllers: %w[deferred]) do
  far_down = UI::DeferredComponent.new(id: "visits", src: "/deferred_failure/visits").render_in(ActionController::Base.new.view_context)
  '<p style="height: 4000px">Report</p>' + far_down
end
BrowserHarness.refreshing_scenario("deferred_failure/visits", controllers: []) do
  '<turbo-frame id="visits">1,204 visits <a href="/deferred_failure/sign_in_page">More</a></turbo-frame>'
end
BrowserHarness.refreshing_scenario("deferred_failure/sign_in_page", controllers: []) { "Sign in" }

# The headers arrive, and then the connection is lost. At /slow the rest comes when the test says so.
CUT_OFF = TCPServer.new("127.0.0.1", 0)
Thread.new do
  loop do
    Thread.start(CUT_OFF.accept) do |connection|
      request = connection.gets
      nil until connection.gets == "\r\n"
      answer = '<turbo-frame id="visits">1,204 visits</turbo-frame>'
      connection.write "HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nAccess-Control-Allow-Origin: *\r\n" \
        "Access-Control-Allow-Headers: *\r\nContent-Length: #{answer.size}\r\n\r\n#{answer[0, 25]}"
      if request.start_with?("GET /slow")
        sleep 0.02 until BrowserHarness.server_state == :rest
        connection.write answer[25..]
      elsif request.start_with?("OPTIONS")
        connection.write answer[25..]
      end
      connection.close
    end
  end
end
%w[lazy eager early].each do |name|
  BrowserHarness.refreshing_scenario("deferred_failure/cut_off_#{name}", controllers: %w[deferred]) do
    loading = (name == "eager") ? :eager : :lazy
    deferred = UI::DeferredComponent.new(id: "visits", src: "http://127.0.0.1:#{CUT_OFF.addr[1]}/", loading: loading)
      .render_in(ActionController::Base.new.view_context) { "Counting" }
    deferred = deferred.sub('data-controller="deferred"', "").html_safe if name == "early"
    deferred + "<script>addEventListener('unhandledrejection', (event) => event.preventDefault())</script>".html_safe
  end
end
%i[lazy eager].each do |loading|
  BrowserHarness.refreshing_scenario("deferred_failure/slow_#{loading}", controllers: %w[deferred]) do
    deferred = UI::DeferredComponent.new(id: "visits", src: "http://127.0.0.1:#{CUT_OFF.addr[1]}/slow", loading: loading)
      .render_in(ActionController::Base.new.view_context) { "Counting" }
    <<~HTML + deferred.sub('data-controller="deferred"', "")
      <script>
        window.asked = 0
        window.errors = []
        addEventListener("turbo:before-fetch-request", () => window.asked++)
        addEventListener("turbo:before-fetch-response", () => window.arriving = true)
        addEventListener("unhandledrejection", (event) => { window.errors.push(event.reason.name); event.preventDefault() })
      </script>
    HTML
  end
end

class DeferredFailureSystemTest < BrowserTestCase
  # If the controller wasn't there to see it, an answer that was cut off gets ten seconds.
  CUT_OFF_SHOWS = 15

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

  FAILING_ADDRESSES.each_key do |name|
    define_method(:"test_#{name}_shows_a_message_in_place_of_the_placeholder") do
      visit_scenario("deferred_failure/#{name}")

      assert_no_text "Counting"
      assert_selector "[role=alert]", exact_text: "This section couldn't load."
      assert_selector "[role=status]", exact_text: ""
      assert_no_text "Content missing"
      assert_no_text "Sign in"
      assert_current_path "/deferred_failure/#{name}"
      assert_no_stimulus_errors
    end
  end

  def test_an_answer_cut_off_halfway_shows_the_message_too
    %w[lazy eager].each do |loading|
      visit_scenario("deferred_failure/cut_off_#{loading}")

      assert_no_text "Counting", wait: CUT_OFF_SHOWS
      assert_selector "[role=alert]", exact_text: "This section couldn't load."
      assert_selector "[role=status]", exact_text: ""
    end
  end

  # A fast answer can come before Stimulus has started.
  def fail_before_the_controller_is_there(address)
    visit_scenario("deferred_failure/no_frame")
    find("[role=alert]", text: "couldn't load")
    page.execute_script(<<~JS, address)
      const wrapper = document.querySelector("[data-controller=deferred]")
      wrapper.id = "wrapper"
      wrapper.removeAttribute("data-controller")
      wrapper.querySelector("[role=alert]").textContent = ""
      wrapper.querySelector("turbo-frame").hidden = false
      wrapper.querySelector("turbo-frame").textContent = "Counting"
      wrapper.querySelector("turbo-frame").src = arguments[0]
    JS
    find("turbo-frame:not([busy])")
    yield
    page.execute_script("document.querySelector('#wrapper').dataset.controller = 'deferred'")
  end

  def test_a_page_without_the_frame_that_came_early_shows_the_message_too
    fail_before_the_controller_is_there("/deferred_failure/sign_in_page") { find("turbo-frame", text: "Content missing") }

    assert_no_text "Content missing"
    assert_selector "[role=alert]", text: "couldn't load"
  end

  def test_an_answer_that_isnt_a_page_and_came_early_shows_the_message_too
    fail_before_the_controller_is_there("/deferred_failure/no_such_page") { find("turbo-frame", text: "Counting") }

    assert_no_text "Counting"
    assert_selector "[role=alert]", text: "couldn't load"
  end

  def test_an_answer_cut_off_early_shows_the_message_too
    visit_scenario("deferred_failure/cut_off_early")
    page.evaluate_async_script("setTimeout(arguments[0], 300)")

    assert_text "Counting"
    page.execute_script("document.querySelector('[data-deferred-target=frame]').parentElement.dataset.controller = 'deferred'")

    assert_no_text "Counting", wait: CUT_OFF_SHOWS
    assert_selector "[role=alert]", text: "couldn't load"
  end

  # Turbo stops saying "busy" as soon as the headers are there.
  %w[lazy eager].each do |loading|
    define_method(:"test_an_answer_still_arriving_as_the_controller_starts_is_left_to_arrive_for_#{loading}_loading") do
      visit_scenario("deferred_failure/slow_#{loading}")
      Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("window.arriving === true") }
      find("turbo-frame:not([busy])", text: "Counting")
      page.execute_script("document.querySelector('[data-deferred-target=frame]').parentElement.dataset.controller = 'deferred'")

      assert_selector "[role=status]", exact_text: "Loading…"
      page.evaluate_async_script("setTimeout(arguments[0], 500)")
      BrowserHarness.server_state = :rest

      assert_text "1,204 visits"
      assert_selector "[role=alert]", exact_text: ""
      assert_equal [1, []], page.evaluate_script("[window.asked, window.errors]")
    end
  end

  def test_a_part_far_down_is_asked_for_once_and_only_when_someone_gets_there
    asked = "performance.getEntriesByType('resource').filter(({ name }) => name.endsWith('/visits')).length"
    visit_scenario("deferred_failure/far_down")
    page.evaluate_async_script("setTimeout(arguments[0], 300)")

    assert_equal 0, page.evaluate_script(asked)
    page.execute_script("window.scrollTo(0, 5000)")

    assert_text "1,204 visits"
    assert_equal 1, page.evaluate_script(asked)
  end

  def test_a_link_inside_that_fails_keeps_what_was_there
    visit_scenario("deferred_failure/link_inside")
    find("turbo-frame", text: "1,204 visits")
    wait_for_the_frame
    click_link "More"

    assert_selector "[role=alert]", text: "couldn't load"
    assert_text "1,204 visits"
  end
end
