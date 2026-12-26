# frozen_string_literal: true

require "system_test_helper"
load_component "button", "button_component.rb.tt"
load_component "scroll_area", "scroll_area_component.rb.tt"
load_component "code_block", "code_block_component.rb.tt"

module CodeBlockCopy
  # Quotes, markup, a tab, a Windows line break, and blank lines at both ends.
  SOURCE = "\n<a href=\"/x\">it's &amp; &</a>\n\ttab\r\nend  \n\n"

  def self.block(**options)
    UI::CodeBlockComponent.new(code: SOURCE, language: "html", **options).render_in(ActionController::Base.new.view_context)
  end
end

BrowserHarness.scenario("code_block/copy", controllers: %w[copy]) { CodeBlockCopy.block }
BrowserHarness.scenario("code_block/copy_titled", controllers: %w[copy]) { CodeBlockCopy.block(title: "index.html") }
BrowserHarness.scenario("code_block/two", controllers: %w[copy]) { CodeBlockCopy.block(code: "one") + CodeBlockCopy.block(code: "two") }
BrowserHarness.scenario("code_block/no_button", controllers: %w[copy]) do
  CodeBlockCopy.block(copyable: false) + CodeBlockCopy.block(code: "")
end

class CodeBlockCopySystemTest < BrowserTestCase
  def open_with_clipboard(answer, scenario = "code_block/copy")
    visit_scenario(scenario)
    page.execute_script(<<~JS)
      window.__copied = []
      Object.defineProperty(navigator, "clipboard", { configurable: true, value: {
        writeText: (text) => { window.__copied.push(text); return Promise.#{answer} }
      } })
    JS
  end

  def test_enter_copies_exactly_what_was_written
    open_with_clipboard("resolve()")
    press(:Tab)

    assert_equal find("button[aria-label='Copy code']", exact_text: "Copy"), page.evaluate_script("document.activeElement")
    press(:Enter)

    assert_selector "[role=status]", exact_text: "Copied code to the clipboard"
    assert_equal [CodeBlockCopy::SOURCE], page.evaluate_script("window.__copied")
    assert_no_stimulus_errors
  end

  def test_a_title_says_which_code_is_copied
    open_with_clipboard("resolve()", "code_block/copy_titled")
    find("button[aria-label='Copy index.html']").click

    assert_selector "[role=status]", exact_text: "Copied index.html to the clipboard"
  end

  def test_two_blocks_on_a_page_copy_their_own_code
    open_with_clipboard("resolve()", "code_block/two")
    all("button").each(&:click)

    assert_selector "[role=status]", exact_text: "Copied code to the clipboard", count: 2
    assert_equal %w[one two], page.evaluate_script("window.__copied")
  end

  def test_a_failed_copy_says_what_to_do
    open_with_clipboard("reject(new Error('denied'))")
    find("button[aria-label='Copy code']").click

    assert_selector "[role=alert]", exact_text: "Couldn't copy code. Select it, then use your browser or device copy command."
    assert_no_stimulus_errors
  end

  def test_there_is_no_button_when_it_is_turned_off_or_there_is_nothing_to_copy
    visit_scenario("code_block/no_button")

    assert_selector "pre", count: 2, visible: :all
    assert_no_selector "button, [data-controller]", visible: :all
  end

  def test_a_form_around_it_does_not_send_the_code
    visit_scenario("code_block/copy")

    assert_no_selector "[name]", visible: :all
  end

  def test_it_has_no_accessibility_violations
    visit_scenario("code_block/copy")

    assert_axe_clean
  end
end
