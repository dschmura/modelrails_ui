# frozen_string_literal: true

require "system_test_helper"
%w[skeleton button deferred].each { |name| load_component name, "#{name}_component.rb.tt" }

%i[lazy eager].each do |loading|
  BrowserHarness.refreshing_scenario("sent_back_#{loading}", controllers: %w[deferred]) do
    view = ActionController::Base.new.view_context
    deferred = UI::DeferredComponent.new(id: "note", src: "/sent_back/note", loading: loading).render_in(view) { "Counting" }
    view.safe_join([deferred, <<~HTML.html_safe])
      <script>
        window.heard = []
        new MutationObserver(([{ target }]) => window.heard.push(target.textContent))
          .observe(document.querySelector("[role=alert]"), { childList: true })
      </script>
    HTML
  end
end

# The script comes when the test says so, after the answer.
BrowserHarness.refreshing_scenario("sent_back_early", controllers: %w[deferred]) do
  UI::DeferredComponent.new(id: "note", src: "/sent_back/note").render_in(ActionController::Base.new.view_context) { "Counting" }
    .sub('data-controller="deferred"', "").html_safe
end

# The script comes as soon as Turbo has drawn the answer.
BrowserHarness.refreshing_scenario("sent_back_drawing", controllers: %w[deferred]) do
  view = ActionController::Base.new.view_context
  deferred = UI::DeferredComponent.new(id: "note", src: "#{BrowserHarness.server_state[:host]}/sent_back/#{BrowserHarness.server_state[:part]}", loading: :eager).render_in(view) { "Counting" }
  view.safe_join([deferred.sub('data-controller="deferred"', "").html_safe, <<~HTML.html_safe])
    <script>
      const frame = document.querySelector("[data-deferred-target=frame]")
      new MutationObserver((_, observer) => {
        observer.disconnect()
        frame.parentElement.dataset.controller = "deferred"
      }).observe(frame, { childList: true })
    </script>
  HTML
end

# Its address is written in full, as visits_url does.
BrowserHarness.refreshing_scenario("sent_back_full", controllers: %w[deferred]) do
  UI::DeferredComponent.new(id: "note", src: "#{BrowserHarness.server_state[:host]}/sent_back/whole_page")
    .render_in(ActionController::Base.new.view_context) { "Counting" }
end

BrowserHarness.refreshing_scenario("sent_back_full_early", controllers: %w[deferred]) do
  UI::DeferredComponent.new(id: "note", src: "#{BrowserHarness.server_state[:host]}/sent_back/#{BrowserHarness.server_state[:part]}")
    .render_in(ActionController::Base.new.view_context) { "Counting" }.sub('data-controller="deferred"', "").html_safe
end

# Refuses by going back to the page it was asked from, as many apps do. server_state is :refused, or
# a word that shows which answer this is.
SENDS_BACK = lambda do |env|
  _, area, name = env["PATH_INFO"].split("/")
  return BrowserHarness::APP.call(env) unless area == "sent_back"

  SENT_BACK_ASKED << name
  html = {"content-type" => "text/html"}
  return [404, html, [BrowserHarness.page(BrowserHarness::SCENARIOS["sent_back_full"])]] if name == "whole_page"
  return [200, html, ['<turbo-frame id="note"></turbo-frame>']] if name == "empty"
  return [303, {"location" => env["HTTP_REFERER"]}, []] if BrowserHarness.server_state == :refused || name == "gone"
  return [200, html, ['<turbo-frame id="inner">Inside</turbo-frame>']] if name == "inner"

  inside = UI::DeferredComponent.new(id: "inner", src: "/sent_back/inner").render_in(ActionController::Base.new.view_context) { "Counting more" }
  [200, html, [<<~HTML]]
    <turbo-frame id="note"><p>Note #{BrowserHarness.server_state}</p><a href="/sent_back/gone">More</a>
      <form action="/sent_back/save" method="post"><label>Text<input name="note"></label><button>Save</button></form>
      #{inside if BrowserHarness.server_state == :nested}</turbo-frame>
  HTML
