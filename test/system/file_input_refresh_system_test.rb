# frozen_string_literal: true

require "system_test_helper"
load_component "file_input", "file_input_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/file_input", controllers: %w[file-input]) do
  view = ActionController::Base.new.view_context
  state = BrowserHarness.server_state || {}
  input = UI::FileInputComponent.new(name: "photos[]", multiple: true, show_selection: true, "aria-label": "Photos",
    id: state.fetch(:id, "photos")).render_in(view)
  view.tag.form(view.safe_join([input, view.tag.p(state.fetch(:note, "Before"))]))
end

class FileInputRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def choose(*files)
    visit_scenario("refresh/file_input#{guarded}")
    attach_file "photos[]", files.map { |file| File.expand_path("../../#{file}", __dir__) }
  end

  def names = all("[role=list] li").map(&:text)

  def announced = find("[aria-live]", visible: :all).text(:all)

  def files_to_send = page.evaluate_script("Array.from(document.querySelector('[type=file]').files, (file) => file.name)")

  def test_the_names_of_chosen_files_stay
    choose "README.md", "Rakefile"
    2.times { refresh_page(note: "After") }

    assert_text "After"
    assert_equal %w[README.md Rakefile], files_to_send
    assert_equal files_to_send, names
    assert_equal "2 files selected: README.md, Rakefile", announced
    assert_no_stimulus_errors
  end

  # Writing the same names into a live region again would have them read out again.
  def test_the_names_are_not_announced_again
    choose "README.md"
    page.execute_script(<<~JS)
      window.__announcements = 0
      new MutationObserver((records) => { window.__announcements += records.length })
        .observe(document.querySelector("[aria-live]"), { childList: true, characterData: true, subtree: true })
    JS
    refresh_page

    assert_equal 0, page.evaluate_script("window.__announcements")
    assert_equal ["README.md"], names
  end

  def test_with_no_file_chosen_nothing_is_shown_or_announced
    choose
    refresh_page(id: "photos-2")

    assert_no_selector "[role=list]"
    assert_equal "", announced
  end

  # The browser drops the files with the old input, so the page must not go on naming them.
  def test_the_names_go_when_the_server_replaces_the_input
    choose "README.md"
    refresh_page(id: "photos-2")

    assert_no_selector "[role=list]"
    assert_empty files_to_send
    assert_equal "No files selected", announced
  end

  def test_choosing_again_after_a_refresh_replaces_the_names
    choose "README.md"
    refresh_page
    attach_file "photos[]", File.expand_path("../../Rakefile", __dir__)

    assert_equal ["Rakefile"], names
    assert_equal files_to_send, names
  end

  def test_axe_is_clean_after_a_refresh
    choose "README.md"
    refresh_page

    assert_axe_clean
  end
end

class FileInputRefreshBesideAGuardSystemTest < FileInputRefreshSystemTest
  def guarded = "/guarded"
end
