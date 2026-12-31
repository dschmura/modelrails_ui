# frozen_string_literal: true

require "system_test_helper"
load_component "file_input", "file_input_component.rb.tt"

FILE_INPUT_FORMS = {
  "one" => [{name: "photo"}],
  "many" => [{name: "photos[]", multiple: true}],
  "two_in_a_form" => [{name: "front"}, {name: "back"}]
}.freeze

pasting = ->(view, options) { UI::FileInputComponent.new(id: options[:name][/\w+/], accept: "image/*", paste: true, "aria-label": options[:name], **options).render_in(view) }
fields = '<input type="text" aria-label="Title"><textarea aria-label="Story"></textarea><div contenteditable role="textbox" aria-label="Editor"></div><p>Plain text</p>'.html_safe

FILE_INPUT_FORMS.each do |name, inputs|
  BrowserHarness.scenario("file_input_paste/#{name}", controllers: %w[file-input]) do
    view = ActionController::Base.new.view_context
    view.tag.form(view.safe_join([fields, *inputs.map { |options| pasting.call(view, options) }])) +
      view.tag.input(type: "search", "aria-label": "Search") + view.tag.form(view.tag.button("Sign out"))
  end
end
BrowserHarness.scenario("file_input_paste/two_forms", controllers: %w[file-input]) do
  view = ActionController::Base.new.view_context
  view.tag.form(pasting.call(view, name: "first") + fields, id: "one") +
    view.tag.form(pasting.call(view, name: "second") + view.tag.input(type: "text", "aria-label": "Reply"), id: "two")
end
BrowserHarness.scenario("file_input_paste/in_a_closed_dialog", controllers: %w[file-input]) do
  view = ActionController::Base.new.view_context
  view.tag.form(pasting.call(view, name: "photo")) + view.tag.dialog(view.tag.form(pasting.call(view, name: "other")), id: "dialog")
end

