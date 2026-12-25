# frozen_string_literal: true

require "system_test_helper"
%w[skeleton button label combobox deferred].each { |name| load_component name, "#{name}_component.rb.tt" }

# What the part holds, by name. Each way of saving answers without loading the part again.
SAVING_PARTS = {
  "stream" => '<form id="note" action="/saving/stream" method="post"><label>Text<input name="note"></label><button>Save</button></form>',
  "replaced" => '<form id="note" action="/saving/replaced" method="post"><label>Text<input name="note"></label><button>Save</button></form>',
  "empty" => '<form action="/saving/empty" method="post"><label>Text<input name="note"></label><button>Save</button></form>',
  "top" => '<form action="/saving/top" method="post" data-turbo-frame="_top"><label>Text<input name="note"></label><button>Save</button></form>',
  "row" => '<turbo-frame id="row"><form action="/saving/row" method="post"><label>Text<input name="note"></label><button>Save</button></form></turbo-frame>',
  "two" => '<form action="/saving/empty" method="post"><label>Text<input name="note"></label><button>Save</button></form>
            <form action="/saving/empty" method="post"><label>Other<input name="other"></label></form>',
  "outside" => '<label>Text<input name="note"></label><form action="/saving/empty" method="post"><button>Save</button></form>',
  "press" => '<form action="/saving/refused" method="post"><button>Save</button></form>',
  "reset" => '<form><label>Text<input name="note"></label><button type="reset">Save</button></form>',
  "script" => '<form><input type="hidden" name="size"><button type="button">Pick</button></form>'
}.freeze

SAVING_STREAM = '<turbo-stream action="%s" target="note"><template><p>Saved</p></template></turbo-stream>'

# server_state is :slow, or a word that shows which answer this is.
SAVING_PAGES = lambda do |env|
  _, area, name = env["PATH_INFO"].split("/")
  return BrowserHarness::APP.call(env) unless area == "saving"

  sleep 0.02 while env["REQUEST_METHOD"] == "POST" && BrowserHarness.server_state == :slow
  case (env["REQUEST_METHOD"] == "POST") ? name : "part"
  when "stream", "replaced"
    [200, {"content-type" => "text/vnd.turbo-stream.html"}, [format(SAVING_STREAM, (name == "stream") ? "after" : "replace")]]
  when "empty" then [204, {}, []]
  when "top" then [303, {"location" => "/saves/top"}, []]
  when "row" then [200, {"content-type" => "text/html"}, ['<turbo-frame id="row">Saved</turbo-frame>']]
  when "refused" then [422, {"content-type" => "text/html"}, ["<turbo-frame id='part'><p>Not now</p>#{SAVING_PARTS["press"]}</turbo-frame>"]]
  else
    inside = SAVING_PARTS[name] || UI::ComboboxComponent.new(name: "fruit", label: "Fruit",
      options: [{label: "Apple", value: "apple"}, {label: "Pear", value: "pear"}]).render_in(ActionController::Base.new.view_context)
    [200, {"content-type" => "text/html"}, ["<turbo-frame id='part'><p>News #{BrowserHarness.server_state}</p>#{inside}</turbo-frame>"]]
  end
end

[*SAVING_PARTS.keys, "combobox"].each do |name|
  BrowserHarness.refreshing_scenario("saves/#{name}", controllers: %w[deferred combobox],
    modules: %w[overlays/top_layer keyboard/keyboard_nav combobox/combobox_filter]) do
    UI::DeferredComponent.new(id: "part", src: "/saving/#{name}").render_in(ActionController::Base.new.view_context) { "Counting" }
  end
end

class DeferredSavingSystemTest < BrowserTestCase
  def guarded = ""

  def setup = Capybara.app = SAVING_PAGES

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

  def open_part(name)
    BrowserHarness.server_state = nil
    visit_scenario("saves/#{name}#{guarded}")
    find("p", text: "News")
    wait_for_the_frame
  end

  def give_an_answer_time_to_come = page.evaluate_async_script("setTimeout(arguments[0], 400)")

  def refresh_brings_news?
    refresh_page("changed")
    page.has_text?("News changed", wait: 1)
  end

  # What the page reports when a field changes by script, with nobody touching it.
  def announce(event, selector)
    page.execute_script("document.querySelector(arguments[1]).dispatchEvent(new Event(arguments[0], { bubbles: true }))", event, selector)
  end

  %w[stream replaced empty top row reset].each do |name|
    define_method("test_the_part_updates_again_after_saving_with_#{name}") do
      open_part(name)
      fill_in "Text", with: "harbor"

      refute_predicate self, :refresh_brings_news?
      click_button "Save"
      give_an_answer_time_to_come

      assert_predicate self, :refresh_brings_news?
    end
  end

  def test_saving_one_form_keeps_what_someone_typed_in_another
    open_part("two")
    fill_in "Other", with: "bridge"
    fill_in "Text", with: "harbor"
    click_button "Save"
    give_an_answer_time_to_come

    refute_predicate self, :refresh_brings_news?
    assert_field "Other", with: "bridge"
  end

  def test_saving_a_form_keeps_what_someone_typed_in_a_field_outside_it
    open_part("outside")
    fill_in "Text", with: "harbor"
    click_button "Save"
    give_an_answer_time_to_come

    refute_predicate self, :refresh_brings_news?
    assert_field "Text", with: "harbor"
  end

  def test_what_someone_types_while_a_save_is_on_its_way_stays
    open_part("empty")
    fill_in "Text", with: "harbor"
    BrowserHarness.server_state = :slow
    click_button "Save"
    find("form[aria-busy]")
    fill_in "Text", with: "harbor plans"
    BrowserHarness.server_state = nil
    give_an_answer_time_to_come

    refute_predicate self, :refresh_brings_news?
    assert_field "Text", with: "harbor plans"
  end

  def test_a_refused_button_does_not_stop_updates
    open_part("press")
    click_button "Save"

    assert_text "Not now"
    assert_predicate self, :refresh_brings_news?
  end

  def test_what_someone_picks_in_a_combobox_stays
    open_part("combobox")
    find("[role=combobox]").click
    find("[role=option]", text: "Pear").click

    refute_predicate self, :refresh_brings_news?
    assert_equal "pear", find("input[name=fruit]", visible: :all).value
  end

  %w[change lexxy:change].each do |event|
    define_method("test_what_a_script_fills_in_for_someone_stays_after_#{event.tr(":", "_")}") do
      open_part("script")
      click_button "Pick"
      announce(event, "[name=size]")

      refute_predicate self, :refresh_brings_news?
    end

    define_method("test_a_field_that_sends_#{event.tr(":", "_")}_as_it_starts_does_not_stop_updates") do
      open_part("script")
      announce(event, "[name=size]")

      assert_predicate self, :refresh_brings_news?
    end
  end
end

class DeferredSavingBesideAGuardSystemTest < DeferredSavingSystemTest
  def guarded = "/guarded"
end
