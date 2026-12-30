# frozen_string_literal: true

require "system_test_helper"
%w[button input label toolbar wysiwyg].each { |name| load_component name, "#{name}_component.rb.tt" }

{"wysiwyg/link" => "<div>Our tour</div>", "wysiwyg/linked" => '<div>Our <a href="https://example.com/old">tour</a></div>'}.each do |name, value|
  BrowserHarness.scenario(name, controllers: %w[toolbar wysiwyg], libraries: %w[trix]) do
    view = ActionController::Base.new.view_context
    editor = UI::WysiwygComponent.new(name: "body", value: value).render_in(view)
    view.tag.form(view.safe_join([editor, view.tag.button("Save")]), onsubmit: "event.preventDefault(); window.__sent = [...new FormData(this).keys()]")
  end
end

class WysiwygLinkSystemTest < BrowserTestCase
  # Opens it as someone at a keyboard would, with the word "tour" selected.
  def open_link(scenario = "wysiwyg/link")
    visit_scenario(scenario)
    focus_the_page
    find("trix-editor[contenteditable]", text: "Our tour")
    page.execute_script("const e = document.querySelector('trix-editor'); e.focus(); e.editor.setSelectedRange([4, 8])")
    press_link

    find("[data-trix-dialog]")
  end

  # Not send_keys, which clicks the button first. Trix hears that it lost focus a moment late, and an
  # Enter before then, faster than anyone types, closes the box again.
  def press_link
    page.evaluate_async_script(<<~JS)
      document.querySelector("trix-editor").addEventListener("trix-blur", () => arguments[0](), { once: true })
      document.querySelector("button[aria-label=Link]").focus()
    JS
    press(:Enter)
  end

  def sent = page.evaluate_script("document.querySelector('input[name=body]').value")

  def focused = page.evaluate_script("document.activeElement.ariaLabel ?? document.activeElement.labels?.[0]?.textContent")

  def test_typing_an_address_and_enter_links_the_selected_words
    open_link

    assert_equal "Link address", focused
    assert_axe_clean
    page.driver.browser.keyboard.type("https://example.com/tour", :Enter)

    assert_no_selector "[data-trix-dialog]"
    assert_equal '<div>Our <a href="https://example.com/tour">tour</a></div>', sent
    assert_equal "Rich text editor", focused
    assert_no_stimulus_errors
  end

  def test_the_button_does_the_same
    open_link
    fill_in "Link address", with: "https://example.com/tour"
    click_button "Add link"

    assert_no_selector "[data-trix-dialog]"
    assert_includes sent, 'href="https://example.com/tour"'
  end

  def test_an_existing_link_shows_its_address_and_can_be_removed
    open_link("wysiwyg/linked")

    assert_field "Link address", with: "https://example.com/old"
    click_button "Remove link"

    assert_no_selector "[data-trix-dialog]"
    assert_equal "<div>Our tour</div>", sent
  end

  def test_something_that_is_no_address_says_so
    open_link
    page.driver.browser.keyboard.type("tour", :Enter)
    message = find("[role=alert]", text: "Enter a full address, starting with https://")

    assert_equal "Link address", focused
    assert_equal "true", find_field("Link address")["aria-invalid"]
    assert_equal message["id"], find_field("Link address")["aria-describedby"]
    assert_axe_clean
  end

  def test_a_corrected_address_is_used_and_the_message_does_not_come_back
    open_link
    page.driver.browser.keyboard.type("tour", :Enter)
    find("[role=alert]", text: "Enter a full address")
    fill_in "Link address", with: "https://example.com/tour"
    click_button "Add link"

    assert_no_selector "[data-trix-dialog]"
    assert_equal '<div>Our <a href="https://example.com/tour">tour</a></div>', sent
    find("button[aria-label=Link]").click

    assert_nil find_field("Link address")["aria-invalid"]
    assert_no_selector "[role=alert]", text: /./
  end

  def test_escape_closes_it_and_goes_back_to_the_text
    open_link
    press(:Escape)

    assert_no_selector "[data-trix-dialog]"
    assert_equal "Rich text editor", focused
  end

  def test_the_address_box_is_not_sent_with_the_form
    visit_scenario("wysiwyg/link")
    find("trix-editor[contenteditable]")
    click_button "Save"

    assert_equal ["body"], page.evaluate_script("window.__sent")
  end
end
