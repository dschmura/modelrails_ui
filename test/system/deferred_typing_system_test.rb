# frozen_string_literal: true

require "system_test_helper"
load_component "skeleton", "skeleton_component.rb.tt"
load_component "button", "button_component.rb.tt"
load_component "deferred", "deferred_component.rb.tt"

{lazy: {}, eager: {loading: :eager}}.each do |loading, options|
  BrowserHarness.refreshing_scenario("typing/#{loading}", controllers: %w[deferred]) do
    address = (BrowserHarness.server_state == :june) ? "/typing/june" : "/typing/note"
    UI::DeferredComponent.new(id: "note", src: address, **options).render_in(ActionController::Base.new.view_context) { "Counting" }
  end
end

# server_state is :slow, :down, :signed_out, or a word that shows which answer this is.
NOTE_PAGES = lambda do |env|
  path = env["PATH_INFO"]
  return BrowserHarness::APP.call(env) unless path.start_with?("/typing/note", "/typing/june", "/typing/day")

  sleep 0.02 while BrowserHarness.server_state == :slow
  return [303, {"location" => "/elsewhere"}, []] if BrowserHarness.server_state == :signed_out
  sent = Rack::Request.new(env).params["note"] if env["REQUEST_METHOD"] == "POST"
  return [303, {"location" => "/typing/note"}, []] if sent == "short"

  title = {"/typing/note" => "Note", "/typing/june" => "June", "/typing/day" => "Monday"}.fetch(path)
  body = <<~HTML
    <turbo-frame id="note"><p>#{title} #{BrowserHarness.server_state}</p>#{"<p>Too long</p>" if sent}
      <form action="/typing/note" method="post"><label>Text<input name="note" value="#{sent}"></label><button>Save</button></form>
      <a href="/typing/day">By day</a> <a href="/typing/note">Start over</a></turbo-frame>
  HTML
  body = "Sign in" if BrowserHarness.server_state == :down
  [sent ? 422 : 200, {"content-type" => "text/html"}, [body]]
end

# Another id each time, so another part.
BrowserHarness.refreshing_scenario("typing/another_id", controllers: %w[deferred]) do
  id, address = BrowserHarness.server_state ? ["other", "/typing/june"] : ["note", "/typing/note"]
  UI::DeferredComponent.new(id: id, src: address).render_in(ActionController::Base.new.view_context) { "Counting" }
end