end
SENT_BACK_ASKED = []

class DeferredRedirectedBackSystemTest < BrowserTestCase
  FAILED = "This section couldn't load."
  UNSURE = "We can't tell if that worked. Anything you typed is still here."

  def scenario = "sent_back_lazy"

  def setup
    SENT_BACK_ASKED.clear
    Capybara.app = SENDS_BACK
  end

  def teardown
    super
    Capybara.app = BrowserHarness::APP
  end

  # Long enough for a second question to show, if there is one.
  def give_an_answer_time_to_come = page.evaluate_async_script("setTimeout(arguments[0], 500)")

  def open_refused
    BrowserHarness.server_state = :refused
    visit_scenario(scenario)
    find("[role=alert]", exact_text: FAILED)
    give_an_answer_time_to_come
  end

  def open_loaded
    BrowserHarness.server_state = "one"
    visit_scenario(scenario)
    find("p", text: "Note one")
    give_an_answer_time_to_come
  end

  def heard = page.evaluate_script("window.heard.filter(Boolean)")

  def test_a_part_that_is_refused_says_so_and_can_be_tried_again
    open_refused

    assert_no_text "Counting"
    assert_selector "[role=status]", exact_text: ""
    assert_equal [[FAILED], %w[note]], [heard, SENT_BACK_ASKED]
    BrowserHarness.server_state = "two"
    click_button "Try again"

    assert_text "Note two"
    assert_no_button "Try again"
    assert_selector "[role=alert]", exact_text: ""
  end

  def test_trying_again_and_being_refused_again_says_so_again
    open_refused
    find_button("Try again").execute_script("this.focus()")
    press(:Enter)
    give_an_answer_time_to_come

    assert_equal [[FAILED, FAILED], %w[note note]], [heard, SENT_BACK_ASKED]
    assert_equal "Try again", page.evaluate_script("document.activeElement.textContent.trim()")
  end

  def test_a_refused_refresh_keeps_what_had_loaded_and_a_later_one_brings_news
    open_loaded
    2.times do
      refresh_page(:refused)
      give_an_answer_time_to_come
    end

    assert_text "Note one"
    assert_no_text "Counting"
    assert_equal [[FAILED], 3], [heard, SENT_BACK_ASKED.size]
    refresh_page("two")

    assert_text "Note two"
    assert_selector "[role=alert]", exact_text: ""
  end

  def test_what_someone_typed_stays_when_a_refresh_is_refused
    open_loaded
    refresh_page(:refused)
    find("[role=alert]", exact_text: FAILED)
    fill_in "Text", with: "harbor"
    refresh_page(:refused)
    give_an_answer_time_to_come

    assert_field "Text", with: "harbor"
    assert_text "Note one"
  end

  def test_a_link_inside_that_is_refused_keeps_what_was_there
    open_loaded
    click_link "More"

    assert_selector "[role=alert]", exact_text: FAILED
    assert_text "Note one"
  end

  # A save that worked and one that was refused both go back to the page. Nobody can tell which.
  def test_a_save_that_leads_back_to_the_page_keeps_what_someone_typed
    open_loaded
    fill_in "Text", with: "harbor"
    BrowserHarness.server_state = :refused
    click_button "Save"

    assert_selector "[role=alert]", exact_text: UNSURE
    assert_field "Text", with: "harbor"
    assert_no_button "Try again"
    give_an_answer_time_to_come
    refresh_page("two")
    give_an_answer_time_to_come

    assert_field "Text", with: "harbor"
  end

  def test_the_back_button_asks_the_first_address_again
    open_refused
    BrowserHarness.server_state = "two"
    leave_and_come_back

    assert_text "Note two"
    assert_selector "[role=alert]", exact_text: ""
  end

  def test_the_back_button_keeps_what_had_loaded_before_it_was_refused
    open_loaded
    refresh_page(:refused)
    find("[role=alert]", exact_text: FAILED)
    leave_and_come_back
    give_an_answer_time_to_come

    assert_text "Note one"
    assert_no_text "Counting"
  end

  def test_a_deferred_part_inside_the_answer_still_loads
    BrowserHarness.server_state = :nested
    visit_scenario(scenario)

    assert_text "Note nested"
    assert_text "Inside"
    assert_selector "[role=alert]", exact_text: "", count: 2
    assert_no_stimulus_errors
  end