class FileInputPasteSystemTest < BrowserTestCase
  IMAGE = [["image.png", "image/png"]].freeze
  private_constant :IMAGE

  def test_an_image_pasted_with_nothing_focused_is_chosen
    visit_scenario("file_input_paste/one")
    paste IMAGE

    assert_match(/\Apasted-\d{4}-\d\d-\d\d-\d{6}\.png\z/, chosen("photo").first)
    assert_selector "li", text: chosen("photo").first
    assert_equal "1 file selected: #{chosen("photo").first}", find("[aria-live]", visible: :all).text(:all)
  end

  def test_the_page_hears_of_it_as_of_a_chosen_file
    visit_scenario("file_input_paste/one")
    page.execute_script(<<~JS)
      window.told = []
      for (const type of ["input", "change"]) document.querySelector("form").addEventListener(type, () => window.told.push(type))
    JS
    paste IMAGE

    assert_equal %w[input change], page.evaluate_script("window.told")
  end

  def test_a_file_with_a_name_of_its_own_keeps_it
    visit_scenario("file_input_paste/one")
    paste [["beach.png", "image/png"]]

    assert_equal %w[beach.png], chosen("photo")
  end

  def test_a_second_paste_takes_the_place_of_the_first
    visit_scenario("file_input_paste/one")
    paste [["beach.png", "image/png"]]
    paste [["hill.png", "image/png"]]

    assert_equal %w[hill.png], chosen("photo")
  end

  def test_with_multiple_a_second_paste_is_added
    visit_scenario("file_input_paste/many")
    paste [["beach.png", "image/png"]]
    paste [["hill.png", "image/png"], ["lake.png", "image/png"]]

    assert_equal %w[beach.png hill.png lake.png], chosen("photos[]")
  end

  def test_two_screenshots_in_one_second_get_different_names
    visit_scenario("file_input_paste/many")
    3.times { paste IMAGE }

    assert_equal 3, chosen("photos[]").uniq.size
  end

  def test_an_image_pasted_in_a_text_field_of_the_form_is_chosen
    visit_scenario("file_input_paste/one")
    paste [["beach.png", "image/png"]], on: "Story"

    assert_equal %w[beach.png], chosen("photo")
  end

  # A spreadsheet puts a picture of the cells beside their text.
  ["Title", "Story", "Editor"].each do |field|
    define_method("test_text_that_comes_with_a_picture_is_left_to_the_#{field.downcase}") do
      visit_scenario("file_input_paste/one")

      refute paste(IMAGE, on: field, text: "Total 12"), "the paste was taken from the field"
      assert_empty chosen("photo")
    end
  end

  def test_with_no_text_field_focused_the_picture_is_taken_even_with_text
    visit_scenario("file_input_paste/one")
    paste [["beach.png", "image/png"]], text: "Total 12"

    assert_equal %w[beach.png], chosen("photo")
  end

  def test_a_paste_that_an_editor_has_taken_is_left_alone
    visit_scenario("file_input_paste/one")
    page.execute_script("document.querySelector('[contenteditable]').addEventListener('paste', (event) => event.preventDefault())")
    paste IMAGE, on: "Editor"

    assert_empty chosen("photo")
  end

  def test_text_alone_is_left_alone
    visit_scenario("file_input_paste/one")

    refute paste([], on: "Title", text: "Hello")
    assert_no_selector "[role=alert]", text: /./
  end

  def test_a_file_the_field_does_not_accept_is_refused_with_a_message
    visit_scenario("file_input_paste/one")
    paste [["notes.txt", "text/plain"]]

    assert_empty chosen("photo")
    assert_selector "[role=alert]", text: "That kind of file can't be added here."
    paste IMAGE

    assert_no_selector "[role=alert]", text: /./
  end

  def test_the_first_field_of_the_form_takes_it_unless_another_is_focused
    visit_scenario("file_input_paste/two_in_a_form")
    paste [["beach.png", "image/png"]], on: "Title"
    paste [["hill.png", "image/png"]], on: "back"

    assert_equal %w[beach.png], chosen("front")
    assert_equal %w[hill.png], chosen("back")
  end

  def test_each_form_takes_its_own
    visit_scenario("file_input_paste/two_forms")
    paste [["beach.png", "image/png"]], on: "Reply"

    assert_empty chosen("first")
    assert_equal %w[beach.png], chosen("second")
  end

  # A click on plain text focuses the part of the page around it, where that can take focus.
  def test_an_image_pasted_with_the_page_itself_focused_is_chosen
    visit_scenario("file_input_paste/one")
    page.execute_script("document.querySelector('main').setAttribute('aria-label', 'Page')")
    paste [["beach.png", "image/png"]], on: "Page"

    assert_equal %w[beach.png], chosen("photo")
  end

  def test_an_image_pasted_in_a_text_field_outside_the_form_is_left_alone
    visit_scenario("file_input_paste/one")
    paste IMAGE, on: "Search"

    assert_empty chosen("photo")
  end

  def test_an_image_pasted_in_another_form_is_left_alone
    visit_scenario("file_input_paste/one")
    page.execute_script("document.querySelector('form button').setAttribute('aria-label', 'Sign out')")
    paste IMAGE, on: "Sign out"

    assert_empty chosen("photo")
  end

  def test_with_two_fields_and_nothing_focused_no_one_guesses
    visit_scenario("file_input_paste/two_forms")
    paste IMAGE

    assert_empty chosen("first") + chosen("second")
  end

  def test_a_field_that_does_not_show_does_not_count
    visit_scenario("file_input_paste/in_a_closed_dialog")
    paste [["beach.png", "image/png"]]

    assert_equal %w[beach.png], chosen("photo")
    page.execute_script("document.getElementById('dialog').showModal(); document.activeElement.blur()")
    paste [["hill.png", "image/png"]]

    assert_equal %w[hill.png], chosen("other")
    assert_equal %w[beach.png], chosen("photo")
  end

  def test_a_disabled_field_takes_nothing
    visit_scenario("file_input_paste/one")
    page.execute_script("document.querySelector('[type=file]').disabled = true")
    paste IMAGE

    assert_empty chosen("photo")
  end

  def test_the_field_says_that_a_file_can_be_pasted
    visit_scenario("file_input_paste/one")
    hint = find("[type=file]")["aria-describedby"]

    assert_selector "p##{hint}", text: "You can also paste a file here."
    assert_axe_clean
  end

  private

  # As the browser does it, with the clipboard's files and text. Answers whether the paste was taken.
  def paste(files, on: nil, text: nil)
    page.evaluate_script(<<~JS, files, on, text)
      (([files, label, text]) => {
        const transfer = new DataTransfer()
        for (const [name, type] of files) transfer.items.add(new File(["x"], name, { type }))
        if (text) transfer.setData("text/plain", text)
        const target = label ? document.querySelector(`[aria-label="${label}"]`) : document.querySelector("p, body")
        if (label) target.focus()
        else document.activeElement.blur()
        // Firefox takes no clipboard from a script's own event, so the event is given it afterwards.
        const event = new ClipboardEvent("paste", { bubbles: true, cancelable: true })
        Object.defineProperty(event, "clipboardData", { value: transfer })
        return !target.dispatchEvent(event)
      })(arguments)
    JS
  end

  def chosen(name) = page.evaluate_script("Array.from(document.querySelector(`[name='#{name}']`).files, (file) => file.name)")
end
