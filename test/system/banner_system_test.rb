# frozen_string_literal: true

require "system_test_helper"
load_component "banner", "banner_component.rb.tt"

delete = %(<button onclick="window.__deleted = (window.__deleted || 0) + 1">Delete</button>)

{
  "banner/before_a_block" => ->(banner) { %(<a href="#">Home</a>#{banner}<script></script><section id="old" hidden>Old</section><section id="next">#{delete}</section>) },
  "banner/before_a_form" => ->(banner) { %(<div id="top">#{banner}</div><form id="next" onsubmit="window.__deleted = 1; return false"><input aria-label="Name"></form>) },
  "banner/before_a_button" => ->(banner) { %(<div id="around">#{banner}<button disabled>Later</button>#{delete}</div>) },
  "banner/down_the_page" => ->(banner) { %(<a href="#">Home</a><div style="height: 2000px">Tall</div>#{banner}#{delete}<div style="height: 2000px">Tall</div>) },
  "banner/before_a_tall_block" => ->(banner) { %(<div style="height: 2000px">Tall</div>#{banner}<div style="height: 2000px">Tall</div>) },
  "banner/last" => ->(banner) { %(<a href="#">Home</a><div id="around">#{banner}</div>) },
  "banner/in_a_dialog" => ->(banner) { %(<dialog id="around">#{banner}</dialog><p>#{delete}</p>) }
}.each do |name, page|
  BrowserHarness.scenario(name, controllers: %w[banner]) do
    view = ActionController::Base.new.view_context
    page.call(UI::BannerComponent.new("New prices in May", dismissible: true).render_in(view))
  end
end

class BannerSystemTest < BrowserTestCase
  # "place" is the empty spot that marks where the banner was.
  def focused = page.evaluate_script(<<~JS)
    document.activeElement.matches("[role=region][hidden] + span:empty") ? "place"
      : document.activeElement.ariaLabel || document.activeElement.textContent.trim()
  JS

  def deleted = page.evaluate_script("window.__deleted || 0")

  def tab_to_dismiss(scenario)
    visit_scenario(scenario)
    page.execute_script("document.querySelector('dialog')?.showModal()")
    press(:Tab) until focused == "Dismiss"
  end

  # Down, repeated as the keyboard does while it is held, then up.
  def hold(key, code)
    [false, true, true, true].each { |repeat| send_key("keyDown", key, code, autoRepeat: repeat, text: key) }
    send_key("keyUp", key, code)
  end

  def send_key(type, key, code, **options)
    page.driver.browser.page.command("Input.dispatchKeyEvent",
      type: type, key: (key == "\r") ? "Enter" : key, code: code, windowsVirtualKeyCode: key.ord, **options)
  end

  keys = {"enter" => ["\r", "Enter"], "space" => [" ", "Space"]}

  %w[before_a_block before_a_form before_a_button down_the_page last in_a_dialog].each do |where|
    keys.each do |name, (key, code)|
      define_method(:"test_holding_#{name}_on_a_banner_#{where}_dismisses_it_and_presses_nothing_else") do
        tab_to_dismiss("banner/#{where}")
        hold(key, code)

        assert_dismissed
        assert_equal ["place", 0], [focused, deleted]
        press(:Enter)

        assert_equal ["place", 0], [focused, deleted]
      end
    end
  end

  {
    "before_a_block" => [:Tab, "Delete"],
    "before_a_form" => [:Tab, "Name"],
    "before_a_button" => [:Tab, "Delete"],
    "down_the_page" => [:Tab, "Delete"],
    "last" => [[:shift, :Tab], "Home"]
  }.each do |where, (key, control)|
    define_method(:"test_tab_goes_on_from_a_banner_#{where}_and_the_page_is_as_it_was") do
      tab_to_dismiss("banner/#{where}")
      page.execute_script("window.__page = document.querySelector('main').cloneNode(true)")
      press(:Enter)

      assert_dismissed
      press(key)

      assert_equal control, focused
      wait_a_moment
      page.execute_script("window.__page.querySelector('[role=region]').hidden = true")

      assert page.evaluate_script("document.querySelector('main').isEqualNode(window.__page)")
    end
  end

  def test_the_page_does_not_scroll
    tab_to_dismiss("banner/before_a_tall_block")
    before = page.evaluate_script("window.scrollY")
    press(:Enter)

    assert_dismissed
    refute_equal 0, before
    assert_equal before, page.evaluate_script("window.scrollY")
  end

  # Leaving the window blurs the place, but it still has the page's focus.
  def test_the_place_is_kept_while_the_window_is_left
    tab_to_dismiss("banner/before_a_block")
    press(:Enter)

    assert_dismissed
    page.execute_script("document.activeElement.dispatchEvent(new FocusEvent('blur'))")
    wait_a_moment

    assert_equal "place", focused
  end

  def test_dismissing_with_the_mouse_focuses_nothing_else
    visit_scenario("banner/before_a_block")
    find("button[aria-label=Dismiss]").click

    assert_dismissed

    assert_equal "BODY", page.evaluate_script("document.activeElement.tagName")
    assert_no_selector "main span:empty", visible: :all
  end

  def test_axe_is_clean_after_dismissing
    tab_to_dismiss("banner/before_a_form")
    press(:Enter)

    assert_dismissed

    assert_axe_clean
  end

  private

  # The place goes just after focus leaves it.
  def wait_a_moment = page.evaluate_async_script("setTimeout(arguments[0], 20)")

  def assert_dismissed
    assert_no_text "New prices in May"
    assert_no_stimulus_errors
  end
end
