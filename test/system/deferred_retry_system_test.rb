# frozen_string_literal: true

require "system_test_helper"
load_component "skeleton", "skeleton_component.rb.tt"
load_component "button", "button_component.rb.tt"
load_component "deferred", "deferred_component.rb.tt"

# Notes every address the frame asks for and every message it speaks.
FRAME_LOG = <<~HTML
  <script>
    // Turbo throws when a page without the frame comes before the controller is there to say so.
    addEventListener("unhandledrejection", (event) => {
      if (event.reason.message.includes("did not contain the expected")) event.preventDefault()
    })
    window.asked = []
    window.warned = []
    addEventListener("turbo:before-fetch-request", ({ detail }) => window.asked.push(detail.url.pathname))
    const region = document.querySelector("[role=alert]")
    new MutationObserver(() => region.textContent && window.warned.push(region.textContent)).observe(region, { childList: true })
  </script>
HTML

%i[lazy eager].each do |loading|
  BrowserHarness.refreshing_scenario("deferred_retry/#{loading}", controllers: %w[deferred]) do
    view = ActionController::Base.new.view_context
    # The address redirects, as one behind a sign-in does.
    deferred = UI::DeferredComponent.new(id: "visits", src: "/save/deferred_retry/visits", loading: loading)
      .render_in(view) { "Counting" }
    view.safe_join([deferred, FRAME_LOG.html_safe])
  end
end

# The connection is lost while the first answer is arriving. It comes once the controller is there:
# before that, the controller asks again by itself.
BrowserHarness.refreshing_scenario("deferred_retry/cut_off", controllers: %w[deferred]) do
  <<~HTML + UI::DeferredComponent.new(id: "visits", src: "/deferred_retry/visits").render_in(ActionController::Base.new.view_context)
    <script>
      addEventListener("unhandledrejection", (event) => event.preventDefault())
      addEventListener("turbo:before-fetch-request", ({ detail }) => {
        const body = new ReadableStream({ pull(answer) { answer.error(new TypeError("Failed to fetch")) } })
        const answer = new Response(body, { headers: { "content-type": "text/html" } })
        const whenReady = (send) => window.__stimulusReady ? send(answer) : setTimeout(whenReady, 10, send)
        detail.fetchRequest = { response: new Promise(whenReady) }
      }, { once: true })
    </script>
  HTML
end

BrowserHarness.refreshing_scenario("deferred_retry/visits", controllers: []) do
  sleep 0.02 while BrowserHarness.server_state == {answer: :slow}
  (BrowserHarness.server_state == {answer: :signed_in}) ? '<turbo-frame id="visits">1,204 visits</turbo-frame>' : "Sign in"
end

