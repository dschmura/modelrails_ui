# frozen_string_literal: true

require "test_helper"
require "open3"
require "tmpdir"
require "fileutils"
require "rails/generators"
require "generators/modelrails_ui/new_component/new_component_generator"

class TestNewComponentGenerator < Minitest::Test
  COMPONENT = "app/components/ui/price_tag_component.rb"
  PREVIEW = "spec/components/previews/ui/price_tag_component_preview.rb"
  SCENARIO = "spec/components/previews/ui/price_tag_component_preview/default.html.erb"
  COMPONENT_SPEC = "spec/components/ui/price_tag_component_spec.rb"
  SYSTEM_SPEC = "spec/system/ui/price_tag_component_spec.rb"
  ALL = [COMPONENT, PREVIEW, SCENARIO, COMPONENT_SPEC, SYSTEM_SPEC].sort.freeze

  def test_writes_the_component_its_preview_and_both_specs
    in_app { |root| assert_equal ALL, run_generator(root, "price_tag").written }
  end

  def test_every_spelling_of_a_name_means_the_same_component
    %w[PriceTag price_tag_component PriceTagComponent].each do |spelling|
      in_app { |root| assert_equal ALL, run_generator(root, spelling).written, spelling }
    end
  end

  def test_refuses_a_nested_name
    %w[shop/price_tag Shop::PriceTag].each do |name|
      assert_refused name, "#{name} has a folder or module in it"
    end
  end

  def test_refuses_a_name_that_cannot_be_a_class
    ["2fa", "price-tag", "price tag", "_component", "price_", "../price"].each do |name|
      assert_refused name, name.include?("/") ? "folder or module" : "#{name} can't be a Ruby class name"
    end
  end

  def test_refuses_a_name_the_gem_ships
    assert_refused "badge", "The gem already has badge. Run: bin/rails g modelrails_ui:add badge"
  end

  def test_refuses_a_part_of_a_shipped_component_and_names_the_whole
    assert_refused "card_title", "The gem already has card_title. Run: bin/rails g modelrails_ui:add card"
  end

  def test_refuses_the_name_of_the_class_every_component_inherits_from
    %w[application ApplicationComponent].each do |name|
      assert_refused name, "UI::ApplicationComponent would become the parent of every UI component"
      assert_refused name, "Pick another name", "--anyway"
    end
  end

  def test_refuses_an_alias_and_names_our_component
    assert_refused "slider", "slider is called range here. Run: bin/rails g modelrails_ui:add range"
  end

  def test_anyway_allows_an_alias
    in_app do |root|
      result = run_generator(root, "slider", "--anyway")

      assert_includes result.written, "app/components/ui/slider_component.rb"
      refute_includes result.output, "Did you mean"
    end
  end

  def test_anyway_does_not_allow_a_shipped_name_or_an_existing_file
    assert_refused "badge", "The gem already has badge", "--anyway"

    in_app do |root|
      write(root, COMPONENT, "# mine")
      result = run_generator(root, "price_tag", "--anyway")

      assert_equal [1, []], [result.status, result.written]
    end
  end

  def test_refuses_to_touch_a_component_the_app_already_has
    in_app do |root|
      write(root, COMPONENT, "# mine")
      result = run_generator(root, "price_tag")

      assert_equal [1, []], [result.status, result.written]
      assert_includes result.output, "#{COMPONENT} already exists"
      assert_equal "# mine", File.read(File.join(root, COMPONENT))
    end
  end

  def test_a_spelling_guess_does_not_stop_it
    in_app do |root|
      result = run_generator(root, "badg")

      assert_includes result.output, "Did you mean badge?"
      assert_includes result.written, "app/components/ui/badg_component.rb"
    end
  end

  def test_destroy_removes_what_it_wrote_but_never_a_shipped_component
    in_app do |root|
      run_generator(root, "price_tag")
      write(root, "app/components/ui/badge_component.rb", "# vendored")
      run_generator(root, "price_tag", behavior: :revoke)

      ALL.each { |path| refute_path_exists File.join(root, path) }
      result = run_generator(root, "badge", behavior: :revoke)

      assert_equal 1, result.status
      assert_includes result.output, "badge came from the gem, so this won't remove it. Delete its files by hand."
      refute_includes result.output, "modelrails_ui:add"
      assert_path_exists File.join(root, "app/components/ui/badge_component.rb")
    end
  end

  def test_without_rspec_it_skips_both_specs_and_says_so
    in_app(rspec: false) do |root|
      result = run_generator(root, "price_tag")

      assert_equal [COMPONENT, PREVIEW, SCENARIO].sort, result.written
      assert_includes result.output, "Skipped both specs"
      assert_includes result.output, "at least 7:1"
      refute_includes result.output, "fails on purpose"
    end
  end

  def test_without_the_audit_helper_it_skips_the_system_spec_and_says_so
    in_app(audit: false) do |root|
      write(root, "spec/support/other.rb", "# expect_aaa_in_both_themes is only mentioned")
      result = run_generator(root, "price_tag")

      assert_equal ALL - [SYSTEM_SPEC], result.written
      assert_includes result.output, "Skipped the system spec"
      assert_includes result.output, "at least 7:1"
      refute_includes result.output, SYSTEM_SPEC
    end
  end

  def test_the_closing_message_says_what_is_left
    in_app do |root|
      output = run_generator(root, "price_tag").output

      ["It is not finished", "fails on purpose", "Keyboard use", "accessible name", "color", "Reduce Motion",
        "orced colors", "If people interact with it", "<button>", "keyboard test first",
        "bin/rails g modelrails_ui:add copy", "It has no keyboard tests to follow", "@logical_path"].each do |text|
        assert_includes output, text
      end
    end
  end

  def test_pretend_writes_nothing_and_claims_nothing
    in_app do |root|
      result = run_generator(root, "price_tag", "--pretend")

      assert_equal [0, []], [result.status, result.written]
      assert_includes result.output, "create  #{COMPONENT}"
      ["Run its specs", "is a starting point", "Next,"].each { |claim| refute_includes result.output, claim }
    end
  end

  def test_the_component_has_no_doc_pointer_and_one_color_token
    source = generated(COMPONENT)

    refute_includes source, "docs/components/"
    assert_equal ["text-text-heading"], source.scan(/(?:text|bg|border)-[a-z-]+/)
  end

  def test_the_preview_has_a_section_and_asks_for_its_notes
    source = generated(PREVIEW)

    assert_match(/^\s*# @logical_path Data Display$/, source)
    ["## Use when", "## Don't use when", "**You supply:**"].each { |prompt| assert_includes source, prompt }
    assert_equal "<%= ui :price_tag do %>\n  Example content\n<% end %>\n", generated(SCENARIO)
  end

  def test_the_component_spec_has_one_real_example_and_one_to_replace
    source = generated(COMPONENT_SPEC)

    assert_equal 2, source.scan(/^\s*it "/).size
    assert_match(/fail "Replace this example/, source)
    assert_operator source.index('have_css(".text-text-heading"'), :<, source.index('class: "text-text-muted"'),
      "without a render that finds the base class first, its absence proves nothing"
  end

  def test_the_system_spec_checks_the_content_before_it_audits
    source = generated(SYSTEM_SPEC)

    assert_includes source, "%w[default].each"
    assert_operator source.index("have_text"), :<, source.index("expect_aaa_in_both_themes")
    assert_includes source, "every variant and state"
  end

  def test_no_generated_name_can_trip_a_host_check_on_its_text
    in_app do |root|
      run_generator(root, "project_card")
      spec = File.read(File.join(root, "spec/system/ui/project_card_component_spec.rb"))

      refute_match(/have_text\(.*project/i, spec)
    end
  end

  def test_the_generated_ruby_parses_and_passes_the_app_style
    in_app do |root|
      run_generator(root, "price_tag")
      files = ALL.grep(/\.rb\z/).map { |path| File.join(root, path) }
      files.each { |file| RubyVM::InstructionSequence.compile(File.read(file), file) }
      output, status = Open3.capture2e("bundle", "exec", "rubocop", "--config", ".rubocop-templates.yml", *files,
        chdir: File.expand_path("..", __dir__))

      assert_predicate status, :success?, output
      assert_includes output, "#{files.size} files inspected"
    end
  end

  def test_generated_comments_outside_the_preview_notes_are_at_most_two_lines
    [COMPONENT, COMPONENT_SPEC, SYSTEM_SPEC].each do |path|
      runs = generated(path).lines.chunk_while { |a, b| [a, b].all?(/\A\s*#/) }

      assert_operator runs.map(&:size).max, :<=, 2, path if generated(path).match?(/^\s*#/)
    end
  end

  def test_shipped_knows_components_their_parts_and_supported_names_without_a_component_file
    components = ModelrailsUi::Generators::Components

    assert_equal [true] * 4, %w[badge card_title form_builder form_draft].map { |name| components.shipped?(name) }
    assert_equal [false] * 3, %w[price_tag slider badg].map { |name| components.shipped?(name) }
  end

  private

  Result = Struct.new(:status, :output, :written)

  def generator = ModelrailsUi::Generators::NewComponentGenerator

  def in_app(rspec: true, audit: rspec)
    Dir.mktmpdir do |root|
      write(root, "spec/rails_helper.rb", "") if rspec
      write(root, "spec/support/axe.rb", "def expect_aaa_in_both_themes(**)\nend\n") if audit
      yield root
    end
  end

  def write(root, path, content)
    file = File.join(root, path)
    FileUtils.mkdir_p(File.dirname(file))
    File.write(file, content)
  end

  def files_in(root) = Dir.glob("**/*", base: root).select { |path| File.file?(File.join(root, path)) }

  def run_generator(root, *args, behavior: :invoke)
    before = files_in(root)
    status = 0
    output = capture_io do
      generator.start(args, destination_root: root, behavior: behavior)
    rescue SystemExit => e
      status = e.status
    end.join
    Result.new(status, output, (files_in(root) - before).sort)
  end

  def assert_refused(name, message, *flags)
    in_app do |root|
      result = run_generator(root, name, *flags)

      assert_equal [1, []], [result.status, result.written], name
      assert_includes result.output, message
    end
  end

  def generated(path)
    in_app do |root|
      run_generator(root, "price_tag")
      File.read(File.join(root, path))
    end
  end
end