end

class DeferredEagerRedirectedBackSystemTest < DeferredRedirectedBackSystemTest
  def scenario = "sent_back_eager"
end

class DeferredRedirectedBackBesideAGuardSystemTest < DeferredRedirectedBackSystemTest
  def scenario = "sent_back_lazy/guarded"
end

class DeferredPlaceholderAnswerSystemTest < BrowserTestCase
  def setup = Capybara.app = SENDS_BACK

  def teardown
    super
    Capybara.app = BrowserHarness::APP
  end

  def refuse_before_the_script
    BrowserHarness.server_state = :refused
    visit_scenario("sent_back_early")
    find("turbo-frame[complete]", text: "Counting")
    start_the_script
  end

  def start_the_script
    page.execute_script("document.querySelector('[data-deferred-target=frame]').parentElement.dataset.controller = 'deferred'")
  end

  def empty_before_the_script(part)
    BrowserHarness.server_state = {host: page.server.base_url, part: part}
    visit_scenario("sent_back_full_early")

    assert_selector "turbo-frame[complete]", exact_text: "", visible: :all
    start_the_script
  end

  def test_an_answer_that_came_before_the_script_shows_the_message_too
    refuse_before_the_script

    assert_selector "[role=alert]", text: "couldn't load"
    assert_no_text "Counting"
    BrowserHarness.server_state = "two"
    click_button "Try again"

    assert_text "Note two"
  end

  # Turbo draws an answer, waits for two repaints, and only then calls the frame complete.
  def start_the_script_while_drawing(part)
    BrowserHarness.server_state = {host: page.server.base_url, part: part}
    visit_scenario("sent_back_drawing")
  end

  def test_an_answer_that_is_being_drawn_as_the_script_starts_shows_the_message_too
    start_the_script_while_drawing("gone")

    assert_selector "[role=alert]", text: "couldn't load"
    assert_button "Try again"
    assert_no_text "Counting"
  end

  def test_an_answer_that_is_the_page_itself_and_is_being_drawn_shows_the_message_too
    start_the_script_while_drawing("whole_page")

    assert_selector "[role=alert]", text: "couldn't load"
    assert_button "Try again"
  end

  def test_a_part_with_nothing_in_it_that_is_being_drawn_is_not_a_failure
    start_the_script_while_drawing("empty")

    assert_selector "turbo-frame[complete][refresh=morph]", visible: :all
    assert_selector "[role=alert]", exact_text: "", visible: :all
    assert_no_button "Try again"
  end

  def test_the_back_button_asks_the_first_address_again_after_an_early_answer
    refuse_before_the_script
    find("[role=alert]", text: "couldn't load")
    BrowserHarness.server_state = "two"
    leave_and_come_back

    assert_text "Note two"
  end

  # Turbo empties a frame whose answer asks for the address it came from.
  def test_an_answer_that_is_the_page_itself_shows_the_message_too
    BrowserHarness.server_state = {host: page.server.base_url}
    visit_scenario("sent_back_full")

    assert_selector "[role=alert]", text: "couldn't load"
    assert_button "Try again"
  end

  def test_an_answer_that_is_the_page_itself_shows_the_message_before_the_script_too
    empty_before_the_script("whole_page")

    assert_selector "[role=alert]", text: "couldn't load"
    assert_button "Try again"
  end

  def test_a_part_with_nothing_in_it_is_not_a_failure_before_the_script
    empty_before_the_script("empty")

    assert_selector "turbo-frame[complete][refresh=morph]", visible: :all

    assert_selector "[role=alert]", exact_text: "", visible: :all
    assert_no_button "Try again"
  end
end
