# frozen_string_literal: true

require "system_test_helper"
load_component "button", "button_component.rb.tt"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"
load_component "sensitive_input", "sensitive_input_component.rb.tt"

def secret_and_city
  view = ActionController::Base.new.view_context
  UI::SensitiveInputComponent.new(name: "api_key", label: "API key", value: BrowserHarness.server_state).render_in(view) +
    view.label_tag(:city, "City") + view.text_field_tag(:city)
end

frame = ->(content) { %(<turbo-frame id="step" data-turbo-action="advance">#{content}</turbo-frame>) }
link = '<a href="/back/step_two">Next</a>'
{
  "back/sensitive_input" => -> { secret_and_city },
  "back/inside_a_frame" => -> { frame.call("#{secret_and_city}#{link}") },
  "back/beside_a_frame" => -> { secret_and_city + frame.call(link).html_safe },
  "back/step_two" => -> { sleep(0.5) && frame.call("Step two") },
  "back/between_steps" => -> { secret_and_city + frame.call('<a href="/back/beside_a_frame">Start</a>').html_safe },
  "back/filtered" => -> { secret_and_city + frame.call(%(<a href="?q=1" data-turbo-action="replace">Filter</a> #{link})).html_safe },
  "back/in_a_form" => -> { "<form>#{secret_and_city}</form>#{frame.call(link)}" },
  "back/permanent" => -> { "<div id='kept' data-turbo-permanent>#{secret_and_city}</div>#{frame.call(link)}" },
  "back/permanent_in_a_frame" => -> { frame.call("<div id='kept' data-turbo-permanent>#{secret_and_city}</div><a href='/back/permanent_step_two'>Next</a>") },
  "back/permanent_step_two" => -> { frame.call("<div id='kept' data-turbo-permanent>#{secret_and_city}</div>Step two") },
  "back/reloading_frame" => -> { %(<turbo-frame id="form" refresh="morph" src="/back/reloaded">#{secret_and_city}</turbo-frame>) },
  "back/reloaded" => -> { %(<turbo-frame id="form">#{secret_and_city}</turbo-frame>) }
}.each { |name, body| BrowserHarness.refreshing_scenario(name, controllers: %w[sensitive-input], &body) }

# Someone else may be at the screen when the page comes back.
class SensitiveInputBackSystemTest < BrowserTestCase
  def open_page(name = "sensitive_input", value: nil)
    BrowserHarness.server_state = value
    visit_scenario("back/#{name}")
  end

  def input = find_field("API key")

  def show
    find("button[aria-label='Show API key']").click
    find("input[name=api_key][type=text]")
  end

  def hide = find("button[aria-label='Hide API key']").click

  # What Turbo itself reads from the page's head.
  def cache_rule = page.evaluate_script("Turbo.session.view.snapshot.cacheControlValue")

  def assert_masked(value)
    assert_no_selector "button[aria-label='Hide API key']"
    assert_selector "button[aria-label='Show API key']", exact_text: "Show"
    assert_equal ["password", value], [input[:type], input.value]
    assert_no_stimulus_errors
  end

  # Every page Turbo kept: its HTML, and what its fields hold.
  def kept_by_turbo
    page.evaluate_script(<<~JS)
      Object.values(Turbo.session.view.snapshotCache.snapshots).map(({ element }) =>
        element.outerHTML + Array.from(element.querySelectorAll("input"), (input) => input.value)).join()
    JS
  end

  def test_a_typed_secret_is_gone_and_masked_and_turbo_never_had_it
    open_page
    input.send_keys "s3cret"
    show
    leave_and_come_back

    assert_masked ""
    assert_includes kept_by_turbo, "api_key"
    refute_includes kept_by_turbo, "s3cret"
  end

  # Turbo empties the password fields it keeps, and an empty field would overwrite the saved secret.
  def test_a_secret_from_the_server_comes_back_from_the_server_and_masked
    open_page(value: "s3cret")
    show
    leave_and_come_back

    assert_masked "s3cret"
    refute_includes kept_by_turbo, "s3cret"
  end

  def test_turbo_never_has_a_secret_that_came_with_a_refresh
    open_page
    refresh_page("s3cret")
    show
    leave_and_come_back

    assert_masked "s3cret"
    refute_includes kept_by_turbo, "s3cret"
  end

  def test_other_text_on_the_page_is_there_after_the_back_button
    open_page
    fill_in "City", with: "Oslo"
    input.send_keys "s3cret"
    show
    leave_and_come_back

    assert_masked ""
    assert_field "City", with: "Oslo"
  end

  # Turbo copies the page when the link in the frame is clicked, and the frame again when it changes.
  ways_to_leave = {
    "shown" => [true, nil], "masked" => [false, nil],
    "shown_while_the_frame_loads" => [false, :show], "hidden_while_the_frame_loads" => [true, :hide]
  }
  %w[inside beside].each do |place|
    ways_to_leave.each do |state, (shown, meanwhile)|
      define_method(:"test_turbo_never_has_a_secret_#{place}_a_frame_that_moves_on_#{state}") do
        open_page("#{place}_a_frame")
        input.send_keys "s3cret"
        show if shown
        click_link "Next"

        assert_selector "turbo-frame[busy]"
        send(meanwhile) if meanwhile

        assert_step_two_and_back
      end
    end
  end

  %w[inside beside].each do |place|
    define_method(:"test_turbo_never_has_a_secret_from_the_server_#{place}_a_frame_that_moves_on") do
      open_page("#{place}_a_frame", value: "s3cret")
      click_link "Next"

      assert_step_two_and_back("s3cret")
    end
  end

  def assert_step_two_and_back(value = "")
    assert_text "Step two"
    page.evaluate_async_script("setTimeout(arguments[0], 200)")

    refute_includes kept_by_turbo, "s3cret"
    page.go_back

    assert_link "Next"
    assert_masked value
    refute_includes kept_by_turbo, "s3cret"
  end

  # Turbo writes the page's head again at every step, and leaves out what the new page doesn't have.
  def test_turbo_never_has_a_secret_from_the_server_after_two_steps
    open_page("between_steps", value: "s3cret")
    click_link "Start"

    # Turbo clears `busy` before it is done, and a click before that stops the first request.
    link = find_link("Next")
    page.evaluate_async_script("document.querySelector('turbo-frame').loaded.then(arguments[0])")
    link.click

    assert_step_two_and_back("s3cret")
  end

  def test_turbo_never_has_a_secret_that_is_shown_while_a_frame_filters_the_page
    open_page("filtered")
    input.send_keys "s3cret"
    show
    page.execute_script("addEventListener('turbo:render', () => { window.__rendered = true })")
    click_link "Filter"
    Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("window.__rendered") }
    click_link "Next"

    assert_step_two_and_back
  end

  def test_turbo_never_has_a_shown_secret_in_a_form_the_app_keeps_from_a_refresh
    open_page("in_a_form")
    page.execute_script(<<~JS)
      document.querySelector("form").addEventListener("turbo:before-morph-element", (event) => event.preventDefault())
    JS
    show_refresh_and_move_on
  end

  # The field itself never leaves the page here, so it still holds what was typed.
  def test_turbo_never_has_a_shown_secret_in_a_permanent_element
    open_page("permanent")
    show_refresh_and_move_on(after_back: "s3cret")
  end

  {"typed" => nil, "from_the_server" => "s3cret"}.each do |origin, value|
    define_method(:"test_a_secret_#{origin}_stays_in_a_permanent_element_when_its_frame_moves_on") do
      open_page("permanent_in_a_frame", value: value)
      value ? show : input.send_keys("s3cret")
      click_link "Next"

      assert_text "Step two"
      page.evaluate_async_script("setTimeout(arguments[0], 200)")

      assert_masked "s3cret"
      assert_equal value.to_s, input.evaluate_script("this.defaultValue")
      refute_includes kept_by_turbo, "s3cret"
    end
  end

  def show_refresh_and_move_on(after_back: "")
    input.send_keys "s3cret"
    show
    refresh_page

    assert_equal ["text", "s3cret"], [input[:type], input.value]
    click_link "Next"

    assert_step_two_and_back(after_back)
  end

  # An app can hold a refresh back, for an animation say. The head is the new page's by then.
  def test_turbo_never_has_a_secret_when_a_frame_moves_on_before_a_refresh_is_done
    open_page("beside_a_frame")
    input.send_keys "s3cret"
    show
    page.evaluate_async_script(<<~JS)
      const hold = (event) => { event.preventDefault(); setTimeout(arguments[0]) }
      addEventListener("turbo:before-render", hold, { once: true })
      Turbo.session.refresh(location.href)
    JS
    click_link "Next"

    assert_text "Step two"
    page.evaluate_async_script("setTimeout(arguments[0], 200)")

    refute_includes kept_by_turbo, "s3cret"
  end

  def test_a_cache_rule_that_comes_with_a_refresh_counts_once_the_secret_is_masked
    open_page
    show
    with_in_the_head('<meta name="turbo-cache-control" content="no-cache">') { refresh_page }
    hide

    assert_equal "no-cache", cache_rule
  end

  def test_a_cache_rule_the_app_puts_last_does_not_let_turbo_keep_a_shown_secret
    open_page
    show
    page.execute_script(<<~JS)
      document.head.insertAdjacentHTML("beforeend", '<meta name="turbo-cache-control" content="no-preview">')
    JS

    assert_equal "no-cache", cache_rule
    hide

    assert_equal "no-preview", cache_rule
  end

  # The page would hang if neither side gave up.
  {
    "removes_the_tag" => "document.querySelector('[data-sensitive-input-tag]')?.remove()",
    "puts_its_own_tag_last" => "if (document.head.lastElementChild !== own) document.head.append(own)"
  }.each do |habit, script|
    define_method(:"test_turbo_never_has_a_secret_when_a_script_of_the_apps_always_#{habit}") do
      open_page("beside_a_frame", value: "s3cret")
      page.execute_script(<<~JS)
        const own = Object.assign(document.createElement("meta"), { name: "turbo-cache-control", content: "no-preview" })
        document.head.append(own)
        window.__rewrites = 0
        new MutationObserver(() => { if (window.__rewrites++ < 2000) { #{script} } }).observe(document.head, { childList: true })
        document.head.append(document.createElement("meta"))
      JS

      assert_operator page.evaluate_script("window.__rewrites"), :<, 200
      assert_no_selector "button[aria-label$='API key']"
      assert_equal ["password", "s3cret"], [input[:type], input.value]
      refresh_page("n3w s3cret")

      assert_equal ["password", "n3w s3cret"], [input[:type], input.value]
      click_link "Next"

      assert_text "Step two"
      page.evaluate_async_script("setTimeout(arguments[0], 200)")

      assert_includes kept_by_turbo, "api_key"
      refute_includes kept_by_turbo, "s3cret"
    end
  end

  def test_a_field_that_has_left_the_page_leaves_the_head_alone
    open_page(value: "s3cret")
    page.evaluate_async_script(<<~JS)
      document.querySelector("[data-controller=sensitive-input]").remove()
      setTimeout(() => { document.head.append(document.createElement("meta")); setTimeout(arguments[0], 50) }, 50)
    JS

    assert_equal "", cache_rule
  end

  # Turbo reads the rule, says that it will copy the page, and copies it a moment later.
  # The new page is held back, or the old one is out of the document, and masked, by then.
  def test_turbo_never_has_a_secret_that_is_shown_just_before_the_copy
    open_page
    input.send_keys "s3cret"
    page.evaluate_async_script(<<~JS)
      addEventListener("turbo:before-cache", () => document.querySelector("button").click())
      addEventListener("turbo:before-render", (event) => { event.preventDefault(); setTimeout(arguments[0], 100) })
      Turbo.visit("/elsewhere")
    JS

    assert_selector "button[aria-label='Hide API key']"
    assert_includes kept_by_turbo, "api_key"
    refute_includes kept_by_turbo, "s3cret"
  end

  {"replaces" => "", "morphs" => 'method="morph"'}.each do |change, method|
    define_method(:"test_turbo_never_has_a_secret_in_a_field_that_a_stream_#{change}") do
      open_page
      page.execute_script(<<~JS)
        const field = document.querySelector("input[name=api_key]").cloneNode()
        field.setAttribute("value", "s3cret")
        Turbo.renderStreamMessage(`<turbo-stream action="replace" #{method} target="${field.id}">
          <template>${field.outerHTML}</template></turbo-stream>`)
      JS

      assert_field "API key", with: "s3cret"
      assert_equal "no-cache", cache_rule
    end
  end

  # Turbo copies the frame here too, and only then says that it will morph it.
  def test_a_frame_that_reloads_with_a_morph_keeps_the_secret_as_it_was_left
    open_page("reloading_frame")
    wait_for_the_frame
    input.send_keys "s3cret", :left
    show
    reload_the_frame

    assert_equal ["text", "s3cret", 5], [input[:type], input.value, input.evaluate_script("this.selectionStart")]
    assert_selector "button[aria-label='Hide API key']"
    leave_and_come_back
    wait_for_the_frame

    assert_masked ""
    refute_includes kept_by_turbo, "s3cret"
  end

  def test_a_field_nobody_typed_in_follows_the_server_when_its_frame_reloads_with_a_morph
    open_page("reloading_frame", value: "old")
    wait_for_the_frame
    BrowserHarness.server_state = "new"
    reload_the_frame

    assert_masked "new"
  end

  def wait_for_the_frame = page.has_selector?("turbo-frame[complete]") || raise("the frame hasn't loaded")

  def reload_the_frame
    page.evaluate_async_script(<<~JS)
      document.addEventListener("turbo:frame-load", () => setTimeout(arguments[0], 50), { once: true })
      document.querySelector("turbo-frame").reload()
    JS
  end

  # Every page from here on has this in its head too.
  def with_in_the_head(html)
    plain = BrowserHarness.method(:page)
    BrowserHarness.define_singleton_method(:page) { |scenario| plain.call(scenario).sub("</head>", "#{html}</head>") }
    yield
  ensure
    BrowserHarness.define_singleton_method(:page, plain)
  end

  def test_a_page_whose_secret_is_masked_again_is_kept_when_a_frame_moves_on
    open_page("beside_a_frame")
    fill_in "City", with: "Oslo"
    input.send_keys "s3cret"
    show
    hide
    click_link "Next"

    assert_step_two_and_back

    assert_field "City", with: "Oslo"
  end

  def test_a_cache_rule_of_the_apps_own_is_as_it_was_once_the_secret_is_masked
    open_page
    page.execute_script("Turbo.cache.exemptPageFromPreview()")
    show

    assert_equal "no-cache", cache_rule
    hide

    assert_equal "no-preview", cache_rule
  end

  def test_a_cache_rule_the_app_sets_while_the_secret_is_shown_counts_once_it_is_masked
    open_page
    show
    page.execute_script("Turbo.cache.resetCacheControl()")

    assert_equal "no-cache", cache_rule
    page.execute_script("Turbo.cache.exemptPageFromCache()")
    hide

    assert_equal "no-cache", cache_rule
  end

  def test_a_secret_that_is_taken_out_of_the_page_is_masked
    open_page
    input.send_keys "s3cret"
    show
    page.evaluate_async_script(<<~JS)
      const field = document.querySelector("[data-controller=sensitive-input]")
      field.remove()
      setTimeout(() => { document.querySelector("main").append(field); setTimeout(arguments[0], 50) }, 50)
    JS

    assert_masked "s3cret"
    assert_equal "", cache_rule
  end

  # The browser keeps the whole page in memory when the person leaves it without Turbo.
  # Since 159.0.8154.112, Chrome often doesn't if the cursor is still in a text field.
  def leave_without_turbo_and_come_back
    page.execute_script("document.activeElement.blur()")
    page.execute_script("addEventListener('pageshow', ({ persisted }) => { window.__persisted = persisted })")
    page.execute_script("location.href = '/elsewhere'")
    page.has_text?("Another page") || raise("still on the page")
    page.go_back
    page.has_no_text?("Another page") || raise("still on the other page")
    page.evaluate_script("window.__persisted") || raise("the browser loaded the page again")
  end

  def test_a_typed_secret_is_gone_when_the_browser_kept_the_page
    open_page
    fill_in "City", with: "Oslo"
    input.send_keys "s3cret"
    show
    leave_without_turbo_and_come_back

    assert_masked ""
    assert_field "City", with: "Oslo"
  end

  def test_a_secret_from_the_server_is_masked_when_the_browser_kept_the_page
    open_page(value: "s3cret")
    input.send_keys "!"
    show
    leave_without_turbo_and_come_back

    assert_masked "s3cret"
  end
end
