# frozen_string_literal: true

require "test_helper"
require "bundler"
require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"

# Runs bin/update-app from a copy of this gem with two releases, on an app with a few of its components.
class TestAppUpdate < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  TEMPLATES = "lib/generators/modelrails_ui/add/templates"
  NO_GIT = {"GIT_DIR" => nil, "GIT_INDEX_FILE" => nil, "GIT_WORK_TREE" => nil}.freeze

  def self.gem_with_two_releases
    @gem_with_two_releases ||= Dir.mktmpdir("update-app-gem").tap do |gem|
      Minitest.after_run { FileUtils.rm_rf(gem) }
      FileUtils.cp_r(%w[lib bin].map { |dir| "#{ROOT}/#{dir}" }, gem)
      git(gem, "init", "-q")
      release(gem, "v0.9.0")
      templates = "#{gem}/#{TEMPLATES}"
      %w[badge alert].each { |name| add_at_top("#{templates}/#{name}/#{name}_component.rb.tt", "# New in the gem") }
      %w[button tooltip].each { |name| add_at_end("#{templates}/#{name}/#{name}_component.rb.tt", "# New in the gem") }
      File.write("#{templates}/card/card_controller.js", "// New in the gem\n")
      FileUtils.rm("#{templates}/tabs/tabs_controller.js")
      add_at_top("#{gem}/lib/generators/modelrails_ui/lookbook/templates/previews/ui/badge_component_preview.rb", "# New in the gem")
      release(gem, "v0.10.0")
    end
  end

  def self.release(gem, tag)
    git(gem, "add", "lib", "bin")
    git(gem, "-c", "user.name=T", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false", "commit", "-qm", tag)
    git(gem, "-c", "tag.gpgsign=false", "tag", tag)
  end

  def self.git(dir, *args)
    out, status = Open3.capture2e(NO_GIT, "git", "-C", dir, *args)
    raise out unless status.success?

    out
  end

  def self.add_at_top(path, line) = File.write(path, File.read(path).sub("\n", "\n#{line}\n"))

  def self.add_at_end(path, line) = File.write(path, "#{File.read(path)}#{line}\n")

  def setup
    @app = Dir.mktmpdir("update-app-app")
    %w[badge alert button card tabs banner].each { |name| copy("#{name}/#{name}_component.rb.tt", component(name)) }
    copy("tabs/tabs_controller.js", "app/javascript/controllers/tabs_controller.js")
    preview = "ui/badge_component_preview.rb"
    write("spec/components/previews/#{preview}", File.read("#{ROOT}/lib/generators/modelrails_ui/lookbook/templates/previews/#{preview}"))
    %w[alert button banner].each { |name| self.class.add_at_end("#{@app}/#{component(name)}", "# Ours") }
    write("Gemfile.lock", "GIT\n  specs:\n    modelrails_ui (0.9.0)\n")
  end

  def teardown = FileUtils.rm_rf(@app)

  def test_lists_what_a_new_release_would_change_and_touches_nothing
    before = files

    out, status = update

    assert_equal <<~TEXT, out
      modelrails_ui 0.9.0 to 0.10.0

      Gets the new version:
        app/components/ui/badge_component.rb
        spec/components/previews/ui/badge_component_preview.rb

      Keeps your changes and gets the new ones:
        app/components/ui/alert_component.rb

      Clashes with your changes:
        app/components/ui/button_component.rb

      New, and used by a component you have:
        app/javascript/controllers/card_controller.js

      No longer in the gem:
        app/javascript/controllers/tabs_controller.js

      Nothing was changed.
    TEXT
    assert_equal 1, status.exitstatus
    assert_equal before, files
  end

  def test_succeeds_when_nothing_clashes
    FileUtils.rm("#{@app}/#{component("button")}")

    out, status = update

    refute_includes out, "Clashes"
    assert_predicate status, :success?
  end

  def test_does_not_list_a_file_that_already_has_what_is_new
    self.class.add_at_top("#{@app}/#{component("alert")}", "# New in the gem")

    out, = update

    refute_includes out, component("alert")
  end

  def test_says_so_when_the_app_is_up_to_date
    out, status = update("--from", "v0.10.0")

    assert_equal "modelrails_ui 0.10.0 to 0.10.0\n\nThe app's copies are up to date.\n", out
    assert_predicate status, :success?
  end

  def test_leaves_a_file_alone_that_the_app_wrote_where_the_gem_now_has_one
    write("app/javascript/controllers/card_controller.js", "// Ours\n")

    out, = update

    assert_includes out, "Yours, where the gem now has one too:\n  app/javascript/controllers/card_controller.js\n"
  end

  def test_finds_scripts_in_app_frontend
    FileUtils.mkdir_p("#{@app}/app/frontend")
    FileUtils.mv("#{@app}/app/javascript/controllers", "#{@app}/app/frontend/controllers")

    out, = update

    assert_includes out, "No longer in the gem:\n  app/frontend/controllers/tabs_controller.js\n"
  end

  def test_does_not_guess_the_version_the_app_has
    FileUtils.rm("#{@app}/Gemfile.lock")

    assert_stops "can't tell which version the app has. Pass --from"
  end

  def test_stops_at_a_version_that_was_never_released
    assert_stops "there is no release v0.1.0", "--from", "v0.1.0"
  end

  def test_stops_when_the_app_is_ahead
    assert_stops "the app has 0.10.0, which is newer than 0.9.0", "--from", "0.10.0", "--to", "0.9.0"
  end

  def test_stops_without_an_app
    FileUtils.rm_rf(@app)

    assert_stops "there is no app at"
  end

  def test_write_takes_the_new_versions_and_keeps_what_the_app_changed
    commit_app

    out, status = update("--write")

    assert_equal ["# New in the gem"], added_to("badge")
    assert_equal ["# New in the gem", "# Ours"], added_to("alert")
    assert_equal "// New in the gem\n", File.read("#{@app}/app/javascript/controllers/card_controller.js")
    assert_path_exists "#{@app}/app/javascript/controllers/tabs_controller.js"
    assert_equal ["# Ours"], added_to("banner")
    assert_includes out, "5 files changed. Settle the clashes, then raise the version in the app's Gemfile."
    assert_equal 1, status.exitstatus
  end

  def test_write_marks_a_clash_the_way_git_does
    commit_app

    update("--write")

    assert_operator File.read("#{@app}/#{component("button")}"), :end_with?, <<~TEXT
      <<<<<<< yours
      # Ours
      =======
      # New in the gem
      >>>>>>> modelrails_ui 0.10.0
    TEXT
  end

  def test_write_leaves_the_apps_own_file_alone
    write("app/javascript/controllers/card_controller.js", "// Ours\n")
    commit_app

    update("--write")

    assert_equal ["# New in the gem"], added_to("badge")
    assert_equal "// Ours\n", File.read("#{@app}/app/javascript/controllers/card_controller.js")
  end

  def test_write_stops_when_the_app_has_uncommitted_changes
    commit_app
    write("notes.txt", "Not committed")
    before = files

    assert_stops "the app has uncommitted changes", "--write"
    assert_equal before, files
  end

  def test_write_stops_when_the_app_is_not_in_git
    before = files

    assert_stops "the app isn't in a git repository", "--write"
    assert_equal before, files
  end

  private

  def component(name) = "app/components/ui/#{name}_component.rb"

  def copy(template, path) = write(path, File.read("#{ROOT}/#{TEMPLATES}/#{template}"))

  def write(path, text)
    FileUtils.mkdir_p(File.dirname("#{@app}/#{path}"))
    File.write("#{@app}/#{path}", text)
  end

  def commit_app
    self.class.git(@app, "init", "-q")
    self.class.git(@app, "add", ".")
    self.class.git(@app, "-c", "user.name=T", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false", "commit", "-qm", "App")
  end

  def added_to(name) = File.read("#{@app}/#{component(name)}").scan(/^# (?:New in the gem|Ours)$/)

  def files = Dir.glob("#{@app}/**/*").select { |path| File.file?(path) }.to_h { |path| [path, File.read(path)] }

  def update(*args)
    Open3.capture2e(RbConfig.ruby, "#{self.class.gem_with_two_releases}/bin/update-app", @app, *args)
  end

  def assert_stops(message, *args)
    out, status = update(*args)

    assert_includes out, message
    refute_predicate status, :success?
    refute_includes out, "Gets the new version"
  end
end
