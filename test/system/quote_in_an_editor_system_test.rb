# frozen_string_literal: true

require "system_test_helper"
%w[button input label toolbar wysiwyg quote].each { |name| load_component name, "#{name}_component.rb.tt" }

BrowserHarness.scenario("quote_in_trix", controllers: %w[quote toolbar wysiwyg], libraries: %w[trix]) do
  view = ActionController::Base.new.view_context
  post = UI::QuoteComponent.new(to: "body", author: "<i>Ana</i>").render_in(view) do
    view.safe_join([view.tag.p("The first <b>day</b>"), view.tag.p("was long.")])
  end
  post + UI::WysiwygComponent.new(name: "body", id: "body", value: BrowserHarness.server_state, "aria-label": "Comment").render_in(view)
end

# Lexxy comes with a gem of its own, so its proof is in the reference app.
class QuoteInAnEditorSystemTest < BrowserTestCase
  QUOTE = "&lt;i&gt;Ana&lt;/i&gt; wrote:</div><blockquote>The first &lt;b&gt;day&lt;/b&gt;<br><br>was long.</blockquote>"
  private_constant :QUOTE

  def test_an_empty_editor_gets_a_quote_block_made_of_text_alone
    open_editor
    click_button "Quote"

    assert_sent "<div>#{QUOTE}"
  end

  def test_it_goes_after_what_is_typed_and_the_cursor_waits_below
    open_editor("<div>I <strong>agree</strong>.</div>")
    click_button "Quote"
    page.driver.browser.keyboard.type("So do I.")

    assert_sent "<div>I <strong>agree</strong>.<br>#{QUOTE}<div>So do I.</div>"
  end

  {
    "a_list" => "<ul><li>One</li><li>Two</li></ul>",
    "a_list_in_a_list" => "<ul><li>One<ul><li>Two</li></ul></li></ul>",
    "a_heading" => "<h1>Our trip</h1>",
    "a_quote" => "<blockquote>So it goes</blockquote>",
    "code" => "<pre>rails new</pre>"
  }.each do |name, html|
    define_method("test_it_goes_below_#{name}_and_not_in_it") do
      open_editor(html)
      click_button "Quote"

      assert_sent "#{html}<div>#{QUOTE}"
    end
  end

  def test_a_second_quote_goes_below_the_first
    open_editor
    2.times { click_button "Quote" }

    assert_sent "<div>#{QUOTE}<div>#{QUOTE}"
  end

  def test_undo_takes_the_quote_out
    open_editor("<div>I agree.</div>")
    click_button "Quote"

    assert_selector "trix-editor blockquote"
    page.execute_script("document.querySelector('trix-editor').editor.undo()")

    assert_sent "<div>I agree.</div>"
  end

  private

  def open_editor(value = nil)
    BrowserHarness.server_state = value
    visit_scenario("quote_in_trix")
    focus_the_page
    find("trix-editor[contenteditable]")
  end

  # Trix fills in the field a moment after a change.
  def assert_sent(html)
    script = "document.querySelector('input[type=hidden][name=body]').value"
    20.times { page.evaluate_script(script).start_with?(html) ? break : sleep(0.1) }

    assert_equal html, page.evaluate_script(script).delete_suffix("<div><br></div>")
  end
end
