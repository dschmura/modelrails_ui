# frozen_string_literal: true

require "system_test_helper"
%w[skeleton button deferred].each { |name| load_component name, "#{name}_component.rb.tt" }

BrowserHarness.refreshing_scenario("save_fails", controllers: %w[deferred]) do
  UI::DeferredComponent.new(id: "note", src: "/failed_save/note").render_in(ActionController::Base.new.view_context) { "Counting" }
end

# server_state says how the next save goes wrong. Otherwise it is a word that shows which answer this is.
FAILED_SAVES = lambda do |env|
  _, area, name = env["PATH_INFO"].split("/")
  return BrowserHarness::APP.call(env) unless area == "failed_save" && name

  saving = env["REQUEST_METHOD"] == "POST"
  page = {"content-type" => "text/html"}
  case saving ? BrowserHarness.server_state : name.to_sym
  when :error_page then [500, page, ["Something went wrong"]]
  when :empty then [500, {}, []]
  when :sign_in then saving ? [303, {"location" => "/failed_save/sign_in"}, []] : [200, page, ["Sign in"]]
  when :stream then [422, {"content-type" => "text/vnd.turbo-stream.html"}, ['<turbo-stream action="append" targets="main"><template><p>Too long</p></template></turbo-stream>']]
  when :works then [204, {}, []]
  else
    [200, page, [<<~HTML]]
      <turbo-frame id="note"><p>Note #{BrowserHarness.server_state}</p><form action="/failed_save/save" method="post">
        <label>Text<input name="note"></label><button>Save</button></form>
        <form action="/failed_save/save" method="post"><button>Delete</button></form></turbo-frame>
    HTML
  end
end

class DeferredFailedSaveSystemTest < BrowserTestCase
  UNSURE = "We can't tell if that worked. Anything you typed is still here."

  def guarded = ""

  def setup = Capybara.app = FAILED_SAVES

  def teardown
    super
    Capybara.app = BrowserHarness::APP
  end

  def lose_the_connection(lost = true)
    page.driver.browser.page.command("Network.emulateNetworkConditions",
      offline: lost, latency: 0, downloadThroughput: -1, uploadThroughput: -1)
  end

  def give_an_answer_time_to_come = page.evaluate_async_script("setTimeout(arguments[0], 400)")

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

  def save_and_get(answer)
    visit_scenario("save_fails#{guarded}")
    find("p", text: "Note")
    wait_for_the_frame
    fill_in "Text", with: "harbor"
    BrowserHarness.server_state = answer
    click_button "Save"
  end

  %i[error_page empty sign_in].each do |answer|
    define_method("test_what_someone_typed_stays_when_a_save_gets_#{answer}") do
      save_and_get(answer)

      assert_selector "[role=alert]", exact_text: UNSURE
      assert_no_button "Try again"
      refresh_page("changed")
      give_an_answer_time_to_come

      assert_field "Text", with: "harbor"
      assert_selector "[role=alert]", exact_text: UNSURE
    end

    define_method("test_saving_again_works_after_#{answer}") do
      save_and_get(answer)
      find("[role=alert]", exact_text: UNSURE)
      BrowserHarness.server_state = :works
      click_button "Save"

      assert_selector "[role=alert]", exact_text: ""
      give_an_answer_time_to_come
      refresh_page("changed")

      assert_text "Note changed"
    end
  end

  def test_what_someone_typed_stays_after_a_failed_save_and_the_back_button
    save_and_get(:error_page)
    find("[role=alert]", exact_text: UNSURE)
    leave_and_come_back
    give_an_answer_time_to_come

    assert_field "Text", with: "harbor"
  end

  def test_the_part_updates_again_when_a_save_fails_and_then_works_after_the_back_button
    save_and_get(:error_page)
    find("[role=alert]", exact_text: UNSURE)
    leave_and_come_back
    find("p", text: "Note")
    wait_for_the_frame
    click_button "Save"
    find("[role=alert]", exact_text: UNSURE)
    BrowserHarness.server_state = :works
    click_button "Save"
    give_an_answer_time_to_come
    refresh_page("changed")

    assert_text "Note changed"
  end

  def test_a_button_that_fails_does_not_stop_updates
    visit_scenario("save_fails#{guarded}")
    find("p", text: "Note")
    wait_for_the_frame
    BrowserHarness.server_state = :error_page
    click_button "Delete"
    find("[role=alert]", exact_text: UNSURE)
    refresh_page("changed")

    assert_text "Note changed"
    assert_selector "[role=alert]", exact_text: ""
  end

  def test_a_save_that_never_reached_the_server_says_so_too
    save_and_get(:works)
    find("form:not([aria-busy])", text: "Save")
    page.execute_script("addEventListener('unhandledrejection', (event) => event.preventDefault())")
    fill_in "Text", with: "bridge"
    lose_the_connection
    click_button "Save"

    assert_selector "[role=alert]", exact_text: UNSURE
    assert_field "Text", with: "bridge"
  ensure
    lose_the_connection(false)
  end

  def test_an_error_sent_as_a_stream_speaks_for_itself
    save_and_get(:stream)

    assert_text "Too long"
    assert_selector "[role=alert]", exact_text: ""
    assert_field "Text", with: "harbor"
  end
end

class DeferredFailedSaveBesideAGuardSystemTest < DeferredFailedSaveSystemTest
  def guarded = "/guarded"
end