class DeferredRetrySystemTest < BrowserTestCase
  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def asked = page.evaluate_script("window.asked")

  def warned = page.evaluate_script("window.warned.length")

  # The first answer waits for the controller. Without it, Turbo empties the placeholder.
  def fail_to_load(loading)
    BrowserHarness.server_state = {answer: :slow}
    visit_scenario("deferred_retry/#{loading}")
    BrowserHarness.server_state = nil
    find("[role=alert]", text: "couldn't load")
    # The message comes once the answer was read. The button does nothing while the frame is busy.
    find("turbo-frame:not([busy])", visible: :all)
  end

  # The message is written again each time, so it is heard again each time.
  def wait_for_warning(number)
    deadline = Time.now + 5
    sleep 0.02 until warned == number || Time.now > deadline

    assert_equal number, warned
  end

  %w[lazy eager].each do |loading|
    define_method(:"test_try_again_works_as_often_as_it_takes_for_#{loading}_loading") do
      fail_to_load(loading)
      find_button("Try again").execute_script("this.focus()")
      2.upto(3) do |number|
        press(:Enter)
        wait_for_warning(number)

        assert_equal "Try again", focused
      end
      BrowserHarness.server_state = {answer: :signed_in}
      press(:Enter)

      assert_no_button "Try again"
      assert_text "1,204 visits"
      assert_selector "[role=alert]", exact_text: ""
      assert_equal "1,204 visits", focused
      assert_equal [4, %w[/save/deferred_retry/visits]], [asked.size, asked.uniq]
      assert_no_stimulus_errors
    end
  end

  def test_try_again_works_after_an_answer_was_cut_off
    BrowserHarness.server_state = {answer: :signed_in}
    visit_scenario("deferred_retry/cut_off")
    find("[role=alert]", text: "couldn't load")
    find("turbo-frame:not([busy])", visible: :all)
    click_button "Try again"

    assert_no_button "Try again"
    assert_text "1,204 visits"
  end

  def test_the_button_is_described_by_the_message
    fail_to_load(:eager)

    assert_equal find("[role=alert]")[:id], find_button("Try again")["aria-describedby"]
    assert_axe_clean
  end

  def test_pressing_it_again_while_it_loads_asks_once
    fail_to_load(:eager)
    BrowserHarness.server_state = {answer: :slow}
    find_button("Try again").click

    assert_selector "[role=status]", exact_text: "Loading…"
    assert_text "Counting"
    find_button("Try again").click
    BrowserHarness.server_state = {answer: :signed_in}

    assert_no_button "Try again"
    assert_equal 2, asked.size
  end

  # Turbo stops saying "busy" as soon as the headers are there.
  def test_pressing_it_again_while_the_answer_arrives_leaves_it_to_arrive
    fail_to_load(:eager)
    page.execute_script(<<~JS)
      window.errors = []
      addEventListener("unhandledrejection", (event) => { window.errors.push(event.reason.name); event.preventDefault() })
      addEventListener("turbo:before-fetch-request", ({ detail }) => {
        const body = new ReadableStream({ start(answer) {
          detail.fetchOptions.signal.addEventListener("abort", ({ target }) => answer.error(target.reason))
          window.finish = () => {
            answer.enqueue(new TextEncoder().encode('<turbo-frame id="visits">1,204 visits</turbo-frame>'))
            answer.close()
          }
        } })
        detail.fetchRequest = { response: new Response(body, { headers: { "content-type": "text/html" } }) }
      }, { once: true })
      addEventListener("turbo:before-fetch-response", () => window.arriving = true, { once: true })
    JS
    click_button "Try again"
    Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("window.arriving === true") }
    find("turbo-frame:not([busy])")
    click_button "Try again"
    page.evaluate_async_script("setTimeout(arguments[0], 300)")
    page.execute_script("window.finish()")

    assert_no_button "Try again"
    assert_text "1,204 visits"
    assert_equal [2, []], [asked.size, page.evaluate_script("window.errors")]
  end

  # An answer handled elsewhere never loads the part: by the app, as a stream, or as a page that asks
  # to replace this one and isn't allowed to.
  %w[lazy eager].product([
    %w[turbo:before-fetch-response text/html],
    %w[nothing text/vnd.turbo-stream.html],
    %w[turbo:before-visit text/html]
  ]).each do |loading, (prevented, type)|
    define_method(:"test_try_again_works_after_an_answer_handled_elsewhere_#{prevented}_#{type}_#{loading}") do
      fail_to_load(loading)
      page.execute_script(<<~JS, prevented, type)
        const [prevented, type] = arguments
        window.handled = false
        addEventListener("turbo:before-fetch-request", ({ target, detail }) => {
          const reload = '<html><head><meta name="turbo-visit-control" content="reload"></head><body>Sign in</body></html>'
          detail.fetchRequest = { response: new Response(reload, { headers: { "content-type": type } }) }
          setTimeout(() => target.loaded.then(() => setTimeout(() => window.handled = true)))
        }, { once: true })
        addEventListener(prevented, (event) => event.preventDefault(), { once: true })
      JS
      click_button "Try again"
      Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("window.handled") }
      BrowserHarness.server_state = {answer: :signed_in}
      click_button "Try again"

      assert_text "1,204 visits"
      assert_no_button "Try again"
      assert_equal 3, asked.size
    end
  end

  def test_success_leaves_focus_alone_when_it_was_somewhere_else
    fail_to_load(:eager)
    BrowserHarness.server_state = {answer: :signed_in}
    find_button("Try again").execute_script("this.click()")

    assert_text "1,204 visits"
    assert_equal "BODY", page.evaluate_script("document.activeElement.tagName")
  end
end
