# frozen_string_literal: true

require "system_test_helper"
load_component "file_input", "file_input_component.rb.tt"

BrowserHarness.refreshing_scenario("file_input_preview", controllers: %w[file-input]) do
  view = ActionController::Base.new.view_context
  input = UI::FileInputComponent.new(name: "photos[]", id: "photos", multiple: true, preview: true, "aria-label": "Photos").render_in(view)
  view.tag.form(input)
end

class FileInputPreviewSystemTest < BrowserTestCase
  # The smallest picture there is.
  DOT = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
  private_constant :DOT

  def setup
    super
    visit_scenario("file_input_preview")
  end

  def test_a_picture_is_shown_beside_its_name
    choose "red.png" => DOT

    assert_selector "li", text: "red.png"
    assert_equal [1], shown_pictures
    assert_equal "", find("li img")["alt"]
  end

  def test_a_file_that_is_no_picture_shows_its_name_alone
    choose "notes.txt" => "aGk="

    assert_selector "li", text: "notes.txt"
    assert_no_selector "li img"
  end

  def test_a_picture_the_browser_cannot_read_shows_its_name_alone
    choose "broken.png" => "aGk="

    assert_selector "li", text: "broken.png"
    assert_no_selector "li img"
  end

  def test_a_file_name_is_shown_as_text
    choose "<b>bold<b>.png" => DOT

    assert_selector "li", text: "<b>bold<b>.png"
    assert_no_selector "li b"
  end

  def test_removing_one_leaves_the_others_and_says_so
    choose "red.png" => DOT, "blue.png" => DOT, "notes.txt" => "aGk="
    count_changes
    remove_button("Remove blue.png").click

    assert_no_selector "li", text: "blue.png"
    assert_equal %w[red.png notes.txt], files_to_send
    assert_equal "Removed blue.png. 2 files selected: red.png, notes.txt", announced
    assert_equal "Remove notes.txt", focused
    assert_equal %w[input change], page.evaluate_script("window.told")
  end

  def test_removing_the_last_one_in_the_list_focuses_the_one_before
    choose "red.png" => DOT, "blue.png" => DOT
    remove_button("Remove blue.png").click

    assert_equal "Remove red.png", focused
  end

  def test_removing_the_only_one_focuses_the_field
    choose "red.png" => DOT
    remove_button("Remove red.png").click

    assert_no_selector "[role=list]"
    assert_empty files_to_send
    assert_equal "Removed red.png. No files selected", announced
    assert_equal "Photos", focused
  end

  def test_holding_enter_removes_one_file
    choose "red.png" => DOT, "blue.png" => DOT
    remove_button("Remove red.png").execute_script("this.focus()")
    keys = page.driver.browser.page
    keys.command("Input.dispatchKeyEvent", type: "keyDown", key: "Enter", code: "Enter", windowsVirtualKeyCode: 13, text: "\r")
    3.times { keys.command("Input.dispatchKeyEvent", type: "keyDown", key: "Enter", code: "Enter", windowsVirtualKeyCode: 13, text: "\r", autoRepeat: true) }
    keys.command("Input.dispatchKeyEvent", type: "keyUp", key: "Enter", code: "Enter", windowsVirtualKeyCode: 13)

    assert_selector "li", text: "blue.png"
    assert_equal %w[blue.png], files_to_send
  end

  def test_a_refresh_keeps_the_pictures
    choose "red.png" => DOT

    assert_equal [1], shown_pictures
    refresh_page

    assert_equal [1], shown_pictures
    assert_equal %w[red.png], files_to_send
  end

  # Turbo keeps a copy of the page, and whether the files are still in the field is up to the browser.
  def test_the_back_button_shows_what_the_field_still_has
    choose "red.png" => DOT
    leave_and_come_back

    assert_equal files_to_send, all("li").map(&:text)
  end

  def test_axe_is_clean
    choose "red.png" => DOT, "notes.txt" => "aGk="

    assert_axe_clean
  end

  private

  def choose(files)
    page.execute_script(<<~JS, files.to_a)
      const transfer = new DataTransfer()
      for (const [name, data] of arguments[0]) {
        const bytes = Uint8Array.from(atob(data), (letter) => letter.charCodeAt())
        transfer.items.add(new File([bytes], name, { type: name.endsWith("png") ? "image/png" : "text/plain" }))
      }
      const input = document.querySelector("[type=file]")
      input.files = transfer.files
      input.dispatchEvent(new Event("change", { bubbles: true }))
    JS

    assert_selector "li", count: files.size
  end

  def remove_button(name) = find("button[aria-label='#{name}']")

  def count_changes
    page.execute_script(<<~JS)
      window.told = []
      for (const type of ["input", "change"]) document.querySelector("form").addEventListener(type, () => window.told.push(type))
    JS
  end

  # The real width of each picture on show, once it has loaded.
  def shown_pictures
    assert_selector "li img"
    page.evaluate_async_script(<<~JS)
      const pictures = [...document.querySelectorAll("li img:not([hidden])")]
      Promise.all(pictures.map((picture) => picture.decode())).then(() => arguments[0](pictures.map((picture) => picture.naturalWidth)), () => arguments[0]([]))
    JS
  end

  def files_to_send = page.evaluate_script("Array.from(document.querySelector('[type=file]').files, (file) => file.name)")

  def announced = find("[aria-live]", visible: :all).text(:all)

  def focused = page.evaluate_script("document.activeElement.getAttribute('aria-label')")
end