class DeferredTypingSystemTest < BrowserTestCase
  def scenario = "typing/lazy"

  def setup = Capybara.app = NOTE_PAGES

  def teardown
    super
    Capybara.app = BrowserHarness::APP
  end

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

  def open_page
    visit_scenario(scenario)
    find("p", text: "Note")
    find("[role=status]", exact_text: "")
    wait_for_the_frame
  end

  def typed = find_field("Text").value

  def give_an_answer_time_to_come = page.evaluate_async_script("setTimeout(arguments[0], 400)")

  def test_what_someone_typed_stays_through_refreshes
    open_page
    fill_in "Text", with: "harbor"
    2.times { refresh_page }
    give_an_answer_time_to_come

    assert_equal "harbor", typed
  end

  def test_what_someone_types_while_a_refresh_is_on_its_way_stays
    open_page
    refresh_page(:slow)
    fill_in "Text", with: "harbor"
    BrowserHarness.server_state = "changed"
    give_an_answer_time_to_come

    assert_equal "harbor", typed
    assert_no_text "changed"
    assert_selector "[role=alert]", exact_text: ""
  end

  # Turbo stops saying "busy" as soon as the headers are there. Stopping it then is an error.
  {new: '<turbo-frame id="note">Changed</turbo-frame>', failed: "Something went wrong", cut_off: nil}.each do |kind, answer|
    define_method(:"test_what_someone_types_while_a_#{kind}_refresh_is_arriving_stays") do
      open_page
      page.execute_script(<<~JS, answer)
        const [text] = arguments
        window.errors = []
        addEventListener("unhandledrejection", (event) => { window.errors.push(event.reason.name); event.preventDefault() })
        addEventListener("turbo:before-fetch-request", ({ target, detail }) => {
          if (target.id !== "note" || window.finish) return
          const body = new ReadableStream({ start(answer) {
            detail.fetchOptions.signal.addEventListener("abort", ({ target }) => answer.error(target.reason))
            window.finish = () => {
              if (!text) return answer.error(new TypeError("Failed to fetch"))
              answer.enqueue(new TextEncoder().encode(text))
              answer.close()
            }
          } })
          const response = new Response(body, { headers: { "content-type": "text/html" } })
          // Turbo gives the frame the address a redirect ended at.
          Object.defineProperty(response, "url", { value: text?.includes("Changed") ? detail.url.href : "/sign_in" })
          detail.fetchRequest = { response }
        })
        addEventListener("turbo:before-fetch-response", ({ target }) => window.arriving ||= target.id === "note")
      JS
      refresh_page
      Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("window.arriving === true") }
      find("turbo-frame:not([busy])")
      fill_in "Text", with: "harbor"
      page.evaluate_async_script("setTimeout(arguments[0], 100)")

      assert_empty page.evaluate_script("window.errors")
      page.execute_script("window.finish()")
      give_an_answer_time_to_come

      assert_equal "harbor", typed
      assert_no_text "Changed"
      assert_selector "[role=alert]", exact_text: ""
      assert_no_button "Try again"
      refresh_page
      give_an_answer_time_to_come

      assert_equal "harbor", typed
      page.execute_script("document.querySelector('form').reset()")
      refresh_page("later")

      assert_text "Note later"
    end
  end

  # The first answer is there to type in a moment before Turbo says it has loaded.
  def test_what_someone_types_at_once_stays
    BrowserHarness.server_state = :slow
    visit_scenario(scenario)
    page.execute_script(<<~JS)
      new MutationObserver((changes, observer) => {
        const field = document.querySelector("input")
        if (!field) return
        observer.disconnect()
        field.value = "harbor"
        field.dispatchEvent(new Event("input", { bubbles: true }))
      }).observe(document.querySelector("main"), { childList: true, subtree: true })
    JS
    BrowserHarness.server_state = nil
    find("[role=status]", exact_text: "")
    find("turbo-frame[complete]")
    refresh_page
    give_an_answer_time_to_come

    assert_equal "harbor", typed
  end

  # Turbo waits for a repaint between reading an answer and showing it.
  def test_what_someone_types_as_the_answer_is_about_to_show_stays
    open_page
    page.execute_script(<<~JS)
      addEventListener("turbo:before-frame-render", () => {
        const field = document.querySelector("input")
        field.value = "harbor"
        field.dispatchEvent(new Event("input", { bubbles: true }))
      }, { once: true })
    JS
    refresh_page
    give_an_answer_time_to_come

    assert_equal "harbor", typed
  end

  def test_what_someone_typed_stays_when_the_server_changes_the_address
    open_page
    fill_in "Text", with: "harbor"
    refresh_page(:june)
    give_an_answer_time_to_come

    assert_equal "harbor", typed
    click_link "By day"

    assert_text "Monday"
    refresh_page(:june)

    assert_text "June"
  end

  # The address answers with another id, so the new part fails, as one that never loaded.
  def test_a_part_with_another_id_takes_the_place_of_the_old_one
    visit_scenario("typing/another_id")
    fill_in "Text", with: "harbor"
    refresh_page(:june)

    assert_no_field "Text"
    assert_no_text "Counting"
    assert_selector "[role=alert]", text: "couldn't load"
    assert_equal find("[role=alert]")[:id], find_button("Try again")["aria-describedby"]
  end

  def test_a_form_that_came_back_with_an_error_stays
    open_page
    fill_in "Text", with: "harbor plans"
    click_button "Save"
    find("p", text: "Too long")
    2.times { refresh_page }
    give_an_answer_time_to_come

    assert_text "Too long"
    assert_equal "harbor plans", typed
  end

  def test_refreshes_bring_new_content_again_once_a_form_was_saved
    open_page
    fill_in "Text", with: "short"
    click_button "Save"

    assert_field "Text", with: ""
    refresh_page("changed")

    assert_text "Note changed"
  end

  def test_refreshes_bring_new_content_again_after_following_a_link
    ["By day", "Start over"].each do |link|
      open_page
      fill_in "Text", with: "harbor"
      click_link link

      assert_field "Text", with: ""
      assert_selector "turbo-frame[refresh=morph]"
    end
  end

  def test_typing_after_a_failed_refresh_puts_the_message_away
    open_page
    refresh_page(:down)
    find_button("Try again")
    fill_in "Text", with: "harbor"

    assert_no_button "Try again"
    assert_selector "[role=alert]", exact_text: ""
    assert_equal "harbor", typed
  end

  # Turbo gives the frame the address a redirect ended at.
  def test_the_part_updates_again_after_a_refresh_that_led_to_a_sign_in_page
    open_page
    refresh_page(:signed_out)
    find_button("Try again")
    refresh_page("later")

    assert_text "Note later"
    assert_no_button "Try again"
  end

  def test_the_part_updates_again_after_a_sign_in_page_and_typing_and_a_reset
    open_page
    refresh_page(:signed_out)
    find_button("Try again")
    fill_in "Text", with: "harbor"
    refresh_page(:signed_out)
    give_an_answer_time_to_come

    assert_equal "harbor", typed
    page.execute_script("document.querySelector('form').reset()")
    refresh_page("later")

    assert_text "Note later"
  end

  def test_what_someone_typed_stays_after_a_link_that_failed_and_the_back_button
    open_page
    fill_in "Text", with: "harbor"
    BrowserHarness.server_state = :down
    click_link "By day"
    find("[role=alert]", text: "couldn't load")

    # It would load the link's address, and empty the form.
    assert_no_button "Try again"
    leave_and_come_back
    give_an_answer_time_to_come

    assert_field "Text", with: "harbor"
  end

  def test_what_someone_typed_is_still_left_alone_after_the_back_button
    open_page
    fill_in "Text", with: "harbor"
    leave_and_come_back
    refresh_page("changed")
    give_an_answer_time_to_come

    assert_equal "harbor", typed
  end
end

class DeferredEagerTypingSystemTest < DeferredTypingSystemTest
  def scenario = "typing/eager"
end

class DeferredTypingBesideAGuardSystemTest < DeferredTypingSystemTest
  def scenario = "typing/lazy/guarded"
end
